import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../config/app_config.dart';
import '../l10n/app_localizations.dart';

/// Lets the user choose which TakovoBerry server the app talks to.
class ServerScreen extends StatefulWidget {
  const ServerScreen({
    super.key,
    required this.initialUrl,
    required this.onSaved,
    this.storedUrl,
    this.onCancel,
  });

  final String initialUrl;

  /// The currently stored server, or null on first run.
  final String? storedUrl;
  final Future<void> Function(String url) onSaved;

  /// Null on first run, when there is nothing to go back to.
  final VoidCallback? onCancel;

  @override
  State<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends State<ServerScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _urlController =
      TextEditingController(text: widget.initialUrl);
  bool _saving = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSaved(AppConfig.normalizeServerUrl(_urlController.text)!);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final theme = Theme.of(context);
    final storedUrl = widget.storedUrl;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SvgPicture.asset('assets/takovoberry_logo.svg', height: 96),
                  const SizedBox(height: 24),
                  Text(t.tr('server.title'), style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  if (storedUrl != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: theme.colorScheme.onSecondaryContainer),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t.tr('server.stored', params: {'url': storedUrl}),
                              style: TextStyle(color: theme.colorScheme.onSecondaryContainer),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _urlController,
                    decoration: InputDecoration(
                      labelText: t.tr('server.url'),
                      hintText: 'https://takovoberry.blazingsun.space',
                    ),
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (value) => AppConfig.normalizeServerUrl(value ?? '') == null
                        ? t.tr('server.url_invalid')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(t.tr('action.save')),
                    ),
                  ),
                  if (widget.onCancel != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _saving ? null : widget.onCancel,
                      child: Text(t.tr('action.cancel')),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
