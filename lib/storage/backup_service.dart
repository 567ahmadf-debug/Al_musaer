import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:sqflite/sqflite.dart';
import '../core/app_exception.dart';
import '../database/app_database.dart';
import 'image_store.dart';

/// نسخة احتياطية كاملة: ملف zip فيه قاعدة البيانات + الصور + meta.json
/// (لا تحتوي الترخيص عمداً، فالترخيص مرتبط بالجهاز وليس بالبيانات)
class BackupService {
  BackupService(this._database, this._images);
  final AppDatabase _database;
  final ImageStore _images;

  Future<Uint8List> create() async {
    final dbPath = await _database.path;
    await _database.close();
    List<int> dbBytes;
    try {
      dbBytes = await File(dbPath).readAsBytes();
    } finally {
      await _database.open();
    }

    final archive = Archive();
    final metaBytes = utf8.encode(jsonEncode({
      'app': 'almusaer',
      'schema': AppDatabase.schemaVersion,
      'createdAt': DateTime.now().toIso8601String(),
    }));
    archive.addFile(ArchiveFile('meta.json', metaBytes.length, metaBytes));
    archive.addFile(ArchiveFile(AppDatabase.fileName, dbBytes.length, dbBytes));

    final dir = Directory(_images.dirPath);
    if (await dir.exists()) {
      await for (final e in dir.list()) {
        if (e is File) {
          final bytes = await e.readAsBytes();
          final name = e.uri.pathSegments.last;
          archive.addFile(ArchiveFile('images/$name', bytes.length, bytes));
        }
      }
    }
    final out = ZipEncoder().encode(archive);
    if (out == null) throw AppException('تعذر إنشاء ملف النسخة الاحتياطية');
    return Uint8List.fromList(out);
  }

  Future<void> restore(Uint8List zipBytes) async {
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes);
    } catch (_) {
      throw AppException('الملف المختار ليس نسخة احتياطية صالحة');
    }

    List<int>? dbBytes;
    Map<String, dynamic>? meta;
    final images = <String, List<int>>{};
    final nameOk = RegExp(r'^[A-Za-z0-9._-]{1,100}$');
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final content = f.content as List<int>;
      if (f.name == AppDatabase.fileName) {
        dbBytes = content;
      } else if (f.name == 'meta.json') {
        try {
          meta = jsonDecode(utf8.decode(content)) as Map<String, dynamic>;
        } catch (_) {}
      } else if (f.name.startsWith('images/')) {
        final nm = f.name.substring(7);
        if (nameOk.hasMatch(nm)) images[nm] = content;
      }
    }
    if (dbBytes == null || meta == null || meta['app'] != 'almusaer') {
      throw AppException('الملف المختار ليس نسخة احتياطية من المسعّر');
    }
    final schema = meta['schema'];
    if (schema is! int || schema > AppDatabase.schemaVersion) {
      throw AppException('هذه النسخة أحدث من إصدار التطبيق الحالي، حدّث التطبيق أولاً');
    }

    final dbPath = await _database.path;
    final tmp = '$dbPath.restore_tmp';
    final bak = '$dbPath.bak';
    final imgDir = Directory(_images.dirPath);
    final imgOld = Directory('${_images.dirPath}_old');

    // 1) تحقق من سلامة قاعدة النسخة قبل لمس بيانات المستخدم
    await File(tmp).writeAsBytes(dbBytes, flush: true);
    try {
      final test = await openDatabase(tmp, readOnly: true);
      try {
        final names = (await test.rawQuery("SELECT name FROM sqlite_master WHERE type='table'"))
            .map((r) => r['name'] as String)
            .toSet();
        if (!names.containsAll({'categories', 'products', 'settings'})) throw AppException('قاعدة النسخة ناقصة');
        final ic = await test.rawQuery('PRAGMA integrity_check');
        if (ic.isEmpty || ic.first.values.first != 'ok') throw AppException('قاعدة النسخة تالفة');
      } finally {
        await test.close();
      }
    } on AppException {
      await _quietDelete(tmp);
      rethrow;
    } catch (_) {
      await _quietDelete(tmp);
      throw AppException('قاعدة بيانات النسخة غير صالحة');
    }

    // 2) استبدال البيانات مع إمكانية التراجع
    await _database.close();
    try {
      if (await File(dbPath).exists()) await File(dbPath).copy(bak);
      if (await imgOld.exists()) await imgOld.delete(recursive: true);
      if (await imgDir.exists()) await imgDir.rename(imgOld.path);
      await imgDir.create(recursive: true);
      for (final e in images.entries) {
        await File('${imgDir.path}/${e.key}').writeAsBytes(e.value, flush: true);
      }
      for (final s in ['-journal', '-wal', '-shm']) {
        await _quietDelete('$dbPath$s');
      }
      await File(tmp).copy(dbPath);
      await _database.open();
      await _database.db.rawQuery('SELECT COUNT(*) FROM products');
    } catch (_) {
      try {
        await _database.close();
      } catch (_) {}
      if (await File(bak).exists()) await File(bak).copy(dbPath);
      if (await imgDir.exists()) await imgDir.delete(recursive: true);
      if (await imgOld.exists()) await imgOld.rename(imgDir.path);
      await _database.open();
      throw AppException('فشلت استعادة النسخة، وتم الإبقاء على بياناتك الحالية');
    } finally {
      await _quietDelete(tmp);
      await _quietDelete(bak);
      try {
        if (await imgOld.exists()) await imgOld.delete(recursive: true);
      } catch (_) {}
    }
  }

  Future<void> _quietDelete(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
