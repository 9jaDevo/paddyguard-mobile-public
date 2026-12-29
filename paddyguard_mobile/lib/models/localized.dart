/// Text stored in English, Sinhala and Tamil.
/// Falls back to English when a translation is missing.
class LocalizedText {
  final Map<String, String> _values;

  const LocalizedText(this._values);

  factory LocalizedText.fromJson(Map<String, dynamic> json) =>
      LocalizedText(json.map((k, v) => MapEntry(k, v as String)));

  String of(String languageCode) =>
      _values[languageCode] ?? _values['en'] ?? '';
}

/// A list of lines (e.g. symptoms) in each language.
class LocalizedList {
  final Map<String, List<String>> _values;

  const LocalizedList(this._values);

  factory LocalizedList.fromJson(Map<String, dynamic> json) => LocalizedList(
        json.map((k, v) => MapEntry(k, List<String>.from(v as List))),
      );

  List<String> of(String languageCode) =>
      _values[languageCode] ?? _values['en'] ?? const [];
}
