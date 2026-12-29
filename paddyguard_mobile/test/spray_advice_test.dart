import 'package:flutter_test/flutter_test.dart';
import 'package:paddyguard_mobile/models/spray_advice.dart';
import 'package:paddyguard_mobile/services/weather_service.dart';

/// 24 calm, dry, mild hours starting at midnight on 1 Dec 2026.
List<HourWeather> day({
  Map<int, double> rain = const {},
  Map<int, double> wind = const {},
  Map<int, double> temp = const {},
}) =>
    [
      for (var h = 0; h < 24; h++)
        HourWeather(
          time: DateTime(2026, 12, 1, h),
          code: 1,
          temp: temp[h] ?? 27,
          rainMm: rain[h] ?? 0,
          rainChance: (rain[h] ?? 0) > 0 ? 80 : 10,
          wind: wind[h] ?? 8,
          gust: (wind[h] ?? 8) + 5,
        ),
    ];

void main() {
  final morning = DateTime(2026, 12, 1, 5, 30);

  test('dry, breezy, mild daylight hours are good; night is not offered', () {
    final r = SprayAdvice.rate(day(), morning);
    expect(r.first.hour.time.hour, 5);
    expect(r.first.reason, SprayReason.dark);
    final six = r.firstWhere((x) => x.hour.time.hour == 6);
    expect(six.level, SprayLevel.good);
    final w = SprayAdvice.nextWindow(r)!;
    expect(w.start.hour, 6);
    expect(w.end.hour, 18);
  });

  test('rain within 4 hours blocks spraying before it', () {
    final r = SprayAdvice.rate(day(rain: {12: 3}), morning);
    SprayHour at(int h) => r.firstWhere((x) => x.hour.time.hour == h);
    expect(at(7).level, SprayLevel.good);
    expect(at(8).reason, SprayReason.rainSoon);
    expect(at(11).reason, SprayReason.rainSoon);
    expect(at(12).reason, SprayReason.rainNow);
    expect(at(13).level, SprayLevel.good);
    expect(SprayAdvice.mainProblemToday(r, morning), SprayReason.rainSoon);
  });

  test('wind, heat and still air', () {
    final r = SprayAdvice.rate(
        day(wind: {9: 20, 10: 1}, temp: {13: 33}), morning);
    SprayHour at(int h) => r.firstWhere((x) => x.hour.time.hour == h);
    expect(at(9).reason, SprayReason.windy);
    expect(at(10).level, SprayLevel.care);
    expect(at(13).reason, SprayReason.hot);
  });

  test('a single good hour is not offered as a window', () {
    final hot = {for (var h = 6; h < 18; h++) h: 34.0}..remove(7);
    final r = SprayAdvice.rate(day(temp: hot), morning);
    expect(SprayAdvice.nextWindow(r), isNull);
  });

  test('Open-Meteo hourly data is read and survives the offline cache', () {
    final f = WeatherService.parseForTest({
      'daily': {
        'time': ['2026-12-01'],
        'weather_code': [61],
        'temperature_2m_max': [31.0],
        'temperature_2m_min': [23.0],
        'precipitation_sum': [6.0],
        'precipitation_probability_max': [70],
      },
      'hourly': {
        'time': ['2026-12-01T06:00', '2026-12-01T07:00'],
        'relative_humidity_2m': [90, 88],
        'temperature_2m': [24.0, 25.5],
        'precipitation': [0.0, 1.2],
        'precipitation_probability': [20, 65],
        'weather_code': [2, 61],
        'wind_speed_10m': [6.1, 9.0],
        'wind_gusts_10m': [12.0, 18.0],
      },
    });
    expect(f.hours, hasLength(2));
    expect(f.hours[1].rainMm, 1.2);
    expect(f.hours[1].rainChance, 65);
    final again = Forecast.fromJson(f.toJson());
    expect(again.hours[0].wind, 6.1);
    expect(again.days.single.rainMm, 6.0);
  });
}
