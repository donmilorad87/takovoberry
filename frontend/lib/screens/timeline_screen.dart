import 'dart:convert';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/api_client.dart';
import '../utils/date_utils.dart';
import '../widgets/email_prompt.dart';
import '../widgets/media_preview.dart';

class TimelineScreen extends StatefulWidget {
  /// Combined timeline (visits + analyses) with multi-select email export.
  const TimelineScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _plantations = [];
  int? _selectedPlantationId;
  String? _selectedPlantationName;
  List<Map<String, dynamic>> _events = [];
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final Set<String> _selectedEvents = {};

  @override
  void initState() {
    super.initState();
    _loadPlantations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadPlantations() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await widget.api.getPlantations();
      final list = data.cast<Map<String, dynamic>>();
      setState(() {
        _plantations = list;
        _selectedPlantationId = null;
        _events = [];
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

  Future<void> _loadTimeline(int plantationId) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await widget.api.getTimeline(plantationId);
      setState(() {
        _events = data.cast<Map<String, dynamic>>();
        _selectedEvents.clear();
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

  // NOTE: shared date formatting and media preview live in utils/widgets.

  void _openVisitDetails(Map<String, dynamic> event) {
    // Render visit details + todo accordion in a modal dialog.
    final payload = (event['payload'] as Map<String, dynamic>?) ?? {};
    final todos = _parseTodoEntries(payload['todo']);
    final note = payload['note']?.toString() ?? '';
    final imageUrl = payload['image']?.toString() ?? '';
    final phenophase = payload['phenophase']?.toString() ?? '';
    final date = formatDisplayDate(event['date']?.toString() ?? '');
    final expandedTodos = List<bool>.filled(todos.length, false);

    showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          child: SizedBox(
            width: 640,
            height: 600,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('visits.title_singular'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (date.isNotEmpty)
                        _InfoRow(label: context.tr('field.date'), value: date, emphasize: true),
                      if (phenophase.isNotEmpty)
                        _InfoRow(
                          label: context.tr('field.phenophase'),
                          value: phenophase,
                          emphasize: true,
                        ),
                      if (todos.isEmpty)
                        Text(
                          context.tr('visits.no_todos_recorded'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      if (todos.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Theme.of(context).dividerColor,
                                width: 1,
                              ),
                            ),
                          ),
                          child: Text(
                            context.tr('todos.title'),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                          ),
                        ),
                        const SizedBox(height: 6),
                        StatefulBuilder(
                          builder: (context, setExpandedState) {
                            return Column(
                              children: List.generate(todos.length, (index) {
                                final todo = todos[index];
                                final isExpanded = expandedTodos[index];
                                return Container(
                                  decoration: BoxDecoration(
                                    border: isExpanded
                                        ? Border(
                                            bottom: BorderSide(
                                              color: Theme.of(context).dividerColor,
                                              width: 1,
                                            ),
                                          )
                                        : null,
                                  ),
                                  child: ExpansionTile(
                                    title: Text(todo.name),
                                    shape: const Border(),
                                    collapsedShape: const Border(),
                                    onExpansionChanged: (expanded) {
                                      setExpandedState(() {
                                        expandedTodos[index] = expanded;
                                      });
                                    },
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            if (todo.mark.isNotEmpty)
                                              _InfoRow(
                                                label: context.tr('field.mark'),
                                                value: todo.mark,
                                              ),
                                            if (todo.comment.isNotEmpty)
                                              _InfoRow(
                                                label: context.tr('field.comment'),
                                                value: todo.comment,
                                              ),
                                            if (todo.images.isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: 8,
                                                children: todo.images
                                                    .map((url) => _Thumbnail(
                                                          url: url,
                                                          onTap: () => showImagePreview(context, url),
                                                        ))
                                                    .toList(),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ],
                      if (note.isNotEmpty)
                        _InfoRow(label: context.tr('field.note'), value: note, emphasize: true),
                      if (imageUrl.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => showImagePreview(context, imageUrl),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                height: 220,
                                width: double.infinity,
                                errorBuilder: (_, __, ___) => Container(
                                  height: 220,
                                  alignment: Alignment.center,
                                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                  child: const Icon(Icons.broken_image),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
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

  void _selectPlantation(Map<String, dynamic> plantation) {
    final id = plantation['id'] is num ? (plantation['id'] as num).toInt() : null;
    if (id == null) {
      return;
    }
    setState(() {
      _selectedPlantationId = id;
      _searchController.text = plantation['name']?.toString() ?? '';
      _selectedPlantationName = plantation['name']?.toString() ?? '';
      _selectedEvents.clear();
    });
    _loadTimeline(id);
  }

  void _openDetailsForEvent(Map<String, dynamic> event) {
    // Visits show a details dialog, analyses open the PDF preview.
    final type = event['type']?.toString() ?? '';
    final payload = (event['payload'] as Map<String, dynamic>?) ?? {};
    if (type == 'visit') {
      _openVisitDetails(event);
      return;
    }
    if (type == 'water_analysis' || type == 'soil_analysis' || type == 'sap_analysis') {
      final url = payload['url']?.toString() ?? '';
      showPdfPreview(context, url);
    }
  }

  String _eventTitle(String type) {
    switch (type) {
      case 'visit':
        return context.tr('visits.title_singular');
      case 'water_analysis':
        return context.tr('nav.water_analysis');
      case 'soil_analysis':
        return context.tr('nav.soil_analysis');
      case 'sap_analysis':
        return context.tr('nav.sap_analysis');
      default:
        return type.replaceAll('_', ' ');
    }
  }

  String _eventSubtitle(Map<String, dynamic> event) {
    final type = event['type']?.toString() ?? '';
    final payload = (event['payload'] as Map<String, dynamic>?) ?? {};
    if (type == 'visit') {
      final note = payload['note']?.toString() ?? '';
      return note;
    }
    if (type == 'water_analysis' || type == 'soil_analysis' || type == 'sap_analysis') {
      return payload['url']?.toString() ?? '';
    }
    return '';
  }

  String? _eventImageUrl(Map<String, dynamic> event) {
    final type = event['type']?.toString() ?? '';
    final payload = (event['payload'] as Map<String, dynamic>?) ?? {};
    if (type == 'visit') {
      final image = payload['image']?.toString() ?? '';
      return image.isEmpty ? null : image;
    }
    return null;
  }

  IconData _eventIcon(String type) {
    switch (type) {
      case 'visit':
        return Icons.event_available;
      case 'water_analysis':
        return Icons.water_drop;
      case 'soil_analysis':
        return Icons.terrain;
      case 'sap_analysis':
        return Icons.eco;
      default:
        return Icons.timeline;
    }
  }

  String _eventKey(Map<String, dynamic> event) {
    // Stable key for selection across mixed event types.
    final type = event['type']?.toString() ?? 'event';
    final id = event['id']?.toString() ?? '';
    return '$type-$id';
  }

  Future<void> _sendSelectedTimelineEmail() async {
    if (_selectedEvents.isEmpty) {
      return;
    }

    final prompt = await showEmailPrompt(
      context,
      title: context.tr('email.send_title', params: {'title': context.tr('nav.timeline')}),
      helperText: context.tr('email.recipient'),
    );
    if (prompt == null) {
      return;
    }

    final selected = _events.where((event) => _selectedEvents.contains(_eventKey(event))).toList();
    if (selected.isEmpty) {
      return;
    }

    // Payload includes normalized event payloads (visit todos may be JSON strings).
    final payload = <String, dynamic>{
      'to': prompt.email,
      'plantation_id': _selectedPlantationId,
      'plantation_name': _selectedPlantationName ?? '',
      'events': selected.map((event) {
        final payload = (event['payload'] as Map<String, dynamic>?) ?? {};
        final normalized = Map<String, dynamic>.from(payload);
        final todo = normalized['todo'];
        if (todo is String && todo.trim().isNotEmpty) {
          try {
            normalized['todo'] = jsonDecode(todo);
          } catch (_) {}
        }
        return {
          'id': event['id'],
          'type': event['type'],
          'date': event['date'],
          'payload': normalized,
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
      await widget.api.sendTimelineEmail(payload);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('timeline.email_sent'))),
      );
      setState(() {
        _selectedEvents.clear();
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

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_selectedPlantationId == null) ...[
            Text(
              t.tr('nav.timeline'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return RawAutocomplete<Map<String, dynamic>>(
                  textEditingController: _searchController,
                  focusNode: _searchFocusNode,
                  displayStringForOption: (option) => option['name']?.toString() ?? '',
                  optionsBuilder: (textEditingValue) {
                    final query = textEditingValue.text.toLowerCase();
                    if (query.isEmpty) {
                      return _plantations;
                    }
                    return _plantations.where((plantation) {
                      final name = plantation['name']?.toString().toLowerCase() ?? '';
                      return name.contains(query);
                    });
                  },
                  onSelected: _selectPlantation,
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        labelText: t.tr('timeline.select_plantation'),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.arrow_drop_down),
                          onPressed: () {
                            if (!focusNode.hasFocus) {
                              focusNode.requestFocus();
                            }
                          },
                        ),
                      ),
                      onSubmitted: (_) {
                        final match = _plantations.firstWhere(
                          (plantation) =>
                              (plantation['name']?.toString().toLowerCase() ?? '') ==
                              controller.text.toLowerCase(),
                          orElse: () => {},
                        );
                        if (match.isNotEmpty) {
                          _selectPlantation(match);
                        }
                      },
                    );
                  },
                  optionsViewBuilder: (context, onSelected, options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4,
                        child: SizedBox(
                          width: width,
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: options.length,
                            shrinkWrap: true,
                            itemBuilder: (context, index) {
                              final option = options.elementAt(index);
                              return ListTile(
                                title: Text(
                                  option['name']?.toString() ??
                                      t.tr('plantations.fallback_name'),
                                ),
                                onTap: () => onSelected(option),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ] else ...[
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    setState(() {
                      _selectedPlantationId = null;
                      _selectedPlantationName = null;
                      _events = [];
                      _searchController.clear();
                      _selectedEvents.clear();
                    });
                  },
                ),
                const SizedBox(width: 8),
                Text(
                  t.tr('nav.timeline'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Spacer(),
                if (_selectedEvents.isNotEmpty)
                  FilledButton.tonalIcon(
                    onPressed: _sendSelectedTimelineEmail,
                    icon: const Icon(Icons.email),
                    label: Text(
                      t.tr(
                        'email.send_count',
                        params: {'count': _selectedEvents.length.toString()},
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: _events.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final event = _events[index];
                  final type = event['type']?.toString() ?? '';
                  final date = formatDisplayDate(event['date']?.toString() ?? '');
                  final title = _eventTitle(type);
                  final subtitle = _eventSubtitle(event);
                  final icon = _eventIcon(type);
                  final imageUrl = _eventImageUrl(event);
                  final selected = _selectedEvents.contains(_eventKey(event));
                  final isAnalysis = type == 'water_analysis' ||
                      type == 'soil_analysis' ||
                      type == 'sap_analysis';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        date,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                        child: InkWell(
                          onTap: () => _openDetailsForEvent(event),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Checkbox(
                                  value: selected,
                                  onChanged: (value) {
                                    setState(() {
                                      final key = _eventKey(event);
                                      if (value == true) {
                                        _selectedEvents.add(key);
                                      } else {
                                        _selectedEvents.remove(key);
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
                                  child: isAnalysis
                                      ? const Icon(
                                          Icons.picture_as_pdf,
                                          size: 28,
                                          color: Colors.redAccent,
                                        )
                                      : (imageUrl != null && imageUrl.isNotEmpty)
                                          ? ClipRRect(
                                              borderRadius: BorderRadius.circular(10),
                                              child: Image.network(
                                                imageUrl,
                                                width: 72,
                                                height: 72,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) => const Icon(Icons.image),
                                              ),
                                            )
                                          : Icon(icon, size: 28),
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
                                      if (subtitle.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodySmall;
    final emphasis = Theme.of(context)
        .textTheme
        .titleMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurface);
    final labelStyle = emphasize ? emphasis : base;
    final valueStyle = emphasize ? emphasis : base;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: labelStyle,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: valueStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.url,
    required this.onTap,
  });

  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: ClipRRect(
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
        ),
      ),
    );
  }
}
