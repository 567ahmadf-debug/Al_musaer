import 'dart:io';
import 'package:sqflite/sqflite.dart';
import '../core/app_exception.dart';
import 'toast.dart';

/// ينفّذ عملية ويحوّل الأخطاء (ترخيص/تخزين/ملفات) إلى رسالة عربية واضحة
Future<bool> runGuarded(Future<void> Function() f) async {
  try {
    await f();
    return true;
  } on AppException catch (e) {
    toast(e.message);
  } on FileSystemException {
    toast('تعذر الوصول إلى الملفات. تأكد من وجود مساحة كافية في الهاتف');
  } on DatabaseException {
    toast('تعذر حفظ البيانات في قاعدة البيانات');
  } catch (e) {
    toast('حدث خطأ غير متوقع: $e');
  }
  return false;
}
