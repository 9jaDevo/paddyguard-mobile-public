import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/disease_info.dart';
import '../models/treatment_plan.dart';
import '../services/reminder_service.dart';
import 'disease_repository.dart';

/// Treatment plans and their checklists, kept on the phone (works offline).
/// Every change rebuilds the treatment-day reminders.
class TreatmentRepository extends ChangeNotifier {
  static const _dbName = 'treatment.db';

  /// Day offsets of the follow-up steps.
  static const chemicalDay = 1;
  static const recheckDay = 7;
  static const finalDay = 14;

  final DiseaseRepository _diseases;
  final ReminderService _reminders;

  TreatmentRepository(this._diseases, this._reminders);

  Database? _db;
  List<TreatmentPlan>? _plans;

  Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final db = await openDatabase(
      p.join(await getDatabasesPath(), _dbName),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE plans (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            check_id INTEGER NOT NULL,
            label TEXT NOT NULL,
            started_on INTEGER NOT NULL,
            ended_at INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE steps (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            plan_id INTEGER NOT NULL REFERENCES plans(id),
            day INTEGER NOT NULL,
            kind TEXT NOT NULL,
            idx INTEGER NOT NULL,
            done INTEGER NOT NULL DEFAULT 0,
            done_at INTEGER
          )
        ''');
      },
    );
    _db = db;
    return db;
  }

  /// All plans, newest first (cached).
  Future<List<TreatmentPlan>> all() async => _plans ??= await _load();

  Future<List<TreatmentPlan>> active() async =>
      (await all()).where((p) => p.active).toList();

  Future<TreatmentPlan?> forCheck(int checkId) async =>
      (await all()).where((p) => p.checkId == checkId).firstOrNull;

  Future<TreatmentPlan?> byId(int id) async =>
      (await all()).where((p) => p.id == id).firstOrNull;

  Future<List<TreatmentPlan>> _load() async {
    final db = await _open();
    final plans = await db.query('plans', orderBy: 'started_on DESC, id DESC');
    final steps = await db.query('steps', orderBy: 'day, id');
    return [
      for (final m in plans)
        TreatmentPlan(
          id: m['id'] as int,
          checkId: m['check_id'] as int,
          label: m['label'] as String,
          startedOn:
              DateTime.fromMillisecondsSinceEpoch(m['started_on'] as int),
          endedAt: m['ended_at'] == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(m['ended_at'] as int),
          steps: [
            for (final s in steps)
              if (s['plan_id'] == m['id']) TreatmentStep.fromMap(s),
          ],
        ),
    ];
  }

  /// Creates the checklist for a diagnosis:
  /// day 0 the "what to do now" steps, day 1 chemical control (only if the
  /// advice has one), day 7 a re-check, day 14 a final check.
  Future<TreatmentPlan> start(
      {required int checkId, required DiseaseInfo info}) async {
    final existing = await forCheck(checkId);
    if (existing != null) return existing;

    final db = await _open();
    final today = DateUtils.dateOnly(DateTime.now());
    final planId = await db.insert('plans', {
      'check_id': checkId,
      'label': info.id,
      'started_on': today.millisecondsSinceEpoch,
    });
    final batch = db.batch();
    void step(int day, StepKind kind, int idx) => batch.insert('steps', {
          'plan_id': planId,
          'day': day,
          'kind': kind.name,
          'idx': idx,
        });
    final todo = info.treatment.of('en');
    for (var i = 0; i < todo.length; i++) {
      step(0, StepKind.todo, i);
    }
    if (info.chemical.of('en').isNotEmpty) {
      step(chemicalDay, StepKind.chemical, 0);
    }
    step(recheckDay, StepKind.recheck, 0);
    step(finalDay, StepKind.finalCheck, 0);
    await batch.commit(noResult: true);

    await _changed();
    await _reminders.requestPermission();
    return (await byId(planId))!;
  }

  Future<void> setDone(TreatmentStep step, bool done) async {
    final db = await _open();
    await db.update(
      'steps',
      {
        'done': done ? 1 : 0,
        'done_at': done ? DateTime.now().millisecondsSinceEpoch : null,
      },
      where: 'id = ?',
      whereArgs: [step.id],
    );
    await _changed();
  }

  /// Marks the plan finished (or stopped); its reminders are removed.
  Future<void> end(TreatmentPlan plan) async {
    final db = await _open();
    await db.update(
      'plans',
      {'ended_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [plan.id],
    );
    await _changed();
  }

  /// Re-reads the data and rebuilds reminders (also called at app start).
  Future<void> refreshReminders() async =>
      _reminders.updatePlans(await active(), diseases: _diseases);

  Future<void> _changed() async {
    _plans = null;
    notifyListeners();
    await refreshReminders();
  }
}
