import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/disease_repository.dart';
import '../data/season_repository.dart';
import '../models/season_calendar.dart';
import '../services/reminder_service.dart';

/// The farmer's current crop: when it was planted, and from that the crop
/// stage, the week number and this week's disease risks.
class SeasonController extends ChangeNotifier {
  static const _plantedKey = 'planted_on';

  final SeasonRepository _repo;
  final DiseaseRepository _diseases;
  final ReminderService _reminders;

  SeasonController(this._repo, this._diseases, this._reminders);

  SeasonCalendar? _calendar;
  DateTime? _plantedOn;
  Locale? _locale;

  SeasonCalendar? get calendar => _calendar;
  DateTime? get plantedOn => _plantedOn;

  /// Days since planting (0 on the planting day), or null.
  int? get day {
    final p = _plantedOn;
    if (p == null) return null;
    final today = DateUtils.dateOnly(DateTime.now());
    return today.difference(p).inDays;
  }

  /// True while the crop is in the field (planted, not past harvest).
  bool get inField {
    final d = day;
    return d != null && d >= 0 && d <= (_calendar?.cropDays ?? 105);
  }

  bool get pastHarvest {
    final d = day;
    return d != null && d > (_calendar?.cropDays ?? 105);
  }

  Future<void> load() async {
    _calendar = await _repo.load();
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_plantedKey);
    _plantedOn =
        ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    notifyListeners();
    // Refresh reminders on every launch (they may have been cleared by a
    // phone restart or an app update).
    if (_locale != null) await _reschedule();
  }

  /// Called with the app language; rebuilds reminders if it changed.
  void updateLocale(Locale locale) {
    if (locale == _locale) return;
    _locale = locale;
    _reschedule();
  }

  Future<void> setPlantedOn(DateTime date) async {
    _plantedOn = DateUtils.dateOnly(date);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_plantedKey, _plantedOn!.millisecondsSinceEpoch);
    await _reminders.requestPermission();
    await _reschedule();
  }

  Future<void> clear() async {
    _plantedOn = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_plantedKey);
    await _reschedule();
  }

  Future<void> _reschedule() async {
    final cal = _calendar;
    if (cal == null) return;
    await _reminders.updateSeason(
      calendar: cal,
      diseases: _diseases,
      plantedOn: _plantedOn,
      locale: _locale ?? const Locale('en'),
    );
  }
}
