import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../config/app_config.dart';
import '../l10n/app_localizations.dart';
import '../l10n/language_controller.dart';
import '../models/user_session.dart';
import '../services/api_client.dart';
import '../theme/theme_controller.dart';
import '../widgets/language_picker.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onSignedIn,
    required this.languageController,
    required this.themeController,
    this.apiOverride,
    this.onEditServer,
  });

  final Future<void> Function(UserSession session) onSignedIn;
  final VoidCallback? onEditServer;
  final LanguageController languageController;
  final ThemeController themeController;
  final ApiClient? apiOverride;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _loading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final api = widget.apiOverride ??
        ApiClient(
          baseUrl: AppConfig.baseUrl,
          allowInsecureCerts: AppConfig.allowInsecureCerts,
          languageCodeProvider: () => widget.languageController.code,
        );

    try {
      final session = await api.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text,
      );
      await widget.onSignedIn(session);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = error.toString();
      });
    } finally {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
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
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _LoginThemeToggle(
                          onToggle: () => widget.themeController.toggle(
                            Theme.of(context).brightness,
                          ),
                        ),
                        LanguagePicker(
                          languageCode: widget.languageController.code,
                          onLanguageChanged: (locale) => widget.languageController.setLocale(locale),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SvgPicture.asset(
                    'assets/takovoberry_logo.svg',
                    height: 96,
                  ),
                  const SizedBox(height: 24),
                  if (widget.onEditServer != null) ...[
                    Row(
                      children: [
                        const Icon(Icons.dns_outlined, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            t.tr('server.current', params: {'url': AppConfig.rawBaseUrl}),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          key: const Key('login-edit-server'),
                          onPressed: _loading ? null : widget.onEditServer,
                          child: Text(t.tr('action.edit')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Semantics(
                    label: 'login-username',
                    textField: true,
                    child: TextFormField(
                      controller: _usernameController,
                      decoration: InputDecoration(labelText: t.tr('login.username')),
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return t.tr('login.username_required');
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    label: 'login-password',
                    textField: true,
                    child: TextFormField(
                      controller: _passwordController,
                      decoration: InputDecoration(
                        labelText: t.tr('login.password'),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return t.tr('login.password_required');
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  if (_errorMessage != null) const SizedBox(height: 16),
                  SizedBox(
                    height: 48,
                    child: Semantics(
                      label: 'login-submit',
                      button: true,
                      child: FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(t.tr('login.sign_in')),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginThemeToggle extends StatelessWidget {
  const _LoginThemeToggle({
    required this.onToggle,
  });

  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = context.l10n;
    final tooltip = isDark ? t.tr('theme.switch_to_light') : t.tr('theme.switch_to_dark');
    final thumbIcon = MaterialStateProperty.resolveWith<Icon?>(
      (states) {
        final selected = states.contains(MaterialState.selected);
        final iconColor = selected ? theme.colorScheme.onPrimary : const Color(0xFFF5C542);
        return Icon(
          selected ? Icons.dark_mode : Icons.light_mode,
          size: 14,
          color: iconColor,
        );
      },
    );

    return Semantics(
      label: 'login-theme-toggle',
      toggled: isDark,
      child: Tooltip(
        message: tooltip,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Switch(
            value: isDark,
            onChanged: (_) => onToggle(),
            thumbIcon: thumbIcon,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ),
    );
  }
}
