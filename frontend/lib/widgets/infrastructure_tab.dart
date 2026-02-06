import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import '../services/api_client.dart';
import '../utils/id_utils.dart';
import 'email_prompt.dart';

class InfrastructureTab extends StatefulWidget {
  /// Infrastructure CRUD + email report (no selection required).
  const InfrastructureTab({
    super.key,
    required this.api,
    required this.plantationId,
    required this.plantationName,
  });

  final ApiClient api;
  final int plantationId;
  final String plantationName;

  @override
  State<InfrastructureTab> createState() => _InfrastructureTabState();
}

class _InfrastructureTabState extends State<InfrastructureTab> {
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

  bool get _isMobile {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Future<void> _load() async {
    _setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await widget.api.getInfrastructure(widget.plantationId);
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
    await _runAction(() => widget.api.createInfrastructure(widget.plantationId, payload));
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    Map<String, dynamic> fresh = item;
    try {
      fresh = await widget.api.getInfrastructureItem(id);
    } catch (_) {}

    final payload = await _showForm(initial: fresh);
    if (payload == null) {
      return;
    }
    await _runAction(() => widget.api.updateInfrastructureItem(id, payload));
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final id = parseId(item['id']);
    if (id == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('infrastructure.delete_title')),
        content: Text(context.tr('infrastructure.delete_body')),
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

    await _runAction(() => widget.api.deleteInfrastructureItem(id));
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

  Future<void> _sendEmail() async {
    if (_items.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('infrastructure.empty_send'))),
      );
      return;
    }

    final prompt = await showEmailPrompt(
      context,
      title: context.tr('email.send_title', params: {'title': context.tr('nav.infrastructure')}),
      helperText: context.tr('email.recipient'),
    );
    if (prompt == null) {
      return;
    }

    // Infrastructure report payload includes all current items.
    final payload = <String, dynamic>{
      'to': prompt.email,
      'plantation_id': widget.plantationId,
      'plantation_name': widget.plantationName,
      'items': _items
          .map((item) => {
                'name': item['name']?.toString() ?? '',
                'quantity': item['quantity']?.toString() ?? '',
                'image': item['image']?.toString() ?? '',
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
      await widget.api.sendInfrastructureEmail(payload);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('infrastructure.email_sent'))),
      );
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
    final nameController = TextEditingController(text: initial?['name']?.toString() ?? '');
    final quantityController =
        TextEditingController(text: initial?['quantity']?.toString() ?? '');
    String? imageUrl = initial?['image']?.toString();
    String? uploadError;
    bool uploading = false;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> pickImage({bool fromCamera = false}) async {
              // Mobile uses ImagePicker, desktop uses FilePicker.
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

            return AlertDialog(
              title: Text(
                initial == null
                    ? context.tr('infrastructure.add_title')
                    : context.tr('infrastructure.edit_title'),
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
                      controller: quantityController,
                      decoration: InputDecoration(labelText: context.tr('field.quantity')),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        context.tr('field.image'),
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
                          child: imageUrl == null || imageUrl!.isEmpty
                              ? const Icon(Icons.image, size: 28)
                              : Image.network(
                                  imageUrl!,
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
                                onPressed: uploading ? null : () => pickImage(),
                                icon: uploading
                                    ? const SizedBox(
                                        height: 16,
                                        width: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.photo_library),
                                label: Text(context.tr('action.upload')),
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
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.tr('action.cancel')),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop({
                      'name': nameController.text.trim(),
                      'quantity': double.tryParse(quantityController.text.trim()) ?? 0,
                      'image': imageUrl,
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
      quantityController.dispose();
    });

    return result;
  }

  // ID parsing helpers are centralized in utils/id_utils.dart.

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
      FilledButton.tonalIcon(
        key: const ValueKey('infrastructure-send-email'),
        onPressed: _items.isEmpty ? null : _sendEmail,
        icon: const Icon(Icons.email),
        label: Text(t.tr('email.send')),
      ),
      FilledButton.icon(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: Text(t.tr('infrastructure.add_button')),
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
                    t.tr('nav.infrastructure'),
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
                    t.tr('nav.infrastructure'),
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
              final name = item['name']?.toString() ?? t.tr('infrastructure.fallback_name');
              final quantity = item['quantity']?.toString() ?? '';
              final imageUrl = item['image']?.toString();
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
                              name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t.tr('field.quantity_value', params: {'value': quantity}),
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
              );
            },
          ),
        ),
      ],
    );
  }
}
