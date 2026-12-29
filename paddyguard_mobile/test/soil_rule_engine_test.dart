import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:paddyguard_mobile/models/soil_reading.dart';
import 'package:paddyguard_mobile/services/soil_rule_engine.dart';

SoilReading reading({double m = 70, double ph = 6.5, double t = 28}) =>
    SoilReading(
      moisturePercent: m,
      ph: ph,
      temperatureC: t,
      humidityPercent: 70,
      receivedAt: DateTime(2026),
    );

void main() {
  const engine = SoilRuleEngine();

  test('ideal paddy soil is suitable', () {
    final a = engine.assess(reading(), Crop.paddy);
    expect(a.overall, Suitability.suitable);
    expect(a.advice, [SoilAdvice.allGood, SoilAdvice.followDoa]);
  });

  test('slightly acidic soil is marginal and suggests lime', () {
    final a = engine.assess(reading(ph: 5.7), Crop.paddy);
    expect(a.overall, Suitability.marginal);
    expect(a.advice, contains(SoilAdvice.phLow));
  });

  test('very acidic soil is unsuitable', () {
    final a = engine.assess(reading(ph: 4.8), Crop.paddy);
    expect(a.overall, Suitability.unsuitable);
  });

  test('dry soil asks for irrigation', () {
    final a = engine.assess(reading(m: 20), Crop.tomato);
    expect(a.advice, contains(SoilAdvice.moistureLow));
    expect(a.overall, Suitability.unsuitable);
  });

  test('BLE packet parses, and malformed packets return null', () {
    final ok = SoilReading.tryParse(
        utf8.encode('{"m":42.5,"ph":6.4,"t":29.1,"h":71.0}'));
    expect(ok?.ph, 6.4);
    expect(SoilReading.tryParse(utf8.encode('garbage')), isNull);
  });
}
