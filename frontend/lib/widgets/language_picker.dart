import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/app_localizations.dart';

class LanguageOption {
  const LanguageOption({
    required this.code,
    required this.labelKey,
    required this.flagAsset,
    required this.aspectRatio,
  });

  final String code;
  final String labelKey;
  final String flagAsset;
  final double aspectRatio;
}

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({
    super.key,
    required this.languageCode,
    required this.onLanguageChanged,
    this.compact = false,
  });

  final String languageCode;
  final ValueChanged<Locale> onLanguageChanged;
  final bool compact;

  static const languages = [
    LanguageOption(
      code: 'en',
      labelKey: 'language.en',
      flagAsset: 'assets/flags/flag_us.svg',
      aspectRatio: 1.9,
    ),
    LanguageOption(
      code: 'sr',
      labelKey: 'language.sr',
      flagAsset: 'assets/flags/flag_rs.svg',
      aspectRatio: 1.5,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active =
        languages.firstWhere((lang) => lang.code == languageCode, orElse: () => languages.first);

    return InkWell(
      onTap: () => _showLanguageDialog(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 6, vertical: 4)
            : const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FlagIcon(
              asset: active.flagAsset,
              aspectRatio: active.aspectRatio,
              height: compact ? 16 : 18,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLanguageDialog(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.tr('language.title')),
        children: languages
            .map(
              (lang) => SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(lang.code),
                child: Row(
                  children: [
                    _FlagIcon(
                      asset: lang.flagAsset,
                      aspectRatio: lang.aspectRatio,
                      height: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(context.tr(lang.labelKey)),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );

    if (selected != null && selected != languageCode) {
      onLanguageChanged(Locale(selected));
    }
  }
}

class _FlagIcon extends StatelessWidget {
  const _FlagIcon({
    required this.asset,
    required this.aspectRatio,
    required this.height,
  });

  final String asset;
  final double aspectRatio;
  final double height;

  @override
  Widget build(BuildContext context) {
    final width = height * aspectRatio;
    return SizedBox(
      width: width,
      height: height,
      child: SvgPicture.asset(
        asset,
        width: width,
        height: height,
        fit: BoxFit.contain,
      ),
    );
  }
}
