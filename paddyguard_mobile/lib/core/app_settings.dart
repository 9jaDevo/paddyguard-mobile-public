import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide settings that persist between launches.
/// The chosen language (en / si / ta) and theme (phone / light / dark).
class AppSettings extends ChangeNotifier {
  static const _languageKey = 'language_code';
  static const _themeKey = 'theme_mode';
  static const _guideKey = 'guide_seen';
  static const supportedLanguageCodes = ['en', 'si', 'ta'];

  Locale? _locale;

  /// Null means "follow the phone's language" (falls back to English).
  Locale? get locale => _locale;

  /// False on the very first launch, so the language picker is shown.
  bool get hasChosenLanguage => _locale != null;

  // Light by default: most use is outdoors, in bright sun. Farmers can
  // still pick Dark or "same as phone" in Settings.
  ThemeMode _themeMode = ThemeMode.light;

  bool _guideSeen = false;

  /// True once the farmer has finished or skipped the feature guide.
  bool get guideSeen => _guideSeen;

  Future<void> setGuideSeen() async {
    _guideSeen = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_guideKey, true);
  }

  /// Light, dark, or follow the phone (the default).
  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_languageKey);
    if (code != null && supportedLanguageCodes.contains(code)) {
      _locale = Locale(code);
    }
    _guideSeen = prefs.getBool(_guideKey) ?? false;
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == prefs.getString(_themeKey),
      orElse: () => ThemeMode.light,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<void> setLanguage(String code) async {
    if (!supportedLanguageCodes.contains(code)) return;
    _locale = Locale(code);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, code);
  }
}

/// Native names, so each farmer can recognise their own language.
const Map<String, String> kLanguageNames = {
  'si': 'සිංහල',
  'ta': 'தமிழ்',
  'en': 'English',
};

const Map<String, String> kLanguageEnglishNames = {
  'si': 'Sinhala',
  'ta': 'Tamil',
  'en': 'English',
};
