import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_settings.dart';
import 'core/theme.dart';
import 'l10n/generated/app_localizations.dart';
import 'screens/splash_screen.dart';

class PaddyGuardApp extends StatelessWidget {
  const PaddyGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    final lang = settings.locale?.languageCode ??
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;

    // Each screen keeps itself clear of the Android system bars
    // (Android 15+ draws apps edge-to-edge): bottom bars use
    // BottomBarArea and bodies use SafeArea.
    return MaterialApp(
      title: 'PaddyGuard',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light, lang),
      darkTheme: buildAppTheme(Brightness.dark, lang),
      themeMode: settings.themeMode,
      // Switch instantly: the colour palette (AppColors) changes in one step.
      themeAnimationDuration: Duration.zero,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Fit any phone: honour the user's font-size setting, but only up to
      // a point, so screens never overflow on huge fonts or narrow phones.
      builder: (context, child) =>
          _ThemeSync(child: _FitToScreen(child: child!)),
      home: const SplashScreen(),
    );
  }
}

/// Limits the system text scale so layouts stay usable on every phone.
///
/// Large-font settings (Samsung "Font size" max is about 2x) are capped at
/// 1.25x. On narrow screens (< 380 dp) the cap is lowered in proportion,
/// and phones with "Display size" set to large get the same treatment
/// because they report a narrower width.
class _FitToScreen extends StatelessWidget {
  final Widget child;

  const _FitToScreen({required this.child});

  static const _referenceWidth = 380.0;
  static const _maxScale = 1.25;
  static const _minScale = 0.85;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final narrow = (mq.size.width / _referenceWidth).clamp(0.85, 1.0);
    final maxScale = (_maxScale * narrow).clamp(_minScale, _maxScale);
    return MediaQuery(
      data: mq.copyWith(
        textScaler: mq.textScaler.clamp(
          minScaleFactor: _minScale,
          maxScaleFactor: maxScale,
        ),
      ),
      child: child,
    );
  }
}

/// Keeps [AppColors] in step with the theme that is showing, and rebuilds
/// every screen when it flips between light and dark.
class _ThemeSync extends StatefulWidget {
  final Widget child;

  const _ThemeSync({required this.child});

  @override
  State<_ThemeSync> createState() => _ThemeSyncState();
}

class _ThemeSyncState extends State<_ThemeSync> {
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark != AppColors.isDark) {
      AppColors.isDark = dark;
      // Screens read AppColors directly, so ask all of them to rebuild.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rebuildAll(context as Element);
      });
    }
    return widget.child;
  }

  static void _rebuildAll(Element root) {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    root.visitChildren(visit);
  }
}
