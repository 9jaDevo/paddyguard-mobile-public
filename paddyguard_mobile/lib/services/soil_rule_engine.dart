import '../models/soil_reading.dart';

enum Crop { paddy, tomato, chili }

enum Suitability { suitable, marginal, unsuitable }

/// Advice codes. The screen turns them into English/Sinhala/Tamil text,
/// so this engine stays language-independent and easy to unit test.
enum SoilAdvice {
  allGood,
  phLow,
  phHigh,
  moistureLow,
  moistureHigh,
  tempHigh,
  tempLow,
  followDoa,
}

/// A [min, max] ideal band, with a tolerance band around it that is
/// treated as "marginal" instead of "unsuitable".
class Range {
  final double min;
  final double max;
  final double tolerance;

  const Range(this.min, this.max, {required this.tolerance});

  Suitability rate(double v) {
    if (v >= min && v <= max) return Suitability.suitable;
    if (v >= min - tolerance && v <= max + tolerance) return Suitability.marginal;
    return Suitability.unsuitable;
  }
}

class CropProfile {
  final Range ph;
  final Range moisture; // %
  final Range temperature; // °C

  const CropProfile({
    required this.ph,
    required this.moisture,
    required this.temperature,
  });
}

/// Agronomic thresholds. Paddy pH follows the proposal (6.0–7.0).
/// TODO(verify): confirm every value against DOA Sri Lanka crop
/// recommendations and cite the source in the report.
const Map<Crop, CropProfile> kCropProfiles = {
  Crop.paddy: CropProfile(
    ph: Range(6.0, 7.0, tolerance: 0.5),
    moisture: Range(60, 100, tolerance: 15),
    temperature: Range(20, 35, tolerance: 3),
  ),
  Crop.tomato: CropProfile(
    ph: Range(6.0, 6.8, tolerance: 0.5),
    moisture: Range(40, 70, tolerance: 10),
    temperature: Range(18, 30, tolerance: 3),
  ),
  Crop.chili: CropProfile(
    ph: Range(6.0, 7.0, tolerance: 0.5),
    moisture: Range(40, 70, tolerance: 10),
    temperature: Range(20, 32, tolerance: 3),
  ),
};

class SoilAssessment {
  final Suitability overall;
  final List<SoilAdvice> advice;

  const SoilAssessment(this.overall, this.advice);
}

class SoilRuleEngine {
  const SoilRuleEngine();

  SoilAssessment assess(SoilReading r, Crop crop) {
    final p = kCropProfiles[crop]!;
    final ratings = <Suitability>[];
    final advice = <SoilAdvice>[];

    final ph = p.ph.rate(r.ph);
    ratings.add(ph);
    if (ph != Suitability.suitable) {
      advice.add(r.ph < p.ph.min ? SoilAdvice.phLow : SoilAdvice.phHigh);
    }

    final m = p.moisture.rate(r.moisturePercent);
    ratings.add(m);
    if (m != Suitability.suitable) {
      advice.add(r.moisturePercent < p.moisture.min
          ? SoilAdvice.moistureLow
          : SoilAdvice.moistureHigh);
    }

    final t = p.temperature.rate(r.temperatureC);
    ratings.add(t);
    if (t != Suitability.suitable) {
      advice.add(r.temperatureC < p.temperature.min
          ? SoilAdvice.tempLow
          : SoilAdvice.tempHigh);
    }

    final overall = ratings.contains(Suitability.unsuitable)
        ? Suitability.unsuitable
        : ratings.contains(Suitability.marginal)
            ? Suitability.marginal
            : Suitability.suitable;

    if (advice.isEmpty) advice.add(SoilAdvice.allGood);
    advice.add(SoilAdvice.followDoa);

    return SoilAssessment(overall, advice);
  }
}
