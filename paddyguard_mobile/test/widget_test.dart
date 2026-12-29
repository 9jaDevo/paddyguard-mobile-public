import 'package:flutter_test/flutter_test.dart';
import 'package:paddyguard_mobile/models/classification_result.dart';

// Widget tests for screens come later; this replaces the default
// counter-app test that `flutter create` generates.
void main() {
  test('low-confidence threshold', () {
    const low = ClassificationResult([Prediction('rice_blast', 0.45)], Duration.zero);
    const high = ClassificationResult([Prediction('rice_blast', 0.92)], Duration.zero);
    expect(low.isLowConfidence, isTrue);
    expect(high.isLowConfidence, isFalse);
  });
}
