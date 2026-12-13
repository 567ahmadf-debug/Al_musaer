import 'dart:convert';
import 'dart:math' as math;
import '../core/format.dart';

class InvoiceItem {
  InvoiceItem({
    required this.productId,
    required this.name,
    required this.categoryId,
    required this.priceUsd,
    this.qty = 1,
    this.currency = 'USD',
  });

  final String productId;
  final String name;
  final String categoryId;
  double priceUsd;
  double qty;
  String currency; // عملة عرض سعر السطر: USD | SYP

  Map<String, Object?> toJson() => {
        'productId': productId,
        'name': name,
        'categoryId': categoryId,
        'priceUsd': priceUsd,
        'qty': qty,
        'currency': currency,
      };

  factory InvoiceItem.fromJson(Map<String, dynamic> j) => InvoiceItem(
        productId: (j['productId'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        categoryId: (j['categoryId'] ?? '').toString(),
        priceUsd: n(j['priceUsd']),
        qty: math.max(1.0, n(j['qty'])),
        currency: j['currency'] == 'SYP' ? 'SYP' : 'USD',
      );
}

/// مسودة الفاتورة الحالية (تُحفظ تلقائياً كما في HTML)
class InvoiceDraft {
  InvoiceDraft({required this.date});

  String customer = '';
  String date;
  String currency = 'USD'; // عملة الإجمالي في فاتورة البيع
  List<InvoiceItem> sale = [];
  List<InvoiceItem> shortage = [];

  String toJsonString() => jsonEncode({
        'customer': customer,
        'date': date,
        'currency': currency,
        'sale': sale.map((e) => e.toJson()).toList(),
        'shortage': shortage.map((e) => e.toJson()).toList(),
      });

  static InvoiceDraft? tryParse(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      final j = jsonDecode(s) as Map<String, dynamic>;
      final d = InvoiceDraft(date: (j['date'] ?? '').toString());
      d.customer = (j['customer'] ?? '').toString();
      d.currency = j['currency'] == 'SYP' ? 'SYP' : 'USD';
      d.sale = ((j['sale'] ?? []) as List).map((e) => InvoiceItem.fromJson(e as Map<String, dynamic>)).toList();
      d.shortage =
          ((j['shortage'] ?? []) as List).map((e) => InvoiceItem.fromJson(e as Map<String, dynamic>)).toList();
      return d;
    } catch (_) {
      return null;
    }
  }
}
