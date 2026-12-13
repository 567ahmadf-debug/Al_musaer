import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../../core/app_exception.dart';
import '../../core/format.dart';
import '../../database/app_database.dart';
import '../../licensing/license_guard.dart';
import '../../licensing/license_models.dart';
import '../../licensing/license_service.dart';
import '../../models/category.dart';
import '../../models/invoice.dart';
import '../../models/product.dart';
import '../../repositories/catalog_repository.dart';
import '../../repositories/settings_repository.dart';
import '../../services/pricing.dart';
import '../../storage/backup_service.dart';
import '../../storage/image_store.dart';

class AppState extends ChangeNotifier {
  final AppDatabase database = AppDatabase();
  final ImageStore images = ImageStore();
  final LicenseService licenseService = LicenseService();
  late final LicenseGuard guard = LicenseGuard(licenseService);
  late final CatalogRepository catalog = CatalogRepository(database, guard);
  late final SettingsRepository settings = SettingsRepository(database, guard);
  late final BackupService backup = BackupService(database, images);

  bool ready = false;
  String? startupError;
  bool licensed = false;
  String? licenseMessage;
  LicensePayload? license;

  List<ProductCategory> categories = [];
  List<Product> products = [];
  double rate = 0;
  String shopName = '';
  String activeCategory = 'all';
  String search = '';
  String invoiceType = 'sale'; // sale | shortage
  InvoiceDraft draft = InvoiceDraft(date: todayStr());

  // ------------------------------------------------------------ تشغيل
  Future<void> init() async {
    ready = false;
    startupError = null;
    notifyListeners();
    try {
      await images.init();
      await database.open();
      await _verifyLicense();
      if (licensed) await _loadAll();
    } catch (e) {
      startupError = e is AppException ? e.message : 'تعذر تشغيل التطبيق: $e';
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _verifyLicense() async {
    try {
      license = await guard.require();
      licensed = true;
      licenseMessage = null;
    } on LicenseException catch (e) {
      licensed = false;
      license = null;
      licenseMessage = e.failure == LicenseFailure.missing ? null : e.message;
    }
  }

  Future<void> _loadAll() async {
    categories = await catalog.categories();
    products = await catalog.products();
    rate = n(await settings.get('rate'));
    shopName = await settings.get('shop_name') ?? '';
    final d = InvoiceDraft.tryParse(await settings.get('draft')) ?? InvoiceDraft(date: todayStr());
    if (d.date.isEmpty) d.date = todayStr();
    draft = d;
    invoiceType = 'sale';
  }

  Future<String> requestCode() => licenseService.buildRequestCode();

  /// يرجع null عند النجاح، أو رسالة الخطأ
  Future<String?> activate(String code) async {
    try {
      license = await licenseService.activate(code);
      guard.reset();
      await guard.require();
      licensed = true;
      licenseMessage = null;
      await _loadAll();
      notifyListeners();
      return null;
    } on LicenseException catch (e) {
      return e.message;
    } catch (e) {
      return 'تعذر التفعيل: $e';
    }
  }

  Future<T> _op<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on LicenseException catch (e) {
      licensed = false;
      license = null;
      licenseMessage = e.message;
      guard.reset();
      notifyListeners();
      rethrow;
    }
  }

  void _fire(Future<void> Function() f) {
    unawaited(_op(f).catchError((Object e) {
      if (kDebugMode) debugPrint('background op failed: $e');
    }));
  }

  void _persistDraft() => _fire(() => settings.set('draft', draft.toJsonString()));

  // ------------------------------------------------------------ مساعدات
  Pricing get pricing => Pricing(rate);
  List<InvoiceItem> get items => invoiceType == 'sale' ? draft.sale : draft.shortage;

  String categoryName(String id) {
    for (final c in categories) {
      if (c.id == id) return c.name;
    }
    return '';
  }

  int productCount(String categoryId) => products.where((p) => p.categoryId == categoryId).length;

  List<Product> get filteredProducts {
    final q = search.trim().toLowerCase();
    return products.where((p) {
      final inCat = activeCategory == 'all' || p.categoryId == activeCategory;
      if (!inCat) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) || categoryName(p.categoryId).toLowerCase().contains(q);
    }).toList();
  }

  // ------------------------------------------------------------ الإعدادات والصرف
  void setRate(double v) {
    rate = v;
    notifyListeners();
    _fire(() => settings.set('rate', v.toString()));
  }

  Future<void> saveShopName(String v) => _op(() async {
        shopName = v.trim();
        await settings.set('shop_name', shopName);
        notifyListeners();
      });

  void setCategory(String id) {
    activeCategory = id;
    notifyListeners();
  }

  void setSearch(String q) {
    search = q;
    notifyListeners();
  }

  // ------------------------------------------------------------ المواد
  Future<void> saveProduct({
    String? editingId,
    required String name,
    required String categoryName,
    required double wholesale,
    required String wholesaleCur,
    required double profit,
    required String profitCur,
    String? newImagePath,
    bool removeImage = false,
  }) =>
      _op(() async {
        Product? old;
        for (final p in products) {
          if (p.id == editingId) old = p;
        }
        String? imageFile = old?.imageFile;
        String? importedNow;
        if (newImagePath != null) {
          importedNow = await images.import(newImagePath);
          imageFile = importedNow;
        } else if (removeImage) {
          imageFile = null;
        }
        final product = Product(
          id: editingId ?? uid(),
          name: name.trim(),
          categoryId: '',
          wholesaleValue: wholesale,
          wholesaleCurrency: wholesaleCur,
          profitValue: profit,
          profitCurrency: profitCur,
          saleUsd: pricing.saleUsd(wholesale, wholesaleCur, profit, profitCur),
          imageFile: imageFile,
        );
        try {
          await catalog.saveProduct(product, categoryName);
        } catch (_) {
          await images.delete(importedNow);
          rethrow;
        }
        if (old?.imageFile != null && old!.imageFile != imageFile) await images.delete(old.imageFile);
        categories = await catalog.categories();
        products = await catalog.products();
        notifyListeners();
      });

  Future<void> deleteProduct(String id) => _op(() async {
        final img = await catalog.deleteProduct(id);
        await images.delete(img);
        draft.sale.removeWhere((i) => i.productId == id);
        draft.shortage.removeWhere((i) => i.productId == id);
        _persistDraft();
        products = await catalog.products();
        notifyListeners();
      });

  Future<void> addCategory(String name) => _op(() async {
        await catalog.addCategory(name);
        categories = await catalog.categories();
        notifyListeners();
      });

  Future<void> removeCategory(String id) => _op(() async {
        await catalog.removeCategory(id);
        if (activeCategory == id) activeCategory = 'all';
        categories = await catalog.categories();
        products = await catalog.products();
        notifyListeners();
      });

  // ------------------------------------------------------------ الفاتورة
  void setInvoiceType(String t) {
    if (t == invoiceType) return;
    invoiceType = t;
    notifyListeners();
  }

  void setCustomer(String v) {
    draft.customer = v;
    _persistDraft();
  }

  void setDate(String v) {
    draft.date = v;
    _persistDraft();
    notifyListeners();
  }

  void setTotalCurrency(String c) {
    draft.currency = c;
    _persistDraft();
    notifyListeners();
  }

  void addPicked(List<String> ids) {
    for (final id in ids) {
      Product? p;
      for (final x in products) {
        if (x.id == id) p = x;
      }
      if (p == null) continue;
      InvoiceItem? old;
      for (final i in items) {
        if (i.productId == id) old = i;
      }
      if (old != null) {
        old.qty++;
      } else {
        items.add(InvoiceItem(
            productId: id, name: p.name, categoryId: p.categoryId, priceUsd: p.saleUsd, qty: 1, currency: 'USD'));
      }
    }
    _persistDraft();
    notifyListeners();
  }

  void changeQty(InvoiceItem it, String v) {
    it.qty = math.max(1.0, n(v));
    _persistDraft();
    notifyListeners();
  }

  /// يرجع false إذا كان السعر بالليرة والصرف غير مُدخل
  bool changePrice(InvoiceItem it, String v) {
    if (it.currency == 'USD') {
      it.priceUsd = n(v);
    } else {
      if (rate == 0) return false;
      it.priceUsd = n(v) / rate;
    }
    _persistDraft();
    notifyListeners();
    return true;
  }

  void itemCurrency(InvoiceItem it, String c) {
    it.currency = c;
    _persistDraft();
    notifyListeners();
  }

  void removeItem(InvoiceItem it) {
    items.remove(it);
    _persistDraft();
    notifyListeners();
  }

  /// فاتورة جديدة: كما في HTML تُفرَّغ قائمة النوع الحالي فقط
  void clearInvoice() {
    draft.customer = '';
    draft.date = todayStr();
    draft.currency = 'USD';
    items.clear();
    _persistDraft();
    notifyListeners();
  }

  // ------------------------------------------------------------ النسخ الاحتياطي
  Future<Uint8List> exportBackup() => _op(() async {
        await guard.require();
        return backup.create();
      });

  Future<void> restoreBackup(Uint8List bytes) => _op(() async {
        await guard.require();
        await backup.restore(bytes);
        await _loadAll();
        notifyListeners();
      });
}
