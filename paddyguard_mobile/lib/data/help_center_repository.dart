import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/help_center.dart';

/// Local SQLite database of help centres, seeded from
/// assets/data/help_centers.json on first launch.
///
/// To publish corrected data: edit the JSON and increase [_dbVersion].
/// The table is then rebuilt from the JSON on the next launch.
class HelpCenterRepository {
  static const _dbName = 'paddyguard.db';
  static const _dbVersion = 2; // 2: real Anuradhapura list (30 places)
  static const _seedAsset = 'assets/data/help_centers.json';

  Database? _db;

  Future<Database> _open() async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, _) async {
        await _createTable(db);
        await _seed(db);
      },
      onUpgrade: (db, _, _) async {
        await db.execute('DROP TABLE IF EXISTS help_centers');
        await _createTable(db);
        await _seed(db);
      },
    );
    return _db!;
  }

  Future<void> _createTable(Database db) => db.execute('''
    CREATE TABLE help_centers (
      id INTEGER PRIMARY KEY,
      type TEXT NOT NULL,
      name_en TEXT NOT NULL,
      name_si TEXT,
      name_ta TEXT,
      address TEXT,
      phone TEXT,
      code TEXT,
      latitude REAL,
      longitude REAL,
      approx_location INTEGER NOT NULL DEFAULT 1,
      verified INTEGER NOT NULL DEFAULT 0
    )
  ''');

  Future<void> _seed(Database db) async {
    final raw = await rootBundle.loadString(_seedAsset);
    final rows = (jsonDecode(raw) as Map<String, dynamic>)['centers'] as List;
    final batch = db.batch();
    for (final r in rows.cast<Map<String, dynamic>>()) {
      batch.insert('help_centers', {
        'id': r['id'],
        'type': r['type'],
        'name_en': r['name_en'],
        'name_si': r['name_si'],
        'name_ta': r['name_ta'],
        'address': r['address'],
        'phone': r['phone'],
        'code': r['code'],
        'latitude': r['latitude'],
        'longitude': r['longitude'],
        'approx_location': (r['approx_location'] as bool? ?? true) ? 1 : 0,
        'verified': (r['verified'] as bool? ?? false) ? 1 : 0,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<List<HelpCenter>> all() async {
    final db = await _open();
    final rows = await db.query('help_centers', orderBy: 'type, name_en');
    return rows.map(HelpCenter.fromMap).toList();
  }
}
