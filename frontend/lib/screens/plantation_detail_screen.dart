import 'dart:convert';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../l10n/language_controller.dart';
import '../services/api_client.dart';
import '../theme/theme_controller.dart';
import '../widgets/analysis_tab.dart';
import '../widgets/app_navigation_shell.dart';
import '../widgets/infrastructure_tab.dart';
import '../widgets/transaction_tab.dart';
import '../widgets/visit_tab.dart';

class PlantationDetailScreen extends StatefulWidget {
  const PlantationDetailScreen({
    super.key,
    required this.api,
    required this.plantationId,
    required this.onLogout,
    required this.onUpdated,
    required this.themeController,
    required this.languageController,
  });

  final ApiClient api;
  final int plantationId;
  final Future<void> Function() onLogout;
  final ValueChanged<Map<String, dynamic>> onUpdated;
  final ThemeController themeController;
  final LanguageController languageController;

  @override
  State<PlantationDetailScreen> createState() => _PlantationDetailScreenState();
}

class _PlantationDetailScreenState extends State<PlantationDetailScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _plantation;
  bool _loading = true;
  String? _error;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadPlantation();
  }

  Future<void> _loadPlantation() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await widget.api.getPlantation(widget.plantationId);
      setState(() {
        _plantation = data;
      });
      widget.onUpdated(data);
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

  List<int> _selectedTodos() {
    final raw = _plantation?['todo_list'];
    if (raw == null) {
      return [];
    }
    try {
      if (raw is String) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded.map((e) => int.tryParse('$e') ?? 0).where((e) => e > 0).toList();
        }
      }
      if (raw is List) {
        return raw.map((e) => int.tryParse('$e') ?? 0).where((e) => e > 0).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _updateTodoList(Set<int> selected) async {
    try {
      final updated = await widget.api.updatePlantation(
        widget.plantationId,
        {'todo_list': selected.toList()},
      );
      setState(() {
        _plantation = updated;
      });
      widget.onUpdated(updated);
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(t.tr('plantations.detail_title'))),
        body: Center(child: Text(_error!)),
      );
    }

    final plantation = _plantation ?? {};
    final selectedTodos = _selectedTodos().toSet();

    final screens = [
      TodosTab(
        key: ValueKey('todos-${selectedTodos.join(',')}'),
        api: widget.api,
        selectedIds: selectedTodos,
        onSelectionChanged: _updateTodoList,
      ),
      InfrastructureTab(
        api: widget.api,
        plantationId: widget.plantationId,
        plantationName: plantation['name']?.toString() ?? '',
      ),
      TransactionTab(
        api: widget.api,
        plantationId: widget.plantationId,
      ),
      VisitTab(
        key: ValueKey(selectedTodos.join(',')),
        api: widget.api,
        plantationId: widget.plantationId,
        selectedTodoIds: selectedTodos,
        plantationName: plantation['name']?.toString() ?? '',
      ),
      AnalysisTab(
        title: t.tr('nav.water_analysis'),
        titleKey: 'date',
        analysisType: 'water',
        api: widget.api,
        plantationId: widget.plantationId,
        plantationName: plantation['name']?.toString() ?? '',
        loadItems: () => widget.api.getWaterAnalyses(widget.plantationId),
        createItem: (payload) => widget.api.createWaterAnalysis(widget.plantationId, payload),
        getItem: (id) => widget.api.getWaterAnalysis(id),
        updateItem: (id, payload) => widget.api.updateWaterAnalysis(id, payload),
        deleteItem: (id) => widget.api.deleteWaterAnalysis(id),
      ),
      AnalysisTab(
        title: t.tr('nav.soil_analysis'),
        titleKey: 'date',
        analysisType: 'soil',
        api: widget.api,
        plantationId: widget.plantationId,
        plantationName: plantation['name']?.toString() ?? '',
        loadItems: () => widget.api.getSoilAnalyses(widget.plantationId),
        createItem: (payload) => widget.api.createSoilAnalysis(widget.plantationId, payload),
        getItem: (id) => widget.api.getSoilAnalysis(id),
        updateItem: (id, payload) => widget.api.updateSoilAnalysis(id, payload),
        deleteItem: (id) => widget.api.deleteSoilAnalysis(id),
      ),
      AnalysisTab(
        title: t.tr('nav.sap_analysis'),
        titleKey: 'date',
        analysisType: 'sap',
        api: widget.api,
        plantationId: widget.plantationId,
        plantationName: plantation['name']?.toString() ?? '',
        loadItems: () => widget.api.getSapAnalyses(widget.plantationId),
        createItem: (payload) => widget.api.createSapAnalysis(widget.plantationId, payload),
        getItem: (id) => widget.api.getSapAnalysis(id),
        updateItem: (id, payload) => widget.api.updateSapAnalysis(id, payload),
        deleteItem: (id) => widget.api.deleteSapAnalysis(id),
      ),
    ];

    final destinations = [
      AppDestination(t.tr('nav.todos'), Icons.checklist),
      AppDestination(t.tr('nav.infrastructure'), Icons.warehouse),
      AppDestination(t.tr('nav.transactions'), Icons.payments),
      AppDestination(t.tr('nav.visits'), Icons.event_available),
      AppDestination(t.tr('nav.water_analysis'), Icons.water_drop),
      AppDestination(t.tr('nav.soil_analysis'), Icons.terrain),
      AppDestination(t.tr('nav.sap_analysis'), Icons.eco),
    ];

    return AppNavigationShell(
      destinations: destinations,
      selectedIndex: _tabIndex,
      onSelect: (value) => setState(() => _tabIndex = value),
      onLogout: widget.onLogout,
      themeMode: widget.themeController.mode,
      onThemeModeChanged: (mode) => widget.themeController.setMode(mode),
      onToggleTheme: () => widget.themeController.toggle(Theme.of(context).brightness),
      languageCode: widget.languageController.code,
      onLanguageChanged: (locale) => widget.languageController.setLocale(locale),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 8),
                Text(
                  plantation['name']?.toString() ?? t.tr('plantations.fallback_name'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: screens,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TodosTab extends StatefulWidget {
  const TodosTab({
    super.key,
    required this.api,
    required this.selectedIds,
    required this.onSelectionChanged,
  });

  final ApiClient api;
  final Set<int> selectedIds;
  final ValueChanged<Set<int>> onSelectionChanged;

  @override
  State<TodosTab> createState() => _TodosTabState();
}

class _TodosTabState extends State<TodosTab> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _todos = [];
  late Set<int> _selected;

  void _setState(VoidCallback fn) {
    if (!mounted) {
      return;
    }
    setState(fn);
  }

  @override
  void initState() {
    super.initState();
    _selected = Set<int>.from(widget.selectedIds);
    _load();
  }

  Future<void> _load() async {
    _setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await widget.api.getTodos();
      _setState(() {
        _todos = data.cast<Map<String, dynamic>>();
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

  Future<void> _createTodo() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('todos.new_title')),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: context.tr('field.name')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('action.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(context.tr('action.create')),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == null || result.isEmpty) {
      return;
    }

    try {
      await widget.api.createTodo({'name': result});
      await _load();
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _deleteTodo(Map<String, dynamic> todo) async {
    final id = todo['id'] is num ? (todo['id'] as num).toInt() : null;
    if (id == null) {
      return;
    }
    await widget.api.deleteTodo(id);
    _selected.remove(id);
    widget.onSelectionChanged(_selected);
    await _load();
  }

  Future<void> _editTodo(Map<String, dynamic> todo) async {
    final id = todo['id'] is num ? (todo['id'] as num).toInt() : null;
    if (id == null) {
      return;
    }

    final controller = TextEditingController(text: todo['name']?.toString() ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('todos.edit_title')),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: context.tr('field.name')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('action.cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(context.tr('action.save')),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == null || result.isEmpty) {
      return;
    }

    await widget.api.updateTodo(id, {'name': result});
    await _load();
  }

  void _toggle(int id, bool selected) {
    setState(() {
      if (selected) {
        _selected.add(id);
      } else {
        _selected.remove(id);
      }
    });
    widget.onSelectionChanged(_selected);
  }

  Widget _headerCell(String text) {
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

  Widget _rowCell(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: child,
      ),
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

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              t.tr('nav.todos'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            FilledButton.icon(
              onPressed: _createTodo,
              icon: const Icon(Icons.add),
              label: Text(t.tr('todos.add_button')),
            ),
          ],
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
                  1: FlexColumnWidth(6),
                  2: FlexColumnWidth(2),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder(
                  horizontalInside: BorderSide(color: Theme.of(context).dividerColor),
                  verticalInside: BorderSide(color: Theme.of(context).dividerColor),
                ),
                children: [
                  TableRow(
                    children: [
                      _headerCell(t.tr('todos.use_todo')),
                      _headerCell(t.tr('todos.todo_name')),
                      _headerCell(t.tr('table.action')),
                    ],
                  ),
                  ..._todos.map((todo) {
                    final id = todo['id'] is num ? (todo['id'] as num).toInt() : 0;
                    final name = todo['name']?.toString() ?? t.tr('todos.todo_fallback');
                    return TableRow(
                      children: [
                        _rowCell(
                          Checkbox(
                            value: _selected.contains(id),
                            onChanged: (value) => _toggle(id, value ?? false),
                          ),
                        ),
                        _rowCell(Text(name)),
                        _rowCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                tooltip: t.tr('action.edit'),
                                onPressed: () => _editTodo(todo),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                tooltip: t.tr('action.delete'),
                                onPressed: () => _deleteTodo(todo),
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
