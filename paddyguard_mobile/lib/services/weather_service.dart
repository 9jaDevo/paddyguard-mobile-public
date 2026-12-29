import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/spray_advice.dart';
import 'location_service.dart';

/// One day of the forecast.
class DayWeather {
  final DateTime date;

  /// WMO weather code (0 clear … 95 thunderstorm).
  final int code;
  final double tMax;
  final double tMin;
  final double rainMm;
  final int rainChance;

  /// Mean relative humidity (%), from the hourly values.
  final double humidity;

  const DayWeather({
    required this.date,
    required this.code,
    required this.tMax,
    required this.tMin,
    required this.rainMm,
    required this.rainChance,
    required this.humidity,
  });

  /// Wet or very humid: conditions in which blast and bacterial leaf
  /// blight spread faster.
  bool get favoursDisease => rainMm >= 5 || humidity >= 85;

  Map<String, Object> toJson() => {
        'date': date.toIso8601String(),
        'code': code,
        'tMax': tMax,
        'tMin': tMin,
        'rainMm': rainMm,
        'rainChance': rainChance,
        'humidity': humidity,
      };

  factory DayWeather.fromJson(Map<String, dynamic> j) => DayWeather(
        date: DateTime.parse(j['date'] as String),
        code: j['code'] as int,
        tMax: (j['tMax'] as num).toDouble(),
        tMin: (j['tMin'] as num).toDouble(),
        rainMm: (j['rainMm'] as num).toDouble(),
        rainChance: j['rainChance'] as int,
        humidity: (j['humidity'] as num).toDouble(),
      );
}

class Forecast {
  final DateTime fetchedAt;

  /// True when the farmer's own location was used (else the district centre).
  final bool nearYou;
  final List<DayWeather> days;

  /// Hour-by-hour forecast, used for the spray advice.
  final List<HourWeather> hours;

  const Forecast({
    required this.fetchedAt,
    required this.nearYou,
    required this.days,
    this.hours = const [],
  });

  /// Every hour from now on, rated for spraying.
  List<SprayHour> sprayHours(DateTime now) => SprayAdvice.rate(hours, now);

  /// Any wet / humid day in the next three days.
  bool get diseaseWeatherSoon => days.take(3).any((d) => d.favoursDisease);

  Map<String, Object> toJson() => {
        'fetchedAt': fetchedAt.toIso8601String(),
        'nearYou': nearYou,
        'days': [for (final d in days) d.toJson()],
        'hours': [for (final h in hours) h.toJson()],
      };

  factory Forecast.fromJson(Map<String, dynamic> j) => Forecast(
        fetchedAt: DateTime.parse(j['fetchedAt'] as String),
        nearYou: j['nearYou'] as bool,
        days: [
          for (final d in j['days'] as List)
            DayWeather.fromJson(d as Map<String, dynamic>),
        ],
        // Forecasts saved by older versions have no hours.
        hours: [
          for (final h in (j['hours'] as List?) ?? const [])
            HourWeather.fromJson(h as Map<String, dynamic>),
        ],
      );
}

/// 3-day forecast from Open-Meteo (free, no key; data CC BY 4.0).
/// Needs internet to update; the last forecast is kept on the phone and
/// shown offline with its time.
class WeatherService extends ChangeNotifier {
  static const _cacheKey = 'weather_cache';
  static const _maxAge = Duration(hours: 3);

  /// Anuradhapura town, used when the phone's location is not known.
  static const _fallback = LatLng(8.3114, 80.4037);

  final LocationService _location;

  WeatherService(this._location);

  Forecast? _forecast;
  bool _loading = false;
  bool _failed = false;

  Forecast? get forecast => _forecast;
  bool get loading => _loading;

  /// The last update attempt failed (usually: no internet).
  bool get failed => _failed;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null) {
        _forecast =
            Forecast.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        notifyListeners();
      }
    } catch (_) {}
    await refresh();
  }

  /// Fetches a new forecast if the saved one is older than 3 hours.
  Future<void> refresh({bool force = false}) async {
    final f = _forecast;
    if (_loading) return;
    if (!force &&
        f != null &&
        f.hours.isNotEmpty &&
        DateTime.now().difference(f.fetchedAt) < _maxAge) {
      return;
    }
    _loading = true;
    notifyListeners();
    try {
      final me = await _location.lastKnown();
      final point = me ?? _fallback;
      final fresh = await _fetch(point, nearYou: me != null);
      _forecast = fresh;
      _failed = false;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(fresh.toJson()));
    } catch (_) {
      _failed = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Forecast> _fetch(LatLng p, {required bool nearYou}) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      // Rounded to 0.1° (about 10 km): enough for the forecast, whose grid
      // is several km wide, and only an approximate location leaves the
      // phone (Google Play "approximate location").
      'latitude': p.latitude.toStringAsFixed(1),
      'longitude': p.longitude.toStringAsFixed(1),
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,'
          'precipitation_sum,precipitation_probability_max',
      'hourly': 'relative_humidity_2m,temperature_2m,precipitation,'
          'precipitation_probability,weather_code,wind_speed_10m,'
          'wind_gusts_10m',
      'wind_speed_unit': 'kmh',
      'timezone': 'Asia/Colombo',
      'forecast_days': '3',
    });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      final body = await res.transform(utf8.decoder).join();
      return _parse(jsonDecode(body) as Map<String, dynamic>, nearYou);
    } finally {
      client.close();
    }
  }

  @visibleForTesting
  static Forecast parseForTest(Map<String, dynamic> j) => _parse(j, true);

  static Forecast _parse(Map<String, dynamic> j, bool nearYou) {
    final daily = j['daily'] as Map<String, dynamic>;
    final hourly = j['hourly'] as Map<String, dynamic>;
    final times = (daily['time'] as List).cast<String>();
    final hTimes = (hourly['time'] as List).cast<String>();
    final hRh = hourly['relative_humidity_2m'] as List;

    double num0(List l, int i) => (l[i] as num?)?.toDouble() ?? 0;
    List h(String k) => (hourly[k] as List?) ?? List.filled(hTimes.length, null);
    final hTemp = h('temperature_2m');
    final hRain = h('precipitation');
    final hChance = h('precipitation_probability');
    final hCode = h('weather_code');
    final hWind = h('wind_speed_10m');
    final hGust = h('wind_gusts_10m');

    return Forecast(
      fetchedAt: DateTime.now(),
      nearYou: nearYou,
      days: [
        for (var i = 0; i < times.length; i++)
          DayWeather(
            date: DateTime.parse(times[i]),
            code: (daily['weather_code'] as List)[i] as int? ?? 0,
            tMax: num0(daily['temperature_2m_max'] as List, i),
            tMin: num0(daily['temperature_2m_min'] as List, i),
            rainMm: num0(daily['precipitation_sum'] as List, i),
            rainChance:
                ((daily['precipitation_probability_max'] as List)[i] as num?)
                        ?.round() ??
                    0,
            humidity: _meanFor(times[i], hTimes, hRh),
          ),
      ],
      hours: [
        for (var i = 0; i < hTimes.length; i++)
          HourWeather(
            time: DateTime.parse(hTimes[i]),
            code: (hCode[i] as num?)?.round() ?? 0,
            temp: num0(hTemp, i),
            rainMm: num0(hRain, i),
            rainChance: (hChance[i] as num?)?.round() ?? 0,
            wind: num0(hWind, i),
            gust: num0(hGust, i),
          ),
      ],
    );
  }

  static double _meanFor(String day, List<String> times, List values) {
    var sum = 0.0;
    var n = 0;
    for (var i = 0; i < times.length; i++) {
      final v = values[i];
      if (times[i].startsWith(day) && v is num) {
        sum += v;
        n++;
      }
    }
    return n == 0 ? 0 : sum / n;
  }
}
