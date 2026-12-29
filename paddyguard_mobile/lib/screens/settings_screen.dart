import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../core/app_settings.dart';
import '../core/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/ui.dart';
import 'crops_screen.dart';
import 'language_screen.dart';
import 'onboarding_screen.dart';
import 'privacy_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return StatusBarStyle(
      dark: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              TopBar(
                title: t.settingsTitle,
                onBack: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    Row(
                      children: [
                        Icon(Icons.language_rounded,
                            color: AppColors.primary),
                        const SizedBox(width: 10),
                        Text(t.language,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const LanguageChoiceList(),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Icon(Icons.dark_mode_outlined,
                            color: AppColors.primary),
                        const SizedBox(width: 10),
                        Text(t.appearance,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const _ThemeChoice(),
                    const SizedBox(height: 20),
                    PgCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CropsScreen()),
                      ),
                      child: Row(
                        children: [
                          IconBox.tone(Icons.grass_rounded, Tone.green,
                              size: 40, iconSize: 22, radius: 12),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(t.cropsAndDiseases,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: AppColors.muted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    PgCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) =>
                                const FeatureGuideScreen(fromSettings: true)),
                      ),
                      child: Row(
                        children: [
                          IconBox.tone(Icons.menu_book_outlined, Tone.green,
                              size: 40, iconSize: 22, radius: 12),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(t.showGuide,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: AppColors.muted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    PgCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                      ),
                      child: Row(
                        children: [
                          IconBox.tone(Icons.privacy_tip_outlined, Tone.green,
                              size: 40, iconSize: 22, radius: 12),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(t.privacyTitle,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: AppColors.muted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    PgCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const LogoMark(size: 28),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(t.aboutTitle,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(t.aboutText,
                              style: TextStyle(
                                  fontSize: 14,
                                  height: 1.45,
                                  color: AppColors.muted)),
                          const SizedBox(height: 6),
                          Text(t.appVersion,
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.muted)),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero),
                              onPressed: () => showLicensePage(
                                context: context,
                                applicationName: 'PaddyGuard',
                              ),
                              child: Text(t.licences,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Phone / Light / Dark, as three large buttons in one row.
class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final settings = context.watch<AppSettings>();
    final options = [
      (ThemeMode.system, Icons.smartphone_rounded, t.themePhone),
      (ThemeMode.light, Icons.light_mode_outlined, t.themeLight),
      (ThemeMode.dark, Icons.dark_mode_outlined, t.themeDark),
    ];

    return Row(
      children: [
        for (final (i, (mode, icon, label)) in options.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _ThemeButton(
              icon: icon,
              label: label,
              selected: settings.themeMode == mode,
              onTap: () => settings.setThemeMode(mode),
            ),
          ),
        ],
      ],
    );
  }
}

class _ThemeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? AppColors.primarySoft : AppColors.card,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
              child: Column(
                children: [
                  Icon(icon,
                      color: selected ? AppColors.primary : AppColors.muted),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: selected ? AppColors.primary : AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
