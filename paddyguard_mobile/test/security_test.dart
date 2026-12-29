import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:paddyguard_mobile/models/soil_reading.dart';

List<int> _packet(Object json) => utf8.encode(jsonEncode(json));

void main() {
  group('Bluetooth soil packets', () {
    test('a normal reading is accepted', () {
      final r = SoilReading.tryParse(_packet({'m': 42, 'ph': 6.5, 't': 29, 'h': 70}));
      expect(r, isNotNull);
      expect(r!.ph, 6.5);
    });

    test('impossible values from a fake device are rejected', () {
      expect(SoilReading.tryParse(_packet({'m': 42, 'ph': 50, 't': 29, 'h': 70})), isNull);
      expect(SoilReading.tryParse(_packet({'m': -5, 'ph': 6, 't': 29, 'h': 70})), isNull);
      expect(SoilReading.tryParse(_packet({'m': 42, 'ph': 6, 't': 500, 'h': 70})), isNull);
      expect(SoilReading.tryParse(_packet({'m': 42, 'ph': 6, 't': 29, 'h': 101})), isNull);
    });

    test('garbage, missing fields and oversized packets are rejected', () {
      expect(SoilReading.tryParse(utf8.encode('not json')), isNull);
      expect(SoilReading.tryParse(_packet({'m': 42})), isNull);
      expect(SoilReading.tryParse(List.filled(5000, 65)), isNull);
      expect(SoilReading.tryParse(const []), isNull);
    });
  });
}
