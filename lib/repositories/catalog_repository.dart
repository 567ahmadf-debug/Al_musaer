import 'package:sqflite/sqflite.dart';
import '../core/app_exception.dart';
import '../core/format.dart';
import '../database/app_database.dart';
import '../licensing/license_guard.dart';
import '../models/category.dart';
import '../models/product.dart';

class CatalogRepository {
  CatalogRepository(this._db, this._guard);
  final AppDatabase _db;
  final LicenseGuard _guard;

  Future<List<ProductCategory>> categories() async {
    await _guard.require();
    final rows = await _db.db.query('categories', orderBy: 'rowid ASC');
    return rows.map(ProductCategory.fromMap).toList();
  }

  /// الأحدث أولاً (مثل unshift في HTML)
  Future<List<Product>> products() async {
    await _guard.require();
    final rows = await _db.db.query('products', orderBy: 'seq DESC');
    return rows.map(Product.fromMap).toList();
  }

  /// يحفظ المادة (جديدة أو تعديل) وينشئ التصنيف إن لم يوجد (دون تكرار)
  Future<void> saveProduct(Product p, String categoryName) async {
    await _guard.require();
    await _db.db.transaction((txn) async {
      var catId = '';
      final name = categoryName.trim();
      if (name.isNotEmpty) {
        final cats = await txn.query('categories');
        final found = cats.where((c) => (c['name'] as String).toLowerCase() == name.toLowerCase());
        if (found.isNotEmpty) {
          catId = found.first['id'] as String;
        } else {
          catId = uid();
          await txn.insert('categories', {'id': catId, 'name': name});
        }
      }
      final existing = await txn.query('products', columns: ['seq'], where: 'id = ?', whereArgs: [p.id]);
      int seq;
      if (existing.isNotEmpty) {
        seq = (existing.first['seq'] as num).toInt();
      } else {
        final r = await txn.rawQuery('SELECT COALESCE(MAX(seq),0)+1 AS s FROM products');
        seq = (r.first['s'] as num).toInt();
      }
      await txn.insert('products', p.copyWith(categoryId: catId, seq: seq).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  /// يحذف المادة ويرجع اسم ملف صورتها (إن وجد) لحذفه
  Future<String?> deleteProduct(String id) async {
    await _guard.require();
    final rows = await _db.db.query('products', columns: ['image_file'], where: 'id = ?', whereArgs: [id]);
    await _db.db.delete('products', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final img = rows.first['image_file'] as String?;
    return (img == null || img.isEmpty) ? null : img;
  }

  Future<void> addCategory(String name) async {
    await _guard.require();
    final nm = name.trim();
    if (nm.isEmpty) throw AppException('اكتب اسم الصنف');
    final cats = await _db.db.query('categories');
    if (cats.any((c) => (c['name'] as String).toLowerCase() == nm.toLowerCase())) {
      throw AppException('هذا الصنف موجود مسبقاً');
    }
    await _db.db.insert('categories', {'id': uid(), 'name': nm});
  }

  /// حذف التصنيف: تبقى المواد دون صنف
  Future<void> removeCategory(String id) async {
    await _guard.require();
    await _db.db.transaction((txn) async {
      await txn.update('products', {'category_id': ''}, where: 'category_id = ?', whereArgs: [id]);
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
  }
}
