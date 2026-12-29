import 'package:flutter/material.dart';

/// One colour set for a theme (light or dark).
class _Palette {
  final Color primary, primaryDark, primarySoft, gold, goldSoft, amberSoft,
      amberText, red, redSoft, blue, blueSoft, ink, muted, line, bg, track,
      card;

  const _Palette({
    required this.primary,
    required this.primaryDark,
    required this.primarySoft,
    required this.gold,
    required this.goldSoft,
    required this.amberSoft,
    required this.amberText,
    required this.red,
    required this.redSoft,
    required this.blue,
    required this.blueSoft,
    required this.ink,
    required this.muted,
    required this.line,
    required this.bg,
    required this.track,
    required this.card,
  });
}

/// Light theme: made for reading outdoors in strong sun. Plain white
/// surfaces, near-black ink, one paddy green that does the work, and
/// harvest gold only for warnings.
const _light = _Palette(
  primary: Color(0xFF1B6537), // Paddy green
  primaryDark: Color(0xFF0F4224), // Deep paddy
  primarySoft: Color(0xFFE6F0E8), // Young shoot
  gold: Color(0xFFE2A11B), // Harvest gold
  goldSoft: Color(0xFFFBF0D6),
  amberSoft: Color(0xFFFFF0C7), // Caution soft
  amberText: Color(0xFF6E4200), // Caution text
  red: Color(0xFFAE2219), // Alert red
  redSoft: Color(0xFFFBE3E0),
  blue: Color(0xFF1F5AA6),
  blueSoft: Color(0xFFE2ECF8),
  ink: Color(0xFF111A14), // Soil ink
  muted: Color(0xFF47534B),
  line: Color(0xFFD5DCD3),
  bg: Color(0xFFF3F5F1), // Field mist
  track: Color(0xFFE6EAE3),
  card: Color(0xFFFFFFFF),
);

/// Dark theme: same paddy colours, lifted so text stays readable on a
/// dark background (WCAG AA for body text).
const _dark = _Palette(
  primary: Color(0xFF3D9A5E),
  primaryDark: Color(0xFF0F3A21),
  primarySoft: Color(0xFF1E3527),
  gold: Color(0xFFE9A825),
  goldSoft: Color(0xFF3A2F14),
  amberSoft: Color(0xFF3A3014),
  amberText: Color(0xFFF2C46B),
  red: Color(0xFFE5534B),
  redSoft: Color(0xFF3D1F1D),
  blue: Color(0xFF7DB0F0),
  blueSoft: Color(0xFF1B2A3D),
  ink: Color(0xFFE6EDE7),
  muted: Color(0xFFA3B1A7),
  line: Color(0xFF2F3B33),
  bg: Color(0xFF0F1612),
  track: Color(0xFF26312A),
  card: Color(0xFF18221C),
);

/// PaddyGuard colours. They follow the current theme: [isDark] is set by
/// the app (see app.dart) before each frame is built.
class AppColors {
  AppColors._();

  static bool isDark = false;
  static _Palette get _p => isDark ? _dark : _light;

  static Color get primary => _p.primary;
  static Color get primaryDark => _p.primaryDark;
  static Color get primarySoft => _p.primarySoft;
  static Color get gold => _p.gold;
  static Color get goldSoft => _p.goldSoft;
  static Color get amberSoft => _p.amberSoft;
  static Color get amberText => _p.amberText;
  static Color get red => _p.red;
  static Color get redSoft => _p.redSoft;
  static Color get blue => _p.blue;
  static Color get blueSoft => _p.blueSoft;
  static Color get ink => _p.ink;
  static Color get muted => _p.muted;
  static Color get line => _p.line;
  static Color get bg => _p.bg;
  static Color get track => _p.track;

  /// Card, sheet and dialog background (white in the light theme).
  static Color get card => _p.card;

  /// Camera screen background (always dark).
  static const camera = Color(0xFF0E1611);

  /// Brand colours that never change with the theme (logo, splash).
  static const brandGreen = Color(0xFF1D6B3C);
  static const brandGold = Color(0xFFE9A825);
  static const brandMist = Color(0xFFE3F0E6);
}

/// Font for each app language. Both are bundled (SIL Open Font License),
/// so they work offline and look the same on every phone:
/// Yaldevi covers Sinhala and English, Catamaran covers Tamil and English.
String fontFor(String languageCode) =>
    languageCode == 'ta' ? 'Catamaran' : 'Yaldevi';

/// Large touch targets and text sizes: many users are outdoors, in
/// sunlight, with older phones.
ThemeData buildAppTheme(Brightness brightness, String languageCode) {
  final p = brightness == Brightness.dark ? _dark : _light;
  final font = fontFor(languageCode);
  // The other script's font is the fallback, so a Tamil name inside
  // Sinhala text (or the language list) still shows correctly.
  final fallback = [font == 'Yaldevi' ? 'Catamaran' : 'Yaldevi'];
  final scheme = ColorScheme.fromSeed(
    seedColor: p.primary,
    brightness: brightness,
    primary: p.primary,
    surface: p.bg,
    onSurface: p.ink,
  );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: font,
    fontFamilyFallback: fallback,
  );
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    textTheme: base.textTheme.apply(
      bodyColor: p.ink,
      displayColor: p.ink,
      fontFamily: font,
      fontFamilyFallback: fallback,
    ),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    // Screens slide in from the right, like the prototype.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SlidePageTransitionsBuilder(),
        TargetPlatform.iOS: SlidePageTransitionsBuilder(),
      },
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
  );
}

/// Corner radius used across the app: cards and buttons share one
/// value so every screen reads as one system.
class AppRadius {
  AppRadius._();
  static const double card = 12;
  static const double button = 12;
  static const double chip = 6;
  static const double sheet = 20;
}

/// New screens slide in from the right; the screen underneath moves a
/// little to the left (same feel as the prototype).
class SlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const SlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final inCurve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final outCurve =
        CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic);
    return SlideTransition(
      position: Tween(begin: Offset.zero, end: const Offset(-0.25, 0))
          .animate(outCurve),
      child: SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero)
            .animate(inCurve),
        child: child,
      ),
    );
  }
}
