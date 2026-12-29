import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_settings.dart';
import '../core/theme.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/ui.dart';
import 'language_screen.dart';
import 'main_shell.dart';
import 'splash_screen.dart';

/// First launch, step 1: a welcome in all three languages, because the
/// farmer has not chosen a language yet.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StatusBarStyle(
      dark: true,
      child: Scaffold(
        backgroundColor: AppColors.brandGreen,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    minHeight: box.maxHeight, minWidth: box.maxWidth),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 48, 28, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: LogoMark(
                            size: 96,
                            shield: Colors.white,
                            stalk: AppColors.brandGreen,
                            grain: AppColors.brandGold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Center(child: Wordmark(size: 30, onDark: true)),
                        const SizedBox(height: 40),
                        const _Greeting(
                          'ආයුබෝවන්',
                          'PaddyGuard ඔබේ කුඹුරේ බෝග රෝග හඳුනාගෙන, කළ යුතු දේ කියා දෙයි.',
                          big: true,
                        ),
                        const SizedBox(height: 22),
                        const _Greeting(
                          'வணக்கம்',
                          'PaddyGuard உங்கள் வயலில் பயிர் நோய்களைக் கண்டறிந்து, என்ன செய்ய வேண்டும் என்று சொல்லும்.',
                        ),
                        const SizedBox(height: 22),
                        const _Greeting(
                          'Welcome',
                          'PaddyGuard finds crop diseases in your field and tells you what to do.',
                        ),
                        const Spacer(),
                        const SizedBox(height: 32),
                        PgButton(
                          'ආරම්භ කරන්න  ·  தொடங்கு  ·  Start',
                          kind: BtnKind.onGreen,
                          height: 58,
                          icon: Icons.arrow_forward_rounded,
                          onPressed: () => Navigator.of(context).pushReplacement(
                            fadeRoute(const LanguageScreen(firstRun: true)),
                          ),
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

class _Greeting extends StatelessWidget {
  final String title;
  final String body;
  final bool big;

  const _Greeting(this.title, this.body, {this.big = false});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: big ? 30 : 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.2)),
          const SizedBox(height: 4),
          Text(body,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: Colors.white.withValues(alpha: 0.88))),
        ],
      );
}

/// One page of the feature guide.
class _GuidePage {
  final IconData icon;
  final String title;
  final String body;

  const _GuidePage(this.icon, this.title, this.body);
}

/// First launch, step 3 (also opened from Settings): what the app can do,
/// in the language the farmer chose. Swipe or tap Next; Skip at any time.
class FeatureGuideScreen extends StatefulWidget {
  /// Opened again from Settings: finishing just closes the guide.
  final bool fromSettings;

  const FeatureGuideScreen({super.key, this.fromSettings = false});

  @override
  State<FeatureGuideScreen> createState() => _FeatureGuideScreenState();
}

class _FeatureGuideScreenState extends State<FeatureGuideScreen> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await context.read<AppSettings>().setGuideSeen();
    if (!mounted) return;
    if (widget.fromSettings) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(fadeRoute(const MainShell()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final pages = [
      _GuidePage(Icons.photo_camera_outlined, t.guideScanTitle, t.guideScanBody),
      _GuidePage(Icons.checklist_rounded, t.guideTreatTitle, t.guideTreatBody),
      _GuidePage(Icons.water_drop_outlined, t.guideWeatherTitle,
          t.guideWeatherBody),
      _GuidePage(Icons.calendar_month_outlined, t.guideSeasonTitle,
          t.guideSeasonBody),
      _GuidePage(Icons.sensors, t.guideSoilTitle, t.guideSoilBody),
      _GuidePage(Icons.location_on_outlined, t.guideHelpTitle, t.guideHelpBody),
    ];
    final last = _index == pages.length - 1;

    return StatusBarStyle(
      dark: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step counter and Skip.
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.guideStep(_index + 1, pages.length),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted),
                      ),
                    ),
                    if (!last)
                      TextButton(
                        onPressed: _finish,
                        child: Text(t.guideSkip,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) => _PageBody(page: pages[i]),
                ),
              ),
              // Progress: one segment per page.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 4,
                          margin: EdgeInsets.only(
                              right: i == pages.length - 1 ? 0 : 6),
                          decoration: BoxDecoration(
                            color: i <= _index
                                ? AppColors.primary
                                : AppColors.track,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
                child: Row(
                  children: [
                    if (_index > 0) ...[
                      Expanded(
                        child: PgButton(
                          t.guideBack,
                          kind: BtnKind.light,
                          height: 56,
                          onPressed: () => _pages.previousPage(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOutCubic),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
                      child: PgButton(
                        last ? t.guideStart : t.guideNext,
                        height: 56,
                        icon: last ? Icons.check_rounded : null,
                        onPressed: last
                            ? _finish
                            : () => _pages.nextPage(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOutCubic),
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

class _PageBody extends StatelessWidget {
  final _GuidePage page;

  const _PageBody({required this.page});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
                minHeight: (box.maxHeight - 28).clamp(0.0, double.infinity)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A large green field with the feature's icon.
                Container(
                  height: 180,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Icon(page.icon, size: 88, color: Colors.white),
                ),
                const SizedBox(height: 28),
                Text(page.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w700, height: 1.25)),
                const SizedBox(height: 10),
                Text(page.body,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16, height: 1.5, color: AppColors.muted)),
              ],
            ),
          ),
        ),
      );
}
