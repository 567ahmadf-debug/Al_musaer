import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../licensing/license_guard.dart';

class SettingsRepository {
  SettingsRepository(this._db, this._guard);
  final AppDatabase _db;
  final LicenseGuard _guard;

  Future<String?> get(String key) async {
    await _guard.require();
    final r = await _db.db.query('settings', where: 'k = ?', whereArgs: [key]);
    return r.isEmpty ? null : r.first['v'] as String;
  }

  Future<void> set(String key, String value) async {
    await _guard.require();
    await _db.db.insert('settings', {'k': key, 'v': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
