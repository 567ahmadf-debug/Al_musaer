import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static const String fileName = 'almusaer.db';
  static const int schemaVersion = 1;

  Database? _db;
  String? _path;

  Future<String> get path async {
    _path ??= p.join(await getDatabasesPath(), fileName);
    return _path!;
  }

  Database get db {
    final d = _db;
    if (d == null) throw StateError('قاعدة البيانات غير مفتوحة');
    return d;
  }

  bool get isOpen => _db != null;

  Future<void> open() async {
    if (_db != null) return;
    _db = await openDatabase(
      await path,
      version: schemaVersion,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE categories(id TEXT PRIMARY KEY, name TEXT NOT NULL)');
        await db.execute('''
CREATE TABLE products(
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  category_id TEXT NOT NULL DEFAULT '',
  wholesale_value REAL NOT NULL DEFAULT 0,
  wholesale_currency TEXT NOT NULL DEFAULT 'USD',
  profit_value REAL NOT NULL DEFAULT 0,
  profit_currency TEXT NOT NULL DEFAULT 'USD',
  sale_usd REAL NOT NULL DEFAULT 0,
  image_file TEXT NOT NULL DEFAULT '',
  seq INTEGER NOT NULL DEFAULT 0
)''');
        await db.execute('CREATE TABLE settings(k TEXT PRIMARY KEY, v TEXT NOT NULL)');
      },
    );
  }

  Future<void> close() async {
    final d = _db;
    _db = null;
    await d?.close();
  }
}
