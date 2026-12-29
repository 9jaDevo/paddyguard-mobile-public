import 'classification_result.dart';

/// One saved leaf check, shown on Home ("Recent checks") and in History.
class CheckRecord {
  final int id;
  final String label;
  final double confidence;
  final String imagePath;
  final bool isHealthy;
  final DateTime createdAt;

  const CheckRecord({
    required this.id,
    required this.label,
    required this.confidence,
    required this.imagePath,
    required this.isHealthy,
    required this.createdAt,
  });

  /// The model was not sure: shown as "Not recognised", not as a disease.
  bool get isUncertain =>
      confidence < ClassificationResult.lowConfidenceThreshold;

  factory CheckRecord.fromMap(Map<String, Object?> m) => CheckRecord(
        id: m['id'] as int,
        label: m['label'] as String,
        confidence: (m['confidence'] as num).toDouble(),
        imagePath: m['image_path'] as String,
        isHealthy: (m['healthy'] as int) == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      );
}
