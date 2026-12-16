import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/weight_entry.dart';
import '../models/workout_log.dart';

/// Yerel SQLite veri tabanı. Şema sürümü `onUpgrade` ile ileride genişletilebilir;
/// uygulama güncellemelerinde veri silinmez.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const int schemaVersion = 1;
  Database? _db;

  Future<Database> get database async {
    return _db ??= await _open();
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'spor_hayat.db');
    return openDatabase(
      path,
      version: schemaVersion,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE kv (k TEXT PRIMARY KEY, v TEXT NOT NULL)');
        await db.execute('''CREATE TABLE weight_entries (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT NOT NULL,
          kg REAL NOT NULL)''');
        await db.execute('''CREATE TABLE workout_logs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT NOT NULL,
          type TEXT NOT NULL,
          status TEXT NOT NULL,
          progress_index INTEGER NOT NULL DEFAULT 0,
          title TEXT NOT NULL DEFAULT '',
          planned_sec INTEGER NOT NULL DEFAULT 0,
          run_sec INTEGER NOT NULL DEFAULT 0,
          walk_sec INTEGER NOT NULL DEFAULT 0,
          total_sec INTEGER NOT NULL DEFAULT 0,
          difficulty INTEGER NOT NULL DEFAULT 0,
          pain INTEGER NOT NULL DEFAULT 0,
          energy_after INTEGER NOT NULL DEFAULT 0,
          pre_feeling INTEGER NOT NULL DEFAULT 0,
          pre_energy INTEGER NOT NULL DEFAULT 0,
          pre_pain INTEGER NOT NULL DEFAULT 0,
          note TEXT NOT NULL DEFAULT '',
          replaces_run INTEGER NOT NULL DEFAULT 0,
          mode TEXT NOT NULL DEFAULT 'normal',
          adjust_note TEXT NOT NULL DEFAULT '',
          created_at INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('CREATE INDEX idx_logs_date ON workout_logs(date)');
      },
      onUpgrade: (db, oldV, newV) async {
        // Gelecek şema değişiklikleri buraya eklenir (veri korunarak).
      },
    );
  }

  Future<Map<String, dynamic>?> getJson(String key) async {
    final db = await database;
    final rows = await db.query('kv', where: 'k = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    try {
      final v = jsonDecode(rows.first['v'] as String);
      return v is Map ? Map<String, dynamic>.from(v) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> setJson(String key, Map<String, dynamic> value) async {
    final db = await database;
    await db.insert('kv', {'k': key, 'v': jsonEncode(value)},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteKey(String key) async {
    final db = await database;
    await db.delete('kv', where: 'k = ?', whereArgs: [key]);
  }

  Future<List<WeightEntry>> loadWeights() async {
    final db = await database;
    final rows = await db.query('weight_entries', orderBy: 'date ASC, id ASC');
    return rows.map((r) => WeightEntry.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  /// Aynı güne ait kayıt güncellenir; farklı günlerin kayıtları asla silinmez.
  Future<void> upsertWeight(String date, double kg) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('weight_entries', where: 'date = ?', whereArgs: [date]);
      await txn.insert('weight_entries', {'date': date, 'kg': kg});
    });
  }

  Future<List<WorkoutLog>> loadLogs() async {
    final db = await database;
    final rows = await db.query('workout_logs', orderBy: 'date DESC, created_at DESC');
    return rows.map((r) => WorkoutLog.fromMap(Map<String, dynamic>.from(r))).toList();
  }

  Future<int> insertLog(WorkoutLog log) async {
    final db = await database;
    final m = log.toMap();
    m.remove('id');
    return db.insert('workout_logs', m);
  }

  Future<void> replaceAll({
    required Map<String, Map<String, dynamic>> kv,
    required List<WeightEntry> weights,
    required List<WorkoutLog> logs,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('workout_logs');
      await txn.delete('weight_entries');
      await txn.delete('kv');
      for (final e in kv.entries) {
        await txn.insert('kv', {'k': e.key, 'v': jsonEncode(e.value)});
      }
      for (final w in weights) {
        await txn.insert('weight_entries', {'date': w.date, 'kg': w.kg});
      }
      for (final l in logs) {
        final m = l.toMap();
        m.remove('id');
        await txn.insert('workout_logs', m);
      }
    });
  }
}
