/// One class and its probability (0.0 – 1.0).
class Prediction {
  final String label;
  final double confidence;

  const Prediction(this.label, this.confidence);
}

/// Output of the disease model for one photo.
class ClassificationResult {
  /// Sorted, highest confidence first.
  final List<Prediction> predictions;
  final Duration inferenceTime;

  /// Share of the photo that has a plant-like colour (see leaf_check.dart).
  final double plantFraction;

  /// Mean brightness (0–255) and sharpness of the photo (leaf_check.dart).
  final double brightness;
  final double sharpness;

  const ClassificationResult(this.predictions, this.inferenceTime,
      {this.plantFraction = 1.0, this.brightness = 128, this.sharpness = 1000});

  bool get isTooDark => brightness < 45;
  bool get isTooBright => brightness > 225;

  /// Only very blurred photos: leaves are smoother than most scenes, so
  /// the limit is set low to avoid false warnings.
  bool get isBlurry => sharpness < 8;

  Prediction get top => predictions.first;

  /// Below this the app warns the farmer instead of giving firm advice.
  static const double lowConfidenceThreshold = 0.60;

  bool get isLowConfidence => top.confidence < lowConfidenceThreshold;

  /// Below this share of leaf-coloured pixels the photo is probably not a
  /// leaf (a person, a wall, a dark or covered camera). The model would
  /// still name a disease, so the app asks for a new photo instead.
  static const double minPlantFraction = 0.12;

  /// Model class for photos that are not a leaf (added in the third
  /// model; older models simply don't have it).
  static const notLeafLabel = 'not_a_leaf';

  /// Passes both checks: enough leaf colour, and the model itself does
  /// not say "not a leaf".
  bool get looksLikeLeaf =>
      plantFraction >= minPlantFraction && top.label != notLeafLabel;

  /// Same result without the "not a leaf" class (used for "Analyse anyway"
  /// and for the list of other possible results).
  ClassificationResult withoutNotLeaf() => ClassificationResult(
        predictions.where((p) => p.label != notLeafLabel).toList(),
        inferenceTime,
        plantFraction: plantFraction,
        brightness: brightness,
        sharpness: sharpness,
      );
}
