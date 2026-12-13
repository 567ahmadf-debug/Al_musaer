import '../core/format.dart';
import '../models/invoice.dart';

class ReceiptLine {
  const ReceiptLine.header(this.a)
      : isHeader = true,
        b = '',
        ltr = false;
  const ReceiptLine.row(this.a, this.b, {this.ltr = false}) : isHeader = false;
  final bool isHeader;
  final String a;
  final String b;
  final bool ltr; // اتجاه نص b (للمبالغ)
}

class ReceiptData {
  const ReceiptData({
    required this.isSale,
    required this.title,
    required this.subtitles,
    required this.partyLabel,
    required this.party,
    required this.lines,
    required this.footTitle,
    required this.footText,
    this.totalLabel,
    this.totalValue,
  });
  final bool isSale;
  final String title;
  final List<String> subtitles;
  final String partyLabel;
  final String party;
  final List<ReceiptLine> lines;
  final String? totalLabel;
  final String? totalValue;
  final String footTitle;
  final String footText;
}

const String kPurchaseLine = 'لشراء التطبيق أو التواصل: 0953384408';

/// يبني محتوى الفاتورة بالنص نفسه الموجود في invoiceMarkup() في HTML
ReceiptData buildReceipt({
  required bool isSale,
  required InvoiceDraft draft,
  required double rate,
  required String shopName,
  required String Function(String categoryId) categoryNameOf,
}) {
  final date = draft.date.isEmpty ? todayStr() : draft.date;
  final party = draft.customer.isEmpty ? '—' : draft.customer;
  final items = isSale ? draft.sale : draft.shortage;

  if (!isSale) {
    // تجميع حسب التصنيف بترتيب أول ظهور
    final groups = <String, List<InvoiceItem>>{};
    for (final it in items) {
      final cat = categoryNameOf(it.categoryId);
      groups.putIfAbsent(cat.isEmpty ? 'بدون تصنيف' : cat, () => []).add(it);
    }
    final lines = <ReceiptLine>[];
    groups.forEach((cat, list) {
      lines.add(ReceiptLine.header('قسم $cat'));
      for (final it in list) {
        lines.add(ReceiptLine.row(it.name, 'الكمية: ${qtyStr(it.qty)}'));
      }
    });
    return ReceiptData(
      isSale: false,
      title: 'قائمة نواقص المحل',
      subtitles: ['${shopName.isEmpty ? 'المسعّر' : shopName} • $date', 'المطلوب شراؤه للمحل'],
      partyLabel: 'المورد / المحل:',
      party: party,
      lines: lines,
      footTitle: 'تم إعداد القائمة بواسطة تطبيق المسعّر',
      footText: kPurchaseLine,
    );
  }

  final cur = draft.currency;
  String amount(double usd) => cur == 'USD' ? '\$${fmt(usd)}' : '${fmt(usd * rate, 0)} ل.س';
  final total = items.fold<double>(0, (s, i) => s + i.priceUsd * i.qty);
  return ReceiptData(
    isSale: true,
    title: shopName.isEmpty ? 'فاتورة بيع' : shopName,
    subtitles: ['فاتورة بيع • $date'],
    partyLabel: 'الزبون:',
    party: party,
    lines: [
      for (final it in items) ReceiptLine.row('${it.name} × ${qtyStr(it.qty)}', amount(it.priceUsd * it.qty), ltr: true),
    ],
    totalLabel: 'الإجمالي',
    totalValue: amount(total),
    footTitle: 'تطبيق المسعّر',
    footText: kPurchaseLine,
  );
}

/// تقسيم الأسطر على صفحات PDF دون قطع سطر، ودون ترك عنوان قسم وحيداً في آخر صفحة
List<List<ReceiptLine>> paginate(List<ReceiptLine> lines, {int first = 13, int rest = 18}) {
  final pages = <List<ReceiptLine>>[];
  var cur = <ReceiptLine>[];
  var cap = first;
  for (final l in lines) {
    if (cur.length >= cap) {
      if (cur.isNotEmpty && cur.last.isHeader) {
        final h = cur.removeLast();
        pages.add(cur);
        cur = [h];
      } else {
        pages.add(cur);
        cur = [];
      }
      cap = rest;
    }
    cur.add(l);
  }
  pages.add(cur);
  return pages;
}
