import 'dart:convert';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../utils/date_utils.dart';
import '../utils/id_utils.dart';

class FieldSpec {
  const FieldSpec({
    required this.key,
    required this.label,
    this.type = FieldType.text,
    this.multiline = false,
  });

  final String key;
  final String label;
  final FieldType type;
  final bool multiline;
}

enum FieldType { text, number, boolean, json, date }

class ResourceTab extends StatefulWidget {
  /// Generic CRUD UI for simple resources (todos, transactions, etc.).
  const ResourceTab({
    super.key,
    required this.title,
    required this.loadItems,
    required this.createItem,
    required this.getItem,
    required this.updateItem,
    required this.deleteItem,
    required this.fields,
    required this.titleKey,
  });

  final String title;
  final Future<List<dynamic>> Function() loadItems;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> payload) createItem;
  final Future<Map<String, dynamic>> Function(int id) getItem;
  final Future<Map<String, dynamic>> Function(int id, Map<String, dynamic> payload) updateItem;
  final Future<Map<String, dynamic>> Function(int id) deleteItem;
  final List<FieldSpec> fields;
  final String titleKey;

  @override
  State<ResourceTab> createState() => _ResourceTabState();
}

class _ResourceTabState extends State<ResourceTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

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
        title: Text(context.tr('resource.delete_title')),
        content: Text(context.tr('resource.delete_body')),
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

  Future<Map<String, dynamic>?> _showForm({Map<String, dynamic>? initial}) async {
    // Build controllers for each field so dialogs can edit current values.
    final controllers = <String, TextEditingController>{};
    final boolValues = <String, bool>{};

    for (final field in widget.fields) {
      final raw = initial != null ? initial[field.key] : null;
      if (field.type == FieldType.boolean) {
        boolValues[field.key] = _boolValue(raw);
      } else {
        controllers[field.key] = TextEditingController(text: _stringValue(raw, field));
      }
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                initial == null
                    ? context.tr('resource.create_title', params: {'title': widget.title})
                    : context.tr('resource.edit_title', params: {'title': widget.title}),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: widget.fields.map((field) {
                    if (field.type == FieldType.boolean) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SwitchListTile(
                          value: boolValues[field.key] ?? false,
                          title: Text(field.label),
                          onChanged: (value) {
                            setDialogState(() {
                              boolValues[field.key] = value;
                            });
                          },
                        ),
                      );
                    }
                    final controller = controllers[field.key]!;
                    if (field.type == FieldType.date) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextField(
                          controller: controller,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: field.label,
                            suffixIcon: const Icon(Icons.calendar_today),
                          ),
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: initialDateFrom(controller.text),
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              controller.text = formatIsoDate(picked);
                            }
                          },
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextField(
                        controller: controller,
                        keyboardType: field.type == FieldType.number
                            ? TextInputType.number
                            : (field.multiline ? TextInputType.multiline : TextInputType.text),
                        maxLines: field.multiline ? 4 : 1,
                        decoration: InputDecoration(labelText: field.label),
                      ),
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.tr('action.cancel')),
                ),
                FilledButton(
                  onPressed: () {
                    final payload = <String, dynamic>{};
                    for (final field in widget.fields) {
                      if (field.type == FieldType.boolean) {
                        payload[field.key] = boolValues[field.key] ?? false;
                      } else {
                        payload[field.key] = controllers[field.key]?.text.trim() ?? '';
                      }
                    }
                    Navigator.of(context).pop(payload);
                  },
                  child: Text(context.tr('action.save')),
                ),
              ],
            );
          },
        );
      },
    );

    for (final controller in controllers.values) {
      controller.dispose();
    }

    if (result == null) {
      return null;
    }

    // Normalize typed values (numbers, dates, booleans, JSON) before submit.
    final parsed = <String, dynamic>{};
    for (final field in widget.fields) {
      final value = result[field.key];
      if (field.type == FieldType.number) {
        parsed[field.key] = double.tryParse(value as String? ?? '') ?? 0;
      } else if (field.type == FieldType.date) {
        parsed[field.key] = (value as String? ?? '').trim();
      } else if (field.type == FieldType.boolean) {
        parsed[field.key] = value == true;
      } else if (field.type == FieldType.json) {
        parsed[field.key] = _parseJsonField(value as String? ?? '');
      } else {
        parsed[field.key] = value ?? '';
      }
    }

    return parsed;
  }

  String _stringValue(dynamic raw, FieldSpec field) {
    if (raw == null) {
      return '';
    }
    if (field.type == FieldType.json) {
      if (raw is String) {
        return raw;
      }
      try {
        return jsonEncode(raw);
      } catch (_) {
        return raw.toString();
      }
    }
    if (field.type == FieldType.date) {
      if (raw is String) {
        return raw;
      }
      if (raw is DateTime) {
        return formatIsoDate(raw);
      }
    }
    return raw.toString();
  }

  bool _boolValue(dynamic raw) {
    if (raw is bool) {
      return raw;
    }
    if (raw is num) {
      return raw != 0;
    }
    if (raw is String) {
      return raw.toLowerCase() == 'true' || raw == '1';
    }
    return false;
  }

  dynamic _parseJsonField(String value) {
    if (value.trim().isEmpty) {
      return [];
    }
    try {
      return jsonDecode(value);
    } catch (_) {
      return value;
    }
  }

  // Date formatting helpers are centralized in utils/date_utils.dart.

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(child: Text(_error!));
    }

    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _create,
            icon: const Icon(Icons.add),
            label: Text(t.tr('resource.add_button', params: {'title': widget.title})),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.separated(
            itemCount: _items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = _items[index];
              final title = item[widget.titleKey]?.toString() ??
                  t.tr('resource.fallback_title', params: {'id': item['id']?.toString() ?? ''});
              return ListTile(
                title: Text(title),
                subtitle: Text(jsonEncode(item), maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _edit(item),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _delete(item),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
