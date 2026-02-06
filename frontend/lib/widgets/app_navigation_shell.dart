import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/app_localizations.dart';
import 'language_picker.dart';

class AppDestination {
  const AppDestination(
    this.label,
    this.icon, {
    this.iconBuilder,
  });

  final String label;
  final IconData icon;
  final Widget? Function(bool selected)? iconBuilder;
}

class AppNavigationShell extends StatelessWidget {
  const AppNavigationShell({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.onLogout,
    required this.child,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onToggleTheme,
    required this.languageCode,
    required this.onLanguageChanged,
    this.showMobileLogo = true,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final Future<void> Function() onLogout;
  final Widget child;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onToggleTheme;
  final String languageCode;
  final ValueChanged<Locale> onLanguageChanged;
  final bool showMobileLogo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool wide = constraints.maxWidth >= 900;
        return Scaffold(
          backgroundColor: theme.colorScheme.background,
          body: wide
              ? Row(
                  children: [
                    _Sidebar(
                      destinations: destinations,
                      selectedIndex: selectedIndex,
                      onSelect: onSelect,
                      onLogout: onLogout,
                      themeMode: themeMode,
                      onThemeModeChanged: onThemeModeChanged,
                      onToggleTheme: onToggleTheme,
                      languageCode: languageCode,
                      onLanguageChanged: onLanguageChanged,
                    ),
                    Expanded(
                      child: Container(
                        color: theme.colorScheme.background,
                        child: KeyedSubtree(
                          key: ValueKey('nav-child-$selectedIndex'),
                          child: child,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    if (showMobileLogo)
                      Container(
                        width: double.infinity,
                        color: theme.colorScheme.surface,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              'assets/takovoberry_logo.svg',
                              height: 28,
                            ),
                            const Spacer(),
                            LanguagePicker(
                              languageCode: languageCode,
                              onLanguageChanged: onLanguageChanged,
                              compact: true,
                            ),
                            const SizedBox(width: 8),
                            _ThemeToggle(
                              mode: themeMode,
                              onModeChanged: onThemeModeChanged,
                              onToggle: onToggleTheme,
                              compact: true,
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: Container(
                        color: theme.colorScheme.background,
                        child: KeyedSubtree(
                          key: ValueKey('nav-child-$selectedIndex'),
                          child: child,
                        ),
                      ),
                    ),
                  ],
                ),
          bottomNavigationBar: wide
              ? null
              : SafeArea(
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border(
                        top: BorderSide(color: theme.dividerColor),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadowColor.withOpacity(0.2),
                          blurRadius: 12,
                          offset: const Offset(0, -3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(destinations.length, (index) {
                              return _NavItem(
                                destination: destinations[index],
                                selected: index == selectedIndex,
                                onTap: () => onSelect(index),
                              );
                            }),
                          ),
                        ),
                        Divider(height: 1, color: theme.dividerColor),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: TextButton.icon(
                            onPressed: () async {
                              await onLogout();
                            },
                            icon: const Icon(Icons.logout),
                            label: Text(context.tr('action.sign_out')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final AppDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? theme.colorScheme.primary.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              destination.iconBuilder?.call(selected) ??
                  Icon(destination.icon, color: color, size: 20),
              const SizedBox(width: 6),
              Text(
                destination.label,
                style: theme.textTheme.labelMedium?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.onLogout,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onToggleTheme,
    required this.languageCode,
    required this.onLanguageChanged,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final Future<void> Function() onLogout;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onToggleTheme;
  final String languageCode;
  final ValueChanged<Locale> onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 112,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(color: theme.dividerColor),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(3, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            color: theme.colorScheme.surface,
            padding: const EdgeInsets.only(bottom: 24),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              'assets/takovoberry_logo.svg',
              height: 32,
            ),
          ),
          Container(
            width: double.infinity,
            height: 1,
            color: theme.dividerColor,
          ),
          const SizedBox(height: 24),
          Expanded(
            child: NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: onSelect,
              backgroundColor: theme.colorScheme.surface,
              minWidth: 112,
              labelType: NavigationRailLabelType.all,
              destinations: destinations
                  .map(
                    (destination) => NavigationRailDestination(
                      icon: destination.iconBuilder?.call(false) ?? Icon(destination.icon),
                      selectedIcon: destination.iconBuilder?.call(true),
                      label: Text(destination.label),
                    ),
                  )
                  .toList(),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(color: theme.dividerColor),
              ),
            ),
            padding: const EdgeInsets.only(bottom: 12, top: 8),
            child: Column(
              children: [
                LanguagePicker(
                  languageCode: languageCode,
                  onLanguageChanged: onLanguageChanged,
                ),
                const SizedBox(height: 8),
                _ThemeToggle(
                  mode: themeMode,
                  onModeChanged: onThemeModeChanged,
                  onToggle: onToggleTheme,
                ),
                const SizedBox(height: 8),
                IconButton(
                  tooltip: context.tr('action.sign_out'),
                  icon: const Icon(Icons.logout),
                  onPressed: () async {
                    await onLogout();
                  },
                ),
                Text(
                  context.tr('action.sign_out'),
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle({
    required this.mode,
    required this.onModeChanged,
    required this.onToggle,
    this.compact = false,
  });

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onModeChanged;
  final VoidCallback onToggle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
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
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(
            value: isDark,
            onChanged: (_) => onToggle(),
            thumbIcon: thumbIcon,
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(
          value: isDark,
          onChanged: (_) => onToggle(),
          thumbIcon: thumbIcon,
        ),
      ],
    );
  }
}
