import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'config/app_config.dart';
import 'l10n/app_localizations.dart';
import 'l10n/language_controller.dart';
import 'models/user_session.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'screens/server_screen.dart';
import 'screens/splash_screen.dart';
import 'services/session_store.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

class TakovoBerryApp extends StatelessWidget {
  const TakovoBerryApp({
    super.key,
    required this.themeController,
    required this.languageController,
  });

  final ThemeController themeController;
  final LanguageController languageController;

  @override
  Widget build(BuildContext context) {
    // App root; theme and initial bootstrap screen are defined here.
    return AnimatedBuilder(
      animation: Listenable.merge([themeController, languageController]),
      builder: (context, _) {
        return MaterialApp(
          title: 'TakovoBerry',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeController.mode,
          locale: languageController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AppBootstrap(
            themeController: themeController,
            languageController: languageController,
          ),
        );
      },
    );
  }
}

class AppBootstrap extends StatefulWidget {
  const AppBootstrap({
    super.key,
    required this.themeController,
    required this.languageController,
  });

  final ThemeController themeController;
  final LanguageController languageController;

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  final SessionStore _store = SessionStore();
  final ValueNotifier<UserSession?> _session = ValueNotifier<UserSession?>(null);
  bool _loading = true;
  bool _editingServer = false;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    // Load stored server and session, and align the session with the current base URL.
    await AppConfig.loadServerUrl();
    var session = await _store.load();
    final baseUrl = AppConfig.baseUrl;
    if (session != null && baseUrl.isNotEmpty && session.baseUrl != baseUrl) {
      session = UserSession(
        token: session.token,
        userId: session.userId,
        username: session.username,
        displayName: session.displayName,
        baseUrl: baseUrl,
        expiresIn: session.expiresIn,
        createdAt: session.createdAt,
      );
      await _store.save(session);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _session.value = session;
      _loading = false;
    });
  }

  Future<void> _handleSignedIn(UserSession session) async {
    // Persist new session and refresh the shell.
    await _store.save(session);
    _session.value = session;
  }

  Future<void> _handleSignedOut() async {
    // Clear session and return to login.
    await _store.clear();
    _session.value = null;
  }

  Future<void> _handleServerSaved(String url) async {
    await AppConfig.saveServerUrl(url);
    if (!mounted) {
      return;
    }
    setState(() => _editingServer = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SplashScreen();
    }

    return ValueListenableBuilder<UserSession?>(
      valueListenable: _session,
      builder: (context, session, _) {
        final storedServer = AppConfig.serverUrl;
        if (session == null && (storedServer == null || _editingServer)) {
          return ServerScreen(
            initialUrl: storedServer ?? AppConfig.rawBaseUrl,
            storedUrl: storedServer,
            onSaved: _handleServerSaved,
            onCancel: storedServer == null ? null : () => setState(() => _editingServer = false),
          );
        }

        if (session == null) {
          return LoginScreen(
            onEditServer: () => setState(() => _editingServer = true),
            onSignedIn: _handleSignedIn,
            languageController: widget.languageController,
            themeController: widget.themeController,
          );
        }

        return HomeShell(
          session: session,
          onLogout: _handleSignedOut,
          themeController: widget.themeController,
          languageController: widget.languageController,
        );
      },
    );
  }
}
