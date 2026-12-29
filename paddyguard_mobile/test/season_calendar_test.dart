import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:paddyguard_mobile/models/season_calendar.dart';

void main() {
  final cal = SeasonCalendar.fromJson(
    jsonDecode(File('assets/data/season_calendar.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('stages cover every day from planting to harvest', () {
    for (var d = 0; d <= cal.cropDays; d++) {
      final s = cal.stageOn(d);
      expect(d >= s.from && d <= s.to, isTrue, reason: 'day $d');
    }
  });

  test('blast risk in tillering, none at establishment', () {
    expect(cal.risksOn(10), isEmpty);
    expect(cal.risksOn(28).map((r) => r.disease), contains('rice_blast'));
    expect(cal.risksOn(40).map((r) => r.disease),
        containsAll(['rice_blast', 'rice_bacterial_leaf_blight']));
  });

  test('Maha planting window in late October', () {
    final s = cal.statusOn(DateTime(2026, 10, 25));
    expect(s.phase, SeasonPhase.planting);
    expect(s.season.id, 'maha');
  });

  test('preparing before Yala, waiting in mid-year', () {
    expect(cal.statusOn(DateTime(2027, 4, 1)).phase, SeasonPhase.preparing);
    final july = cal.statusOn(DateTime(2027, 7, 1));
    expect(july.phase, SeasonPhase.waiting);
    expect(july.season.id, 'maha');
  });

  test('risk labels exist in diseases.json', () {
    final diseases = (jsonDecode(
                File('assets/data/diseases.json').readAsStringSync())
            as Map<String, dynamic>)['diseases'] as List;
    final ids = {for (final d in diseases) (d as Map)['id']};
    for (final r in cal.risks) {
      expect(ids, contains(r.disease));
    }
  });
}
