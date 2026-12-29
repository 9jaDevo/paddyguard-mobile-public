import 'package:flutter_test/flutter_test.dart';
import 'package:paddyguard_mobile/models/treatment_plan.dart';
import 'package:paddyguard_mobile/services/weather_service.dart';

TreatmentStep _step(int id, int day, bool done) => TreatmentStep(
      id: id,
      planId: 1,
      day: day,
      kind: StepKind.todo,
      index: 0,
      done: done,
      doneAt: null,
    );

void main() {
  group('TreatmentPlan', () {
    final plan = TreatmentPlan(
      id: 1,
      checkId: 5,
      label: 'rice_blast',
      startedOn: DateTime(2026, 11, 27),
      endedAt: null,
      steps: [_step(1, 0, true), _step(2, 0, true), _step(3, 7, false),
        _step(4, 14, false)],
    );

    test('progress counts done steps', () {
      expect(plan.doneCount, 2);
      expect(plan.progress, 0.5);
      expect(plan.allDone, isFalse);
      expect(plan.active, isTrue);
    });

    test('next step is the earliest open one, with its date', () {
      expect(plan.nextStep!.day, 7);
      expect(plan.dateOf(plan.nextStep!), DateTime(2026, 12, 4));
    });
  });

  group('Weather', () {
    DayWeather day({double rain = 0, double rh = 60}) => DayWeather(
          date: DateTime(2026, 11, 27),
          code: 3,
          tMax: 31,
          tMin: 23,
          rainMm: rain,
          rainChance: 40,
          humidity: rh,
        );

    test('wet or very humid days favour disease', () {
      expect(day(rain: 6).favoursDisease, isTrue);
      expect(day(rh: 88).favoursDisease, isTrue);
      expect(day(rain: 1, rh: 70).favoursDisease, isFalse);
    });

    test('forecast survives the offline cache round trip', () {
      final f = Forecast(
          fetchedAt: DateTime(2026, 11, 27, 8),
          nearYou: true,
          days: [day(rain: 12), day()]);
      final back = Forecast.fromJson(
          Map<String, dynamic>.from(f.toJson()));
      expect(back.days.length, 2);
      expect(back.days.first.rainMm, 12);
      expect(back.diseaseWeatherSoon, isTrue);
    });
  });
}
