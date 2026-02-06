import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../config/app_config.dart';
import '../l10n/app_localizations.dart';
import '../l10n/language_controller.dart';
import '../models/user_session.dart';
import '../services/api_client.dart';
import '../theme/theme_controller.dart';
import '../widgets/app_navigation_shell.dart';
import 'plantations_screen.dart';
import 'timeline_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.session,
    required this.onLogout,
    required this.themeController,
    required this.languageController,
    this.apiOverride,
  });

  final UserSession session;
  final Future<void> Function() onLogout;
  final ThemeController themeController;
  final LanguageController languageController;
  final ApiClient? apiOverride;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final ApiClient _api;
  late final List<Widget> _screens;
  final GlobalKey _plantationsKey = GlobalKey();
  final GlobalKey _timelineKey = GlobalKey();

  Widget _plantationIcon(Color color) {
    return SvgPicture.asset(
      'assets/blueberry_icon.svg',
      width: 22,
      height: 22,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }

  @override
  void initState() {
    super.initState();
    _api = widget.apiOverride ??
        ApiClient(
          baseUrl: widget.session.baseUrl,
          token: widget.session.token,
          allowInsecureCerts: AppConfig.allowInsecureCerts,
          languageCodeProvider: () => widget.languageController.code,
        );
    _screens = [
      PlantationsScreen(
        key: _plantationsKey,
        api: _api,
        onLogout: widget.onLogout,
        themeController: widget.themeController,
        languageController: widget.languageController,
      ),
      TimelineScreen(key: _timelineKey, api: _api),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.l10n;

    final destinations = [
      AppDestination(
        t.tr('nav.plantations'),
        Icons.forest,
        iconBuilder: (selected) => _plantationIcon(
          selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
        ),
      ),
      AppDestination(t.tr('nav.timeline'), Icons.timeline),
    ];

    return AppNavigationShell(
      destinations: destinations,
      selectedIndex: _index,
      onSelect: (value) => setState(() => _index = value),
      onLogout: widget.onLogout,
      themeMode: widget.themeController.mode,
      onThemeModeChanged: (mode) => widget.themeController.setMode(mode),
      onToggleTheme: () => widget.themeController.toggle(Theme.of(context).brightness),
      languageCode: widget.languageController.code,
      onLanguageChanged: (locale) => widget.languageController.setLocale(locale),
      child: _screens[_index],
    );
  }
}
