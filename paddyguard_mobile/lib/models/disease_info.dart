import 'localized.dart';

/// Advice for one model output class (e.g. "rice_blast").
/// Loaded from assets/data/diseases.json.
class DiseaseInfo {
  final String id;
  final String crop;
  final bool isHealthy;

  /// True for insect damage (e.g. stem borer, hispa) rather than a disease.
  final bool isInsect;
  final LocalizedText name;
  final String? scientificName;
  final LocalizedList symptoms;
  final LocalizedList treatment;
  final LocalizedList chemical;
  final LocalizedList prevention;

  /// False until the text has been checked against DOA bulletins.
  final bool verified;

  const DiseaseInfo({
    required this.id,
    required this.crop,
    required this.isHealthy,
    this.isInsect = false,
    required this.name,
    required this.scientificName,
    required this.symptoms,
    required this.treatment,
    required this.chemical,
    required this.prevention,
    required this.verified,
  });

  factory DiseaseInfo.fromJson(Map<String, dynamic> json) {
    LocalizedList list(String key) => json[key] == null
        ? const LocalizedList({})
        : LocalizedList.fromJson(json[key] as Map<String, dynamic>);

    return DiseaseInfo(
      id: json['id'] as String,
      crop: json['crop'] as String,
      isHealthy: json['healthy'] as bool? ?? false,
      isInsect: json['cause'] == 'insect',
      name: LocalizedText.fromJson(json['name'] as Map<String, dynamic>),
      scientificName: json['scientificName'] as String?,
      symptoms: list('symptoms'),
      treatment: list('treatment'),
      chemical: list('chemical'),
      prevention: list('prevention'),
      verified: json['verified'] as bool? ?? false,
    );
  }
}
