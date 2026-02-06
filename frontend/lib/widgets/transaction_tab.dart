import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/api_client.dart';
import '../utils/date_utils.dart';
import '../utils/id_utils.dart';

class TransactionTab extends StatefulWidget {
  /// Finance/transaction table with inline paid toggle.
  const TransactionTab({
    super.key,
    required this.api,
    required this.plantationId,
  });

  final ApiClient api;
  final int plantationId;

  @override
  State<TransactionTab> createState() => _TransactionTabState();
}

class _TransactionTabState extends State<TransactionTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  final Set<int> _updating = {};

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
      final data = await widget.api.getTransactions(widget.plantationId);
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
    await _runAction(() => widget.api.createTransaction(widget.plantationId, payload));
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    Map<String, dynamic> fresh = item;
    try {
      fresh = await widget.api.getTransaction(id);
    } catch (_) {}

    final payload = await _showForm(initial: fresh);
    if (payload == null) {
      return;
    }
    await _runAction(() => widget.api.updateTransaction(id, payload));
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('transactions.delete_title')),
        content: Text(context.tr('transactions.delete_body')),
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

    await _runAction(() => widget.api.deleteTransaction(id));
  }

  Future<void> _togglePaid(Map<String, dynamic> item, bool value) async {
    // Optimistic UI toggle while the server persists the new state.
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    setState(() {
      _updating.add(id);
      item['paid'] = value;
    });

    try {
      await widget.api.updateTransaction(id, {'paid': value});
    } catch (error) {
      setState(() {
        item['paid'] = !(value);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _updating.remove(id);
        });
      }
    }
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
    final dateController = TextEditingController(text: _stringValue(initial?['date']));
    final valueController = TextEditingController(text: _stringValue(initial?['value']));
    final descriptionController =
        TextEditingController(text: _stringValue(initial?['description']));
    bool paid = _boolValue(initial?['paid']);

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                initial == null
                    ? context.tr('transactions.add_title')
                    : context.tr('transactions.edit_title'),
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
                      controller: valueController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: context.tr('field.value')),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 4,
                      decoration: InputDecoration(labelText: context.tr('field.description')),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      value: paid,
                      title: Text(context.tr('transactions.paid')),
                      onChanged: (value) {
                        setDialogState(() {
                          paid = value;
                        });
                      },
                    ),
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
                      'value': valueController.text.trim(),
                      'description': descriptionController.text.trim(),
                      'paid': paid,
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
      dateController.dispose();
      valueController.dispose();
      descriptionController.dispose();
    });

    if (result == null) {
      return null;
    }

    return {
      'date': (result['date'] as String? ?? '').trim(),
      'value': double.tryParse(result['value'] as String? ?? '') ?? 0,
      'description': (result['description'] as String? ?? '').trim(),
      'paid': result['paid'] == true,
    };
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

  String _stringValue(dynamic raw) {
    if (raw == null) {
      return '';
    }
    return raw.toString();
  }

  // Date/ID helpers are centralized in utils/date_utils.dart and utils/id_utils.dart.

  String _truncate(String value, {int max = 100}) {
    if (value.length <= max) {
      return value;
    }
    return '${value.substring(0, max)}...';
  }

  Widget _headerCell(String text, {int flex = 2}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _rowCell(Widget child, {Alignment alignment = Alignment.centerLeft}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Align(
        alignment: alignment,
        child: child,
      ),
    );
  }

  IconButton _compactIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
    );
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
      FilledButton.icon(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: Text(t.tr('transactions.add_button')),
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
                    t.tr('nav.transactions'),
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
                    t.tr('nav.transactions'),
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
          child: SingleChildScrollView(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Table(
                columnWidths: const {
                  0: FlexColumnWidth(2),
                  1: FlexColumnWidth(2),
                  2: FlexColumnWidth(5),
                  3: FlexColumnWidth(2),
                  4: FlexColumnWidth(2),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: BorderSide(color: Theme.of(context).dividerColor),
                  verticalInside: BorderSide(color: Theme.of(context).dividerColor),
                ),
                children: [
                  TableRow(
                    children: [
                      _headerCell(t.tr('field.date')),
                      _headerCell(t.tr('field.value')),
                      _headerCell(t.tr('field.description')),
                      _headerCell(t.tr('transactions.paid')),
                      _headerCell(t.tr('table.action')),
                    ],
                  ),
                  ..._items.map((item) {
                    final id = parseId(item['id']);
                    final date = formatDisplayDate(item['date']?.toString() ?? '');
                    final value = item['value']?.toString() ?? '';
                    final description = _truncate(item['description']?.toString() ?? '');
                    final paid = _boolValue(item['paid']);
                    final updating = id != null && _updating.contains(id);

                    return TableRow(
                      children: [
                        _rowCell(Text(date)),
                        _rowCell(Text(value)),
                        _rowCell(
                          Text(
                            description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        _rowCell(
                          Switch(
                            value: paid,
                            onChanged: updating ? null : (value) => _togglePaid(item, value),
                          ),
                        ),
                        _rowCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _compactIconButton(
                                icon: Icons.edit,
                                tooltip: t.tr('action.edit'),
                                onPressed: () => _edit(item),
                              ),
                              _compactIconButton(
                                icon: Icons.delete,
                                tooltip: t.tr('action.delete'),
                                onPressed: () => _delete(item),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
