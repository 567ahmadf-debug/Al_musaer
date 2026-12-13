import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/format.dart';

/// صور المواد داخل مساحة التطبيق الخاصة (وليس مسارات مؤقتة)
class ImageStore {
  String _dirPath = '';
  String get dirPath => _dirPath;

  Future<void> init() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory(p.join(base.path, 'product_images'));
    if (!await d.exists()) await d.create(recursive: true);
    _dirPath = d.path;
  }

  String pathOf(String name) => p.join(_dirPath, name);

  /// ينسخ الصورة المختارة إلى مساحة التطبيق ويرجع اسم الملف المحفوظ
  Future<String> import(String srcPath) async {
    var ext = p.extension(srcPath).toLowerCase();
    if (!RegExp(r'^\.[a-z0-9]{1,5}$').hasMatch(ext)) ext = '.jpg';
    final name = '${uid()}$ext';
    await File(srcPath).copy(pathOf(name));
    return name;
  }

  Future<void> delete(String? name) async {
    if (name == null || name.isEmpty) return;
    try {
      final f = File(pathOf(name));
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
