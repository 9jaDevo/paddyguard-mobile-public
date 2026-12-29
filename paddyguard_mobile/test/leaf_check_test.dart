import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paddyguard_mobile/models/check_record.dart';
import 'package:paddyguard_mobile/models/classification_result.dart';
import 'package:paddyguard_mobile/services/leaf_check.dart';

img.Image _solid(int r, int g, int b) =>
    img.Image(width: 40, height: 40)..clear(img.ColorRgb8(r, g, b));

/// Grey background with a leaf-coloured centre covering ~[share] of it.
img.Image _leafOnGrey(int r, int g, int b) {
  final im = _solid(120, 110, 100);
  img.fillRect(im, x1: 8, y1: 8, x2: 32, y2: 32, color: img.ColorRgb8(r, g, b));
  return im;
}

CheckRecord _record(double confidence) => CheckRecord(
      id: 1,
      label: 'rice_blast',
      confidence: confidence,
      imagePath: '',
      isHealthy: false,
      createdAt: DateTime(2026, 11, 27),
    );

void main() {
  group('plantFraction', () {
    test('green and diseased-leaf colours count as plant', () {
      expect(plantFraction(_solid(70, 140, 50)), greaterThan(0.9)); // green
      expect(plantFraction(_solid(190, 190, 60)), greaterThan(0.9)); // yellowing
      expect(plantFraction(_solid(150, 120, 60)), greaterThan(0.9)); // brown leaf
    });

    test('non-leaf colours do not', () {
      expect(plantFraction(_solid(128, 128, 128)), 0); // grey wall
      expect(plantFraction(_solid(0, 0, 0)), 0); // dark / covered camera
      expect(plantFraction(_solid(220, 180, 150)), 0); // skin
      expect(plantFraction(_solid(40, 60, 200)), 0); // blue
    });

    test('a leaf on a grey background passes the leaf check', () {
      final f = plantFraction(_leafOnGrey(70, 140, 50));
      expect(f, greaterThan(ClassificationResult.minPlantFraction));
    });
  });

  group('confidence', () {
    test('results below the threshold are marked uncertain', () {
      expect(_record(0.45).isUncertain, isTrue);
      expect(_record(0.59).isUncertain, isTrue);
      expect(_record(0.60).isUncertain, isFalse);
      expect(_record(0.93).isUncertain, isFalse);
    });

    test('photos with too little leaf colour are not leaves', () {
      ClassificationResult r(double f) => ClassificationResult(
          const [Prediction('rice_blast', 0.9)], Duration.zero,
          plantFraction: f);
      expect(r(0.03).looksLikeLeaf, isFalse);
      expect(r(0.40).looksLikeLeaf, isTrue);
    });

    test("the model's own 'not a leaf' class also rejects the photo", () {
      final res = ClassificationResult(const [
        Prediction('not_a_leaf', 0.8),
        Prediction('rice_blast', 0.15),
      ], Duration.zero, plantFraction: 0.4);
      expect(res.looksLikeLeaf, isFalse);
      expect(res.withoutNotLeaf().top.label, 'rice_blast');
    });
  });
}
