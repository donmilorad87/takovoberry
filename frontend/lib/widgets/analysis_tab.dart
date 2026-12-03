import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/api_client.dart';
import '../utils/date_utils.dart';
import '../utils/id_utils.dart';
import 'email_prompt.dart';
import 'media_preview.dart';

class AnalysisTab extends StatefulWidget {
  /// Generic analysis tab (water/soil/SAP) with PDF upload + email selection.
  const AnalysisTab({
    super.key,
    required this.title,
    required this.titleKey,
    required this.analysisType,
    required this.api,
    required this.plantationId,
    required this.plantationName,
    required this.loadItems,
    required this.createItem,
    required this.getItem,
    required this.updateItem,
    required this.deleteItem,
  });

  final String title;
  final String titleKey;
  final String analysisType;
  final ApiClient api;
  final int plantationId;
  final String plantationName;
  final Future<List<dynamic>> Function() loadItems;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> payload) createItem;
  final Future<Map<String, dynamic>> Function(int id) getItem;
  final Future<Map<String, dynamic>> Function(int id, Map<String, dynamic> payload) updateItem;
  final Future<Map<String, dynamic>> Function(int id) deleteItem;

  @override
  State<AnalysisTab> createState() => _AnalysisTabState();
}

class _AnalysisTabState extends State<AnalysisTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  final Set<int> _selectedItems = {};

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
      final data = await widget.loadItems();
      _setState(() {
        _items = data.cast<Map<String, dynamic>>();
        _selectedItems.clear();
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
    await _runAction(() => widget.createItem(payload));
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    Map<String, dynamic> fresh = item;
    try {
      fresh = await widget.getItem(id);
    } catch (_) {}

    final payload = await _showForm(initial: fresh);
    if (payload == null) {
      return;
    }
    await _runAction(() => widget.updateItem(id, payload));
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('analysis.delete_title')),
        content: Text(context.tr('analysis.delete_body')),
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

    await _runAction(() => widget.deleteItem(id));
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

  Future<void> _sendSelected() async {
    if (_selectedItems.isEmpty) {
      return;
    }

    final prompt = await showEmailPrompt(
      context,
      title: context.tr('email.send_title', params: {'title': widget.title}),
      helperText: context.tr('email.recipient'),
    );
    if (prompt == null) {
      return;
    }

    final selected = _items.where((item) {
      final id = parseId(item['id']);
      return id != null && _selectedItems.contains(id);
    }).toList();

    if (selected.isEmpty) {
      return;
    }

    // Payload is normalized into the backend email report schema.
    final payload = <String, dynamic>{
      'to': prompt.email,
      'plantation_id': widget.plantationId,
      'plantation_name': widget.plantationName,
      'analyses': selected
          .map((item) => {
                'type': widget.analysisType,
                'date': item[widget.titleKey]?.toString() ?? '',
                'url': item['url']?.toString() ?? '',
              })
          .toList(),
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
      await widget.api.sendAnalysesEmail(payload);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('analysis.email_sent'))),
      );
      setState(() {
        _selectedItems.clear();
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

  Future<Map<String, dynamic>?> _showForm({Map<String, dynamic>? initial}) async {
    final dateController = TextEditingController(text: initial?['date']?.toString() ?? '');
    final urlController = TextEditingController(text: initial?['url']?.toString() ?? '');

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        bool uploading = false;
        String? uploadError;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickAndUpload() async {
              // Select a PDF and upload to the backend media endpoint.
              final selection = await FilePicker.pickFile(
                type: FileType.custom,
                allowedExtensions: ['pdf'],
              );
              if (selection == null) {
                return;
              }
              final file = selection;
              final Uint8List bytes;
              try {
                bytes = await file.readAsBytes();
              } catch (error) {
                debugPrint('PDF read failed: $error');
                setDialogState(() {
                  uploadError = context.tr('error.read_file');
                });
                return;
              }

              setDialogState(() {
                uploading = true;
                uploadError = null;
              });

              try {
                final uploaded = await widget.api.uploadMediaBytes(
                  bytes: bytes,
                  filename: file.name,
                );
                urlController.text = uploaded['url']?.toString() ?? '';
              } catch (error) {
                setDialogState(() {
                  uploadError = error.toString();
                });
              } finally {
                setDialogState(() {
                  uploading = false;
                });
              }
            }

            return AlertDialog(
              title: Text(
                initial == null
                    ? context.tr('analysis.add_title', params: {'title': widget.title})
                    : context.tr('analysis.edit_title', params: {'title': widget.title}),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: dateController,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: context.tr('field.date'),
                        suffixIcon: const Icon(Icons.calendar_today),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: initialDateFrom(dateController.text),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          dateController.text = formatIsoDate(picked);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: urlController,
                      decoration: InputDecoration(labelText: context.tr('analysis.pdf_url')),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.tonalIcon(
                        onPressed: uploading ? null : pickAndUpload,
                        icon: uploading
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.upload_file),
                        label: Text(context.tr('analysis.upload_pdf')),
                      ),
                    ),
                    if (uploadError != null) ...[
                      const SizedBox(height: 8),
                      Text(uploadError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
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
                      'date': dateController.text.trim(),
                      'url': urlController.text.trim(),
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

    dateController.dispose();
    urlController.dispose();

    return result;
  }

  // NOTE: date formatting and PDF preview helpers are shared via utils/widgets.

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
      if (_selectedItems.isNotEmpty)
        FilledButton.tonalIcon(
          onPressed: _sendSelected,
          icon: const Icon(Icons.email),
          label: Text(
            t.tr(
              'email.send_count',
              params: {'count': _selectedItems.length.toString()},
            ),
          ),
        ),
      FilledButton.icon(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: Text(t.tr('analysis.add_button', params: {'title': widget.title})),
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
                    widget.title,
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
                    widget.title,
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
        Expanded(
          child: ListView.separated(
            itemCount: _items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = _items[index];
              final rawDate = item[widget.titleKey]?.toString() ?? '';
              final dateText = formatDisplayDate(rawDate);
              final url = item['url']?.toString() ?? '';
              final id = parseId(item['id']) ?? 0;
              final selected = _selectedItems.contains(id);
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
                child: InkWell(
                  onTap: () => showPdfPreview(context, url),
                  borderRadius: BorderRadius.circular(12),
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
                                      _selectedItems.add(id);
                                    } else {
                                      _selectedItems.remove(id);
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
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.picture_as_pdf,
                            size: 28,
                            color: Colors.redAccent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                dateText.isEmpty
                                    ? t.tr(
                                        'analysis.fallback_title',
                                        params: {'id': item['id']?.toString() ?? ''},
                                      )
                                    : dateText,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                url,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              tooltip: t.tr('action.edit'),
                              onPressed: () => _edit(item),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              tooltip: t.tr('action.delete'),
                              onPressed: () => _delete(item),
                            ),
                          ],
                        ),
                      ],
                    ),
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
