import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/check_record.dart';

/// Past leaf checks, kept on the phone (works offline).
/// Each photo is copied into the app's own folder so it survives
/// the camera's temporary files being cleaned up.
class HistoryRepository extends ChangeNotifier {
  static const _dbName = 'history.db';
  static const _maxRows = 100;

  Database? _db;
  Future<List<CheckRecord>>? _all;

  Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final db = await openDatabase(
      p.join(await getDatabasesPath(), _dbName),
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE checks (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          label TEXT NOT NULL,
          confidence REAL NOT NULL,
          image_path TEXT NOT NULL,
          healthy INTEGER NOT NULL,
          created_at INTEGER NOT NULL
        )
      '''),
    );
    _db = db;
    return db;
  }

  /// Newest first. Cached until a new check is added.
  Future<List<CheckRecord>> all() => _all ??= _load();

  Future<List<CheckRecord>> _load() async {
    final db = await _open();
    final rows =
        await db.query('checks', orderBy: 'created_at DESC', limit: _maxRows);
    return rows.map(CheckRecord.fromMap).toList();
  }

  Future<CheckRecord> add({
    required String label,
    required double confidence,
    required String sourceImagePath,
    required bool healthy,
  }) async {
    final db = await _open();
    final now = DateTime.now();

    final dir = Directory(p.join(await getDatabasesPath(), 'photos'));
    await dir.create(recursive: true);
    final ext = p.extension(sourceImagePath).isEmpty
        ? '.jpg'
        : p.extension(sourceImagePath);
    final dest = p.join(dir.path, 'leaf_${now.millisecondsSinceEpoch}$ext');
    await File(sourceImagePath).copy(dest);

    final id = await db.insert('checks', {
      'label': label,
      'confidence': confidence,
      'image_path': dest,
      'healthy': healthy ? 1 : 0,
      'created_at': now.millisecondsSinceEpoch,
    });

    _all = null;
    notifyListeners();

    return CheckRecord(
      id: id,
      label: label,
      confidence: confidence,
      imagePath: dest,
      isHealthy: healthy,
      createdAt: now,
    );
  }

  /// Deletes every saved check and its photo from the phone.
  Future<void> deleteAll() async {
    final db = await _open();
    await db.delete('checks');
    final dir = Directory(p.join(await getDatabasesPath(), 'photos'));
    if (await dir.exists()) await dir.delete(recursive: true);
    _all = null;
    notifyListeners();
  }
}
