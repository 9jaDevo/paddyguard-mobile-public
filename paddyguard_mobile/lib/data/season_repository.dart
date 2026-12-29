import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/season_calendar.dart';

/// Loads the paddy season calendar (planting windows, crop stages and
/// disease-risk weeks) from assets/data/season_calendar.json.
class SeasonRepository {
  static const _assetPath = 'assets/data/season_calendar.json';

  SeasonCalendar? _cache;

  Future<SeasonCalendar> load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString(_assetPath);
    _cache = SeasonCalendar.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    return _cache!;
  }
}
