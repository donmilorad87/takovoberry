import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

class EmailPromptResult {
  const EmailPromptResult({
    required this.email,
    this.name,
    this.subject,
    this.body,
  });

  final String email;
  final String? name;
  final String? subject;
  final String? body;
}

/// Modal prompt for collecting email details (email required; name/subject/body optional).
Future<EmailPromptResult?> showEmailPrompt(
  BuildContext context, {
  String? title,
  String? helperText,
}) async {
  final t = context.l10n;
  return showDialog<EmailPromptResult>(
    context: context,
    builder: (context) => _EmailPromptDialog(
      title: title ?? t.tr('email.title'),
      helperText: helperText ?? t.tr('email.recipient'),
    ),
  );
}

class _EmailPromptDialog extends StatefulWidget {
  const _EmailPromptDialog({
    required this.title,
    required this.helperText,
  });

  final String title;
  final String helperText;

  @override
  State<_EmailPromptDialog> createState() => _EmailPromptDialogState();
}

class _EmailPromptDialogState extends State<_EmailPromptDialog> {
  late final TextEditingController _emailController;
  late final TextEditingController _nameController;
  late final TextEditingController _subjectController;
  late final TextEditingController _bodyController;

  String? _error;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _nameController = TextEditingController();
    _subjectController = TextEditingController();
    _bodyController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _submit() {
    final t = context.l10n;
    final value = _emailController.text.trim();
    final isValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
    if (!isValid) {
      setState(() {
        _error = t.tr('email.invalid');
      });
      return;
    }
    Navigator.of(context).pop(
      EmailPromptResult(
        email: value,
        name: _nameController.text.trim().isEmpty ? null : _nameController.text.trim(),
        subject: _subjectController.text.trim().isEmpty ? null : _subjectController.text.trim(),
        body: _bodyController.text.trim().isEmpty ? null : _bodyController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: widget.helperText,
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: t.tr('email.recipient_name_optional'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _subjectController,
              decoration: InputDecoration(
                labelText: t.tr('email.subject_optional'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bodyController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: t.tr('email.body_optional'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.tr('action.cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(t.tr('action.send')),
        ),
      ],
    );
  }
}
