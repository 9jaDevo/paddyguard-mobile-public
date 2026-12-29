import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_settings.dart';
import '../core/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/ui.dart';
import 'onboarding_screen.dart';
import 'splash_screen.dart';

/// First-launch language picker. Choosing a language changes the app
/// straight away, so the farmer sees the button in their own language.
class LanguageScreen extends StatelessWidget {
  final bool firstRun;

  const LanguageScreen({super.key, this.firstRun = true});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final settings = context.watch<AppSettings>();
    final current =
        settings.locale?.languageCode ?? Localizations.localeOf(context).languageCode;

    return StatusBarStyle(
      dark: false,
      child: Scaffold(
        body: SafeArea(
          // Scrolls on small phones; fills the screen on normal ones.
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: LogoMark(
                      size: 70,
                      shield: Colors.white,
                      stalk: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Center(child: Wordmark(size: 30)),
                const SizedBox(height: 24),
                const Text('භාෂාව තෝරන්න',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                Text('மொழியைத் தேர்ந்தெடுக்கவும்',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted)),
                Text('Choose your language',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: AppColors.muted)),
                const SizedBox(height: 24),
                for (final code in kLanguageNames.keys) ...[
                  _LanguageOption(
                    code: code,
                    selected: code == current,
                    onTap: () => settings.setLanguage(code),
                  ),
                  const SizedBox(height: 12),
                ],
                const Spacer(),
                PgButton(
                  t.continueLabel,
                  height: 56,
                  onPressed: () async {
                    // Make sure a choice is saved even if the farmer
                    // accepted the pre-selected language.
                    await settings.setLanguage(current);
                    if (!context.mounted) return;
                    if (firstRun) {
                      // Next: the feature guide, in the language just chosen.
                      Navigator.of(context).pushReplacement(
                          fadeRoute(const FeatureGuideScreen()));
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  t.changeLaterHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  final String code;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageOption({
    required this.code,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? AppColors.primarySoft : AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.line,
            width: 2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kLanguageNames[code]!,
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w700)),
                      Text(kLanguageEnglishNames[code]!,
                          style: TextStyle(
                              fontSize: 14, color: AppColors.muted)),
                    ],
                  ),
                ),
                _RadioDot(selected: selected),
              ],
            ),
          ),
        ),
      );
}

class _RadioDot extends StatelessWidget {
  final bool selected;

  const _RadioDot({required this.selected});

  @override
  Widget build(BuildContext context) => selected
      ? Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
              color: AppColors.primary, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, size: 18, color: Colors.white),
        )
      : Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line, width: 2),
          ),
        );
}

/// Reused by the Settings screen.
class LanguageChoiceList extends StatelessWidget {
  const LanguageChoiceList({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final current = Localizations.localeOf(context).languageCode;
    final codes = kLanguageNames.keys.toList();

    return PgCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < codes.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.line),
            Material(
              color: codes[i] == current ? AppColors.primarySoft : AppColors.card,
              child: InkWell(
                onTap: () => settings.setLanguage(codes[i]),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(kLanguageNames[codes[i]]!,
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w700)),
                            Text(kLanguageEnglishNames[codes[i]]!,
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                          ],
                        ),
                      ),
                      _RadioDot(selected: codes[i] == current),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
