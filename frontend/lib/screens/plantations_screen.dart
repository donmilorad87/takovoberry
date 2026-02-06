import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import '../l10n/language_controller.dart';
import '../services/api_client.dart';
import '../theme/theme_controller.dart';
import '../utils/id_utils.dart';
import 'plantation_detail_screen.dart';

class PlantationsScreen extends StatefulWidget {
  /// Plantation list + CRUD entry point for the app.
  const PlantationsScreen({
    super.key,
    required this.api,
    required this.onLogout,
    required this.themeController,
    required this.languageController,
  });

  final ApiClient api;
  final Future<void> Function() onLogout;
  final ThemeController themeController;
  final LanguageController languageController;

  @override
  State<PlantationsScreen> createState() => _PlantationsScreenState();
}

class _PlantationsScreenState extends State<PlantationsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _plantations = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await widget.api.getPlantations();
      setState(() {
        _plantations = data.cast<Map<String, dynamic>>();
      });
    } catch (error) {
      setState(() {
        _error = error.toString();
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _createPlantation() async {
    final payload = await _showForm();
    if (payload == null) {
      return;
    }

    await _runAction(() => widget.api.createPlantation(payload));
  }

  Future<void> _editPlantation(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    Map<String, dynamic> fresh = item;
    try {
      fresh = await widget.api.getPlantation(id);
    } catch (_) {}

    final payload = await _showForm(initial: fresh);
    if (payload == null) {
      return;
    }
    await _runAction(() => widget.api.updatePlantation(id, payload));
  }

  Future<void> _deletePlantation(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('plantations.delete_title')),
        content: Text(context.tr('plantations.delete_body')),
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

    await _runAction(() => widget.api.deletePlantation(id));
  }

  Future<void> _runAction(Future<dynamic> Function() action) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await action();
      await _load();
    } catch (error) {
      setState(() {
        _error = error.toString();
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<Map<String, dynamic>?> _showForm({Map<String, dynamic>? initial}) async {
    // Compose form controllers and fetch todos for the selection dialog.
    final nameController = TextEditingController(text: initial?['name']?.toString() ?? '');
    final geoController = TextEditingController(text: initial?['geo_location']?.toString() ?? '');
    final areaController = TextEditingController(text: initial?['area']?.toString() ?? '');
    final typeController = TextEditingController(text: initial?['type']?.toString() ?? '');
    final ownerController = TextEditingController(text: initial?['owner']?.toString() ?? '');
    String? imageUrl = initial?['image']?.toString();
    String? uploadError;
    bool uploading = false;
    List<Map<String, dynamic>> todos = [];
    try {
      todos = (await widget.api.getTodos()).cast<Map<String, dynamic>>();
    } catch (_) {}
    Set<int> selectedTodos = _parseTodoList(initial?['todo_list']).toSet();

    Future<Set<int>?> pickTodos(Set<int> current) async {
      // Multi-select dialog for assigning todo templates to a plantation.
      final selected = Set<int>.from(current);
      return showDialog<Set<int>>(
        context: context,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text(context.tr('todos.select_title')),
                content: SizedBox(
                  width: 360,
                  child: todos.isEmpty
                      ? Text(context.tr('todos.empty_create_first'))
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: todos.length,
                          itemBuilder: (context, index) {
                            final todo = todos[index];
                            final id = parseId(todo['id']) ?? 0;
                            final name = todo['name']?.toString() ?? context.tr('todos.todo_fallback');
                            return CheckboxListTile(
                              value: selected.contains(id),
                              onChanged: (value) {
                                setDialogState(() {
                                  if (value == true) {
                                    selected.add(id);
                                  } else {
                                    selected.remove(id);
                                  }
                                });
                              },
                              title: Text(name),
                            );
                          },
                        ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(context.tr('action.cancel')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(selected),
                    child: Text(context.tr('action.apply')),
                  ),
                ],
              );
            },
          );
        },
      );
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickImage({bool fromCamera = false}) async {
              // Upload an image to WordPress and store the resulting URL.
              setDialogState(() {
                uploading = true;
                uploadError = null;
              });
              try {
                if (_isMobile && fromCamera) {
                  final picker = ImagePicker();
                  final file = await picker.pickImage(source: ImageSource.camera);
                  if (file == null) {
                    return;
                  }
                  final bytes = await file.readAsBytes();
                  final uploaded = await widget.api.uploadMediaBytes(
                    bytes: bytes,
                    filename: file.name,
                  );
                  imageUrl = uploaded['url']?.toString();
                } else if (_isMobile) {
                  final picker = ImagePicker();
                  final file = await picker.pickImage(source: ImageSource.gallery);
                  if (file == null) {
                    return;
                  }
                  final bytes = await file.readAsBytes();
                  final uploaded = await widget.api.uploadMediaBytes(
                    bytes: bytes,
                    filename: file.name,
                  );
                  imageUrl = uploaded['url']?.toString();
                } else {
                  final selection = await FilePicker.platform.pickFiles(
                    type: FileType.image,
                    withData: true,
                  );
                  if (selection == null || selection.files.isEmpty) {
                    return;
                  }
                  final file = selection.files.first;
                  if (file.bytes == null) {
                    uploadError = context.tr('error.read_image');
                    return;
                  }
                  final uploaded = await widget.api.uploadMediaBytes(
                    bytes: file.bytes!,
                    filename: file.name,
                  );
                  imageUrl = uploaded['url']?.toString();
                }
              } catch (error) {
                uploadError = error.toString();
              } finally {
                setDialogState(() {
                  uploading = false;
                });
              }
            }

            final selectedNames = todos
                .where((todo) => selectedTodos.contains(parseId(todo['id']) ?? -1))
                .map((todo) => todo['name']?.toString() ?? context.tr('todos.todo_fallback'))
                .toList();

            return AlertDialog(
              title: Text(
                initial == null
                    ? context.tr('plantations.add_title')
                    : context.tr('plantations.edit_title'),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(labelText: context.tr('field.name')),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: geoController,
                      decoration: InputDecoration(labelText: context.tr('field.geo_location')),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: areaController,
                      decoration: InputDecoration(labelText: context.tr('field.area')),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: typeController,
                      decoration: InputDecoration(labelText: context.tr('field.type')),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ownerController,
                      decoration: InputDecoration(labelText: context.tr('field.owner')),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        context.tr('plantations.image_label'),
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: imageUrl == null || imageUrl!.isEmpty
                              ? const Icon(Icons.image, size: 32)
                              : Image.network(
                                  imageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.broken_image, size: 32),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  FilledButton.tonalIcon(
                                    onPressed: uploading ? null : () => pickImage(),
                                    icon: uploading
                                        ? const SizedBox(
                                            height: 16,
                                            width: 16,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Icon(Icons.photo_library),
                                    label: Text(context.tr('action.upload_image')),
                                  ),
                                  if (_isMobile)
                                    FilledButton.tonalIcon(
                                      onPressed: uploading ? null : () => pickImage(fromCamera: true),
                                      icon: const Icon(Icons.photo_camera),
                                      label: Text(context.tr('action.camera')),
                                    ),
                                  if (imageUrl != null && imageUrl!.isNotEmpty)
                                    TextButton.icon(
                                      onPressed: () {
                                        setDialogState(() {
                                          imageUrl = null;
                                        });
                                      },
                                      icon: const Icon(Icons.delete_outline),
                                      label: Text(context.tr('action.remove')),
                                    ),
                                ],
                              ),
                              if (uploadError != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  uploadError!,
                                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.tonalIcon(
                        onPressed: () async {
                          final updated = await pickTodos(selectedTodos);
                          if (updated != null) {
                            setDialogState(() {
                              selectedTodos = updated;
                            });
                          }
                        },
                        icon: const Icon(Icons.checklist),
                        label: Text(
                          context.tr(
                            'todos.select_count',
                            params: {'count': selectedTodos.length.toString()},
                          ),
                        ),
                      ),
                    ),
                    if (selectedNames.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: selectedNames
                            .map((name) => Chip(label: Text(name)))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.tr('action.cancel')),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop({
                      'name': nameController.text.trim(),
                      'geo_location': geoController.text.trim(),
                      'area': areaController.text.trim(),
                      'type': typeController.text.trim(),
                      'owner': ownerController.text.trim(),
                      'image': imageUrl,
                      'todo_list': selectedTodos.toList(),
                    });
                  },
                  child: Text(context.tr('action.save')),
                ),
              ],
            );
          },
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      nameController.dispose();
      geoController.dispose();
      areaController.dispose();
      typeController.dispose();
      ownerController.dispose();
    });

    return result;
  }

  List<int> _parseTodoList(dynamic raw) {
    if (raw == null) {
      return [];
    }
    if (raw is List) {
      return raw.map((e) => int.tryParse('$e') ?? 0).where((e) => e > 0).toList();
    }
    if (raw is String) {
      if (raw.trim().isEmpty) {
        return [];
      }
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded.map((e) => int.tryParse('$e') ?? 0).where((e) => e > 0).toList();
        }
      } catch (_) {}
    }
    return [];
  }

  void _openDetails(Map<String, dynamic> item) {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlantationDetailScreen(
          api: widget.api,
          plantationId: id,
          onLogout: widget.onLogout,
          onUpdated: (updated) {
            setState(() {
              final index = _plantations.indexWhere((p) => p['id'] == updated['id']);
              if (index >= 0) {
                _plantations[index] = updated;
              }
            });
          },
          themeController: widget.themeController,
          languageController: widget.languageController,
        ),
      ),
    );
  }

  bool get _isMobile {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.of(context).size.width < 720;
    final t = context.l10n;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(child: Text(_error!));
    }

    return Container(
      color: Theme.of(context).colorScheme.background,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isNarrow) ...[
              Text(
                t.tr('plantations.title'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _createPlantation,
                  icon: const Icon(Icons.add),
                  label: Text(t.tr('plantations.add_button')),
                ),
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t.tr('plantations.title'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  FilledButton.icon(
                    onPressed: _createPlantation,
                    icon: const Icon(Icons.add),
                    label: Text(t.tr('plantations.add_button')),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: ListView.separated(
                itemCount: _plantations.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = _plantations[index];
                  final title = item['name']?.toString() ?? t.tr('plantations.fallback_name');
                  final geo = item['geo_location']?.toString() ?? '';
                  final imageUrl = item['image']?.toString();
                  final image = Container(
                    width: isNarrow ? double.infinity : 88,
                    height: isNarrow ? 180 : 88,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: imageUrl == null || imageUrl.isEmpty
                        ? const Icon(Icons.image, size: 32)
                        : Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.broken_image, size: 32),
                          ),
                  );

                  final copyButton = FilledButton.tonalIcon(
                    onPressed: geo.isEmpty
                        ? null
                        : () async {
                            await Clipboard.setData(
                              ClipboardData(text: geo),
                            );
                            if (!mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(t.tr('plantations.location_copied'))),
                            );
                          },
                    icon: const Icon(Icons.copy),
                    label: Text(t.tr('plantations.copy_location')),
                  );

                  final actions = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: t.tr('action.edit'),
                        onPressed: () => _editPlantation(item),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        tooltip: t.tr('action.delete'),
                        onPressed: () => _deletePlantation(item),
                      ),
                    ],
                  );

                  final details = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        geo.isEmpty ? t.tr('plantations.no_geo') : geo,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      if (isNarrow)
                        SizedBox(width: double.infinity, child: copyButton)
                      else
                        Align(alignment: Alignment.centerLeft, child: copyButton),
                    ],
                  );

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    child: InkWell(
                      onTap: () => _openDetails(item),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: isNarrow
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  image,
                                  const SizedBox(height: 12),
                                  details,
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: actions,
                                  ),
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  image,
                                  const SizedBox(width: 16),
                                  Expanded(child: details),
                                  actions,
                                ],
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
