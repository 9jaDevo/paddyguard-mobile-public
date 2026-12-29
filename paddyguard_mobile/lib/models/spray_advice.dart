/// Spray-weather advice for knapsack spraying in the paddy field.
///
/// Rules (from agricultural extension guidance; the product label always
/// comes first):
/// - Rain: most sprays need a rain-free period after spraying. We ask for
///   no rain in the spraying hour and the [rainFreeHours] after it.
/// - Wind: spray in a light, steady breeze of about 2–15 km/h. Stronger
///   wind blows the spray off the crop; gusts make it worse.
///   (Ontario OMAFRA; GRDC "Managing spray drift"; Health Canada.)
/// - Still air (under 2 km/h) can hold fine droplets in the air, so it
///   is shown as "spray with care", not as a good hour.
/// - Heat: above about 30 °C droplets dry before they reach the leaf and
///   the person spraying is at risk of heat stress, so midday is avoided.
/// - Only daylight hours (06:00–18:00) are suggested.
library;

/// One hour of the forecast.
class HourWeather {
  final DateTime time;
  final int code;
  final double temp;
  final double rainMm;
  final int rainChance;
  final double wind;
  final double gust;

  const HourWeather({
    required this.time,
    required this.code,
    required this.temp,
    required this.rainMm,
    required this.rainChance,
    required this.wind,
    required this.gust,
  });

  Map<String, Object> toJson() => {
        't': time.toIso8601String(),
        'c': code,
        'temp': temp,
        'rain': rainMm,
        'p': rainChance,
        'w': wind,
        'g': gust,
      };

  factory HourWeather.fromJson(Map<String, dynamic> j) => HourWeather(
        time: DateTime.parse(j['t'] as String),
        code: j['c'] as int,
        temp: (j['temp'] as num).toDouble(),
        rainMm: (j['rain'] as num).toDouble(),
        rainChance: j['p'] as int,
        wind: (j['w'] as num).toDouble(),
        gust: (j['g'] as num).toDouble(),
      );
}

/// Why an hour is or is not good for spraying (most important first).
enum SprayReason { good, rainNow, rainSoon, windy, hot, calm, dark }

enum SprayLevel { good, care, no }

class SprayHour {
  final HourWeather hour;
  final SprayLevel level;
  final SprayReason reason;

  const SprayHour(this.hour, this.level, this.reason);
}

/// A run of good hours, e.g. 06:00–09:00.
class SprayWindow {
  final DateTime start;

  /// Exclusive: the window ends when this hour starts.
  final DateTime end;

  const SprayWindow(this.start, this.end);

  int get hours => end.difference(start).inHours;
}

class SprayAdvice {
  static const rainFreeHours = 4;
  static const maxWind = 15.0;
  static const maxGust = 25.0;
  static const minWind = 2.0;
  static const maxTemp = 30.0;
  static const rainChanceLimit = 50;
  static const firstHour = 6;
  static const lastHour = 18;

  /// Each hour from [from] (rounded down to the hour) with its verdict.
  static List<SprayHour> rate(List<HourWeather> hours, DateTime from) {
    final start = DateTime(from.year, from.month, from.day, from.hour);
    final out = <SprayHour>[];
    for (var i = 0; i < hours.length; i++) {
      final h = hours[i];
      if (h.time.isBefore(start)) continue;
      out.add(_rateOne(hours, i));
    }
    return out;
  }

  static bool _wet(HourWeather h) =>
      h.rainMm >= 0.2 || h.rainChance >= rainChanceLimit;

  static SprayHour _rateOne(List<HourWeather> hours, int i) {
    final h = hours[i];
    if (h.time.hour < firstHour || h.time.hour >= lastHour) {
      return SprayHour(h, SprayLevel.no, SprayReason.dark);
    }
    if (_wet(h)) return SprayHour(h, SprayLevel.no, SprayReason.rainNow);
    for (var k = 1; k <= rainFreeHours && i + k < hours.length; k++) {
      if (_wet(hours[i + k])) {
        return SprayHour(h, SprayLevel.no, SprayReason.rainSoon);
      }
    }
    if (h.wind > maxWind || h.gust > maxGust) {
      return SprayHour(h, SprayLevel.no, SprayReason.windy);
    }
    if (h.temp > maxTemp) return SprayHour(h, SprayLevel.no, SprayReason.hot);
    if (h.wind < minWind) {
      return SprayHour(h, SprayLevel.care, SprayReason.calm);
    }
    return SprayHour(h, SprayLevel.good, SprayReason.good);
  }

  /// The first run of at least two good hours, or null when there is none
  /// in the forecast.
  static SprayWindow? nextWindow(List<SprayHour> rated) {
    for (var i = 0; i < rated.length; i++) {
      if (rated[i].level != SprayLevel.good) continue;
      var j = i;
      while (j + 1 < rated.length &&
          rated[j + 1].level == SprayLevel.good &&
          rated[j + 1].hour.time.difference(rated[j].hour.time).inHours == 1) {
        j++;
      }
      if (j > i) {
        return SprayWindow(rated[i].hour.time,
            rated[j].hour.time.add(const Duration(hours: 1)));
      }
      i = j;
    }
    return null;
  }

  /// The main reason the rest of today is not good, for the headline.
  static SprayReason? mainProblemToday(List<SprayHour> rated, DateTime now) {
    final counts = <SprayReason, int>{};
    for (final r in rated) {
      if (r.hour.time.day != now.day || r.reason == SprayReason.dark) continue;
      if (r.level == SprayLevel.good) continue;
      counts[r.reason] = (counts[r.reason] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    // Rain matters most to farmers: it washes the spray off.
    final rain = (counts[SprayReason.rainNow] ?? 0) +
        (counts[SprayReason.rainSoon] ?? 0);
    if (rain > 0) return SprayReason.rainSoon;
    return (counts.entries.toList()..sort((a, b) => b.value - a.value))
        .first
        .key;
  }
}
