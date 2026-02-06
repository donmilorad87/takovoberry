import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;

import '../l10n/app_localizations.dart';
import '../services/api_client.dart';
import '../utils/date_utils.dart';
import '../utils/id_utils.dart';
import 'email_prompt.dart';

class VisitTab extends StatefulWidget {
  /// Visit list + selection/email UI scoped to a single plantation.
  const VisitTab({
    super.key,
    required this.api,
    required this.plantationId,
    required this.selectedTodoIds,
    required this.plantationName,
  });

  final ApiClient api;
  final int plantationId;
  final Set<int> selectedTodoIds;
  final String plantationName;

  @override
  State<VisitTab> createState() => _VisitTabState();
}

class _VisitTabState extends State<VisitTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _visits = [];
  List<_TodoInfo> _todos = [];
  final Set<int> _selectedVisits = {};

  void _setState(VoidCallback fn) {
    if (!mounted) {
      return;
    }
    setState(fn);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Load visits + available todos, then filter by plantation-selected todos.
      final results = await Future.wait([
        widget.api.getVisits(widget.plantationId),
        widget.api.getTodos(),
      ]);
      final visits = results[0] as List<dynamic>;
      final todos = results[1] as List<dynamic>;
      final selected = widget.selectedTodoIds;
      final todoList = todos
          .cast<Map<String, dynamic>>()
          .where((todo) => selected.contains(parseId(todo['id']) ?? -1))
          .map((todo) => _TodoInfo(
                id: parseId(todo['id']) ?? 0,
                name: todo['name']?.toString() ?? context.tr('todos.todo_fallback'),
              ))
          .where((todo) => todo.id > 0)
          .toList();

      _setState(() {
        _visits = visits.cast<Map<String, dynamic>>();
        _todos = todoList;
        _selectedVisits.clear();
      });
    } catch (error) {
      _setState(() {
        _error = error.toString();
      });
    } finally {
      _setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _create() async {
    final payload = await _showForm();
    if (payload == null) {
      return;
    }
    await _runAction(() => widget.api.createVisit(widget.plantationId, payload));
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    Map<String, dynamic> fresh = item;
    try {
      fresh = await widget.api.getVisit(id);
    } catch (_) {}

    final payload = await _showForm(initial: fresh);
    if (payload == null) {
      return;
    }
    await _runAction(() => widget.api.updateVisit(id, payload));
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('visits.delete_title')),
        content: Text(context.tr('visits.delete_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.tr('action.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.tr('action.delete')),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    await _runAction(() => widget.api.deleteVisit(id));
  }

  Future<void> _runAction(Future<dynamic> Function() action) async {
    _setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await action();
      await _load();
    } catch (error) {
      _setState(() {
        _error = error.toString();
      });
    } finally {
      _setState(() {
        _loading = false;
      });
    }
  }

  Future<Map<String, dynamic>?> _showForm({Map<String, dynamic>? initial}) async {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => VisitFormDialog(
        api: widget.api,
        todos: _todos,
        initial: initial,
      ),
    );
  }

  // NOTE: date formatting is centralized in utils/date_utils.dart.

  String _truncate(String value, {int max = 100}) {
    if (value.length <= max) {
      return value;
    }
    return '${value.substring(0, max)}...';
  }

  List<Map<String, dynamic>> _normalizeTodoEntries(dynamic raw) {
    if (raw == null) {
      return [];
    }
    dynamic decoded = raw;
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        return [];
      }
    }
    if (decoded is! List) {
      return [];
    }
    return decoded
        .whereType<Map>()
        .map((entry) {
          final images = entry['image'] ?? entry['images'];
          final list = <String>[];
          if (images is List) {
            list.addAll(images.map((e) => e.toString()));
          } else if (images is String) {
            list.add(images);
          }
          return {
            'name': entry['name']?.toString() ?? '',
            'mark': entry['mark']?.toString() ?? '',
            'comment': entry['comment']?.toString() ?? '',
            'images': list,
          };
        })
        .toList();
  }

  Future<void> _sendSelectedVisits() async {
    if (_selectedVisits.isEmpty) {
      return;
    }
    final prompt = await showEmailPrompt(
      context,
      title: context.tr('email.send_title', params: {'title': context.tr('nav.visits')}),
      helperText: context.tr('email.recipient'),
    );
    if (prompt == null) {
      return;
    }

    final selected = _visits.where((visit) {
      final id = parseId(visit['id']);
      return id != null && _selectedVisits.contains(id);
    }).toList();

    if (selected.isEmpty) {
      return;
    }

    // Build a payload that mirrors the backend EmailController expectations.
    final payload = <String, dynamic>{
      'to': prompt.email,
      'plantation_id': widget.plantationId,
      'plantation_name': widget.plantationName,
      'visits': selected.map((visit) {
        return {
          'id': parseId(visit['id']),
          'date': visit['date']?.toString() ?? '',
          'phenophase': visit['phenophase']?.toString() ?? '',
          'note': visit['note']?.toString() ?? '',
          'image': visit['image']?.toString() ?? '',
          'todo': _normalizeTodoEntries(visit['todo']),
        };
      }).toList(),
    };
    final name = prompt.name;
    final subject = prompt.subject;
    final body = prompt.body;
    if (name != null) {
      payload['name'] = name;
    }
    if (subject != null) {
      payload['subject'] = subject;
    }
    if (body != null) {
      payload['body'] = body;
    }

    try {
      await widget.api.sendVisitsEmail(payload);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('visits.email_sent'))),
      );
      setState(() {
        _selectedVisits.clear();
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(child: Text(_error!));
    }

    final actions = <Widget>[
      if (_selectedVisits.isNotEmpty)
        FilledButton.tonalIcon(
          onPressed: _sendSelectedVisits,
          icon: const Icon(Icons.email),
          label: Text(
            t.tr(
              'email.send_count',
              params: {'count': _selectedVisits.length.toString()},
            ),
          ),
        ),
      FilledButton.icon(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: Text(t.tr('visits.add_button')),
      ),
    ];

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final actionWrap = Wrap(
              spacing: 8,
              runSpacing: 8,
              children: actions,
            );
            if (constraints.maxWidth < 720) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.tr('nav.visits'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  actionWrap,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    t.tr('nav.visits'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: 12),
                actionWrap,
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        if (_todos.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              t.tr('visits.no_todos_selected'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Expanded(
          child: ListView.separated(
            itemCount: _visits.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final visit = _visits[index];
              final rawDate = visit['date']?.toString() ?? '';
              final title =
                  rawDate.isEmpty
                      ? t.tr('visits.fallback_title', params: {'id': visit['id']?.toString() ?? ''})
                      : formatDisplayDate(rawDate);
              final note = _truncate(visit['note']?.toString() ?? '');
              final imageUrl = visit['image']?.toString();
              final id = parseId(visit['id']) ?? 0;
              final selected = _selectedVisits.contains(id);
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Checkbox(
                        value: selected,
                        onChanged: id == 0
                            ? null
                            : (value) {
                                setState(() {
                                  if (value == true) {
                                    _selectedVisits.add(id);
                                  } else {
                                    _selectedVisits.remove(id);
                                  }
                                });
                              },
                      ),
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: imageUrl == null || imageUrl.isEmpty
                            ? const Icon(Icons.image, size: 24)
                            : Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.broken_image, size: 24),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (note.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                note,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.email),
                            tooltip: t.tr('email.send'),
                            onPressed: id == 0
                                ? null
                                : () async {
                                    setState(() {
                                      _selectedVisits
                                        ..clear()
                                        ..add(id);
                                    });
                                    await _sendSelectedVisits();
                                  },
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit),
                            tooltip: t.tr('action.edit'),
                            onPressed: () => _edit(visit),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            tooltip: t.tr('action.delete'),
                            onPressed: () => _delete(visit),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class VisitFormDialog extends StatefulWidget {
  /// Create/edit dialog for a visit, including per-todo checklists and images.
  const VisitFormDialog({
    super.key,
    required this.api,
    required this.todos,
    this.initial,
  });

  final ApiClient api;
  final List<_TodoInfo> todos;
  final Map<String, dynamic>? initial;

  @override
  State<VisitFormDialog> createState() => _VisitFormDialogState();
}

class _VisitFormDialogState extends State<VisitFormDialog> {
  late final TextEditingController _dateController;
  late final TextEditingController _phenophaseController;
  late final TextEditingController _noteController;
  late List<_VisitTodoEntry> _entries;
  final Set<String> _uploading = {};
  String? _visitImageUrl;
  bool _visitImageUploading = false;

  @override
  void initState() {
    super.initState();
    _dateController = TextEditingController(text: widget.initial?['date']?.toString() ?? '');
    _phenophaseController = TextEditingController(text: widget.initial?['phenophase']?.toString() ?? '');
    _noteController = TextEditingController(text: widget.initial?['note']?.toString() ?? '');
    _entries = _buildEntries();
    _visitImageUrl = widget.initial?['image']?.toString();
  }

  @override
  void dispose() {
    for (final entry in _entries) {
      entry.markController.dispose();
      entry.commentController.dispose();
    }
    _dateController.dispose();
    _phenophaseController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<_VisitTodoEntry> _buildEntries() {
    // Merge existing visit todo data with the currently selected todo list.
    final existing = _parseTodoEntries(widget.initial?['todo']);

    if (widget.todos.isEmpty && existing.isNotEmpty) {
      return existing
          .map(
            (entry) => _VisitTodoEntry(
              name: entry.name,
              mark: entry.mark,
              comment: entry.comment,
              images: List<String>.from(entry.images),
            ),
          )
          .toList();
    }

    return widget.todos.map((todo) {
      final match = existing.firstWhere(
        (entry) => entry.name == todo.name,
        orElse: () => _TodoSnapshot(name: todo.name),
      );
      return _VisitTodoEntry(
        name: todo.name,
        mark: match.mark,
        comment: match.comment,
        images: List<String>.from(match.images),
      );
    }).toList();
  }

  List<_TodoSnapshot> _parseTodoEntries(dynamic raw) {
    if (raw == null) {
      return [];
    }
    dynamic decoded = raw;
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        return [];
      }
    }
    if (decoded is! List) {
      return [];
    }
    return decoded
        .whereType<Map>()
        .map((entry) {
          final images = entry['image'];
          final list = <String>[];
          if (images is List) {
            list.addAll(images.map((e) => e.toString()));
          } else if (images is String) {
            list.add(images);
          }
          return _TodoSnapshot(
            name: entry['name']?.toString() ?? context.tr('todos.todo_fallback'),
            mark: entry['mark']?.toString() ?? '',
            comment: entry['comment']?.toString() ?? '',
            images: list,
          );
        })
        .toList();
  }

  bool get _isMobile {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Future<List<_PickedFile>> _pickImages({bool fromCamera = false}) async {
    // Mobile uses ImagePicker; desktop/web uses FilePicker with bytes.
    if (_isMobile && fromCamera) {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.camera);
      if (file == null) {
        return [];
      }
      final bytes = await file.readAsBytes();
      return [
        _PickedFile(bytes: bytes, name: file.name.isNotEmpty ? file.name : path.basename(file.path)),
      ];
    }

    if (_isMobile) {
      final picker = ImagePicker();
      final files = await picker.pickMultiImage();
      if (files.isEmpty) {
        return [];
      }
      return Future.wait(
        files.map((file) async {
          final bytes = await file.readAsBytes();
          return _PickedFile(bytes: bytes, name: file.name.isNotEmpty ? file.name : path.basename(file.path));
        }),
      );
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty) {
      return [];
    }
    return result.files
        .where((file) => file.bytes != null)
        .map((file) => _PickedFile(bytes: file.bytes!, name: file.name))
        .toList();
  }

  Future<void> _addImages(_VisitTodoEntry entry, {bool fromCamera = false}) async {
    if (_uploading.contains(entry.name)) {
      return;
    }
    setState(() {
      _uploading.add(entry.name);
    });

    try {
      // Upload each selected image and store the returned URL.
      final picked = await _pickImages(fromCamera: fromCamera);
      for (final file in picked) {
        final uploaded = await widget.api.uploadMediaBytes(
          bytes: file.bytes,
          filename: file.name,
        );
        final url = uploaded['url']?.toString();
        if (url != null && url.isNotEmpty) {
          entry.images.add(url);
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploading.remove(entry.name);
        });
      }
    }
  }

  void _removeImage(_VisitTodoEntry entry, String url) {
    setState(() {
      entry.images.remove(url);
    });
  }

  Future<void> _pickVisitImage({bool fromCamera = false}) async {
    if (_visitImageUploading) {
      return;
    }
    setState(() {
      _visitImageUploading = true;
    });

    try {
      final picked = await _pickImages(fromCamera: fromCamera);
      if (picked.isEmpty) {
        return;
      }
      final file = picked.first;
      final uploaded = await widget.api.uploadMediaBytes(
        bytes: file.bytes,
        filename: file.name,
      );
      final url = uploaded['url']?.toString();
      if (url != null && url.isNotEmpty) {
        setState(() {
          _visitImageUrl = url;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _visitImageUploading = false;
        });
      }
    }
  }

  bool _isCompleted(_VisitTodoEntry entry) {
    return entry.markController.text.trim().isNotEmpty ||
        entry.commentController.text.trim().isNotEmpty ||
        entry.images.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return AlertDialog(
      title: Text(
        widget.initial == null ? t.tr('visits.add_title') : t.tr('visits.edit_title'),
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _dateController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: t.tr('field.date'),
                  suffixIcon: const Icon(Icons.calendar_today),
                ),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: initialDateFrom(_dateController.text),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    _dateController.text = formatIsoDate(picked);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phenophaseController,
                decoration: InputDecoration(labelText: t.tr('field.phenophase')),
              ),
              const SizedBox(height: 12),
              if (_entries.isEmpty)
                Text(
                  t.tr('visits.no_todos_selected_short'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (_entries.isNotEmpty) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    t.tr('todos.title'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 6),
                Divider(color: Theme.of(context).dividerColor),
                const SizedBox(height: 8),
              ],
              ..._entries.map((entry) {
                final isUploading = _uploading.contains(entry.name);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    title: Row(
                      children: [
                        Expanded(child: Text(entry.name)),
                        if (_isCompleted(entry))
                          const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 18,
                          ),
                      ],
                    ),
                    childrenPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    children: [
                      TextField(
                        controller: entry.markController,
                        decoration: InputDecoration(labelText: t.tr('field.mark')),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: entry.commentController,
                        decoration: InputDecoration(labelText: t.tr('field.comment')),
                        maxLines: 2,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: entry.images
                              .map(
                                (url) => _Thumbnail(
                                  url: url,
                                  onRemove: () => _removeImage(entry, url),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: isUploading ? null : () => _addImages(entry),
                            icon: isUploading
                                ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.photo_library),
                            label: Text(t.tr('action.add_images')),
                          ),
                          if (_isMobile)
                            FilledButton.tonalIcon(
                              onPressed: isUploading ? null : () => _addImages(entry, fromCamera: true),
                              icon: const Icon(Icons.photo_camera),
                              label: Text(t.tr('action.camera')),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  t.tr('visits.image_label'),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _visitImageUrl == null || _visitImageUrl!.isEmpty
                        ? const Icon(Icons.image, size: 28)
                        : Image.network(
                            _visitImageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.broken_image, size: 28),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: _visitImageUploading ? null : () => _pickVisitImage(),
                          icon: _visitImageUploading
                              ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.photo_library),
                          label: Text(t.tr('action.upload')),
                        ),
                        if (_isMobile)
                          FilledButton.tonalIcon(
                            onPressed:
                                _visitImageUploading ? null : () => _pickVisitImage(fromCamera: true),
                            icon: const Icon(Icons.photo_camera),
                            label: Text(t.tr('action.camera')),
                          ),
                        if (_visitImageUrl != null && _visitImageUrl!.isNotEmpty)
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _visitImageUrl = null;
                              });
                            },
                            icon: const Icon(Icons.delete_outline),
                            label: Text(t.tr('action.remove')),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                decoration: InputDecoration(labelText: t.tr('field.note')),
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.tr('action.cancel')),
        ),
        FilledButton(
          onPressed: () {
            final todoPayload = _entries.map((entry) {
              return {
                'name': entry.name,
                'mark': entry.markController.text.trim(),
                'comment': entry.commentController.text.trim(),
                'image': entry.images,
              };
            }).toList();
            Navigator.of(context).pop({
              'date': _dateController.text.trim(),
              'phenophase': _phenophaseController.text.trim(),
              'image': _visitImageUrl,
              'note': _noteController.text.trim(),
              'todo': todoPayload,
            });
          },
          child: Text(t.tr('action.save')),
        ),
      ],
    );
  }

  // _initialDate and _formatDate are centralized in utils/date_utils.dart.
}

class _TodoInfo {
  const _TodoInfo({required this.id, required this.name});

  final int id;
  final String name;
}

class _PickedFile {
  const _PickedFile({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}

class _VisitTodoEntry {
  _VisitTodoEntry({
    required this.name,
    this.mark = '',
    this.comment = '',
    List<String>? images,
  })  : images = images ?? [],
        markController = TextEditingController(text: mark),
        commentController = TextEditingController(text: comment);

  final String name;
  final String mark;
  final String comment;
  final List<String> images;
  final TextEditingController markController;
  final TextEditingController commentController;
}

class _TodoSnapshot {
  const _TodoSnapshot({
    required this.name,
    this.mark = '',
    this.comment = '',
    this.images = const [],
  });

  final String name;
  final String mark;
  final String comment;
  final List<String> images;
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.url,
    required this.onRemove,
  });

  final String url;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              url,
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image),
              ),
              loadingBuilder: (context, child, progress) {
                if (progress == null) {
                  return child;
                }
                return Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: InkWell(
              onTap: onRemove,
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface.withOpacity(0.8),
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(2),
                child: const Icon(
                  Icons.close,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
