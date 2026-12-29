import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/disease_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/season_calendar.dart';
import '../models/treatment_plan.dart';

/// Phone notifications, all scheduled on the phone (no internet, no server):
///  * season: a weekly "check your field" reminder in disease-risk weeks
///    and a reminder before the next Maha / Yala planting window;
///  * treatment: a reminder on each day of a treatment plan that still has
///    steps to do.
///
/// Whenever anything changes, the whole set is cancelled and rebuilt from
/// the latest season and treatment data, so it never goes stale.
class ReminderService {
  static const _channelId = 'season_reminders';
  static const _hour = 7; // 7 am, before farmers go to the field
  static const _plantingId = 900;
  static const _treatmentBase = 2000;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  // Latest inputs.
  SeasonCalendar? _calendar;
  DiseaseRepository? _diseases;
  DateTime? _plantedOn;
  List<TreatmentPlan> _plans = const [];
  Locale _locale = const Locale('en');

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Colombo'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  /// Asks for notification permission (Android 13+). Call after a user
  /// action, e.g. setting a planting date or starting a treatment plan.
  Future<void> requestPermission() async {
    try {
      await _init();
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {
      // Reminders are a convenience: the app works without them.
    }
  }

  /// New season data (planting date, calendar, language).
  Future<void> updateSeason({
    required SeasonCalendar calendar,
    required DiseaseRepository diseases,
    required DateTime? plantedOn,
    required Locale locale,
  }) {
    _calendar = calendar;
    _diseases = diseases;
    _plantedOn = plantedOn;
    _locale = locale;
    return _rebuild();
  }

  /// New list of active treatment plans.
  Future<void> updatePlans(List<TreatmentPlan> plans,
      {required DiseaseRepository diseases}) {
    _plans = plans;
    _diseases = diseases;
    return _rebuild();
  }

  Future<void> _rebuild() async {
    try {
      await _init();
      await _plugin.cancelAll();
      final t = lookupAppLocalizations(_locale);
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          t.remindersChannel,
          channelDescription: t.checkFieldThisWeek,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );
      await _scheduleSeason(t, details);
      await _scheduleTreatments(t, details);
    } catch (_) {
      // Never let reminders break the app.
    }
  }

  tz.TZDateTime _at7(DateTime date) =>
      tz.TZDateTime(tz.local, date.year, date.month, date.day, _hour);

  Future<void> _schedule(int id, DateTime date, String title, String body,
      NotificationDetails details) async {
    final when = _at7(date);
    if (!when.isAfter(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: when,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
    );
  }

  Future<void> _scheduleSeason(
      AppLocalizations t, NotificationDetails details) async {
    final calendar = _calendar;
    final diseases = _diseases;
    if (calendar == null || diseases == null) return;
    final lang = _locale.languageCode;
    final plantedOn = _plantedOn;

    if (plantedOn != null) {
      // One reminder at the start of each week that has a disease risk.
      for (var week = 0; week * 7 <= calendar.cropDays; week++) {
        final day = week * 7;
        final risks = calendar.risksOn(day + 3); // middle of the week
        if (risks.isEmpty) continue;
        final names = <String>[];
        for (final r in risks) {
          final info = await diseases.byLabel(r.disease);
          final n = info?.name.of(lang) ?? r.disease;
          if (!names.contains(n)) names.add(n);
        }
        await _schedule(
          100 + week,
          plantedOn.add(Duration(days: day)),
          t.checkFieldThisWeek,
          '${t.weekStage(week + 1, calendar.stageOn(day + 3).name.of(lang))}'
              ' · ${t.watchFor(names.join(', '))}',
          details,
        );
      }
    }

    // Next planting window (only when no crop is in the field).
    final inField = plantedOn != null &&
        DateTime.now().difference(plantedOn).inDays <= calendar.cropDays;
    if (!inField) {
      final status = calendar.statusOn(DateTime.now());
      if (status.phase != SeasonPhase.planting) {
        await _schedule(
          _plantingId,
          status.plantFrom.subtract(const Duration(days: 14)),
          t.plantingTimeTitle,
          t.seasonPrepare(status.season.name.of(lang),
              DateFormat.MMMd(lang).format(status.plantFrom)),
          details,
        );
      }
    }
  }

  Future<void> _scheduleTreatments(
      AppLocalizations t, NotificationDetails details) async {
    final diseases = _diseases;
    if (diseases == null) return;
    final lang = _locale.languageCode;
    for (final plan in _plans.where((p) => p.active)) {
      final info = await diseases.byLabel(plan.label);
      final name = info?.name.of(lang) ?? plan.label;
      // One reminder per future day that still has steps to do.
      final days = {
        for (final s in plan.steps)
          if (!s.done && s.day > 0) s.day,
      }.toList()
        ..sort();
      for (final day in days) {
        await _schedule(
          _treatmentBase + plan.id * 20 + day.clamp(0, 19),
          plan.startedOn.add(Duration(days: day)),
          t.treatmentDayTitle(name),
          t.treatmentDayBody(day),
          details,
        );
      }
    }
  }
}
