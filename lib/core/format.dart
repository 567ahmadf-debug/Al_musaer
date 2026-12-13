import 'dart:math';
import 'package:intl/intl.dart';

final NumberFormat _f0 = NumberFormat('#,##0', 'en_US');
final NumberFormat _f2 = NumberFormat('#,##0.##', 'en_US');

/// يعادل fmt في HTML: toLocaleString('en-US', {maximumFractionDigits: d})
String fmt(num? v, [int d = 2]) {
  final x = (v ?? 0).toDouble();
  if (x.isNaN || x.isInfinite) return '0';
  final s = (d == 0 ? _f0 : _f2).format(x);
  return s == '-0' ? '0' : s;
}

/// يعادل n() في HTML: Number(v) || 0 (مع دعم الأرقام العربية الهندية)
double n(Object? v) {
  if (v == null) return 0;
  if (v is num) return v.isFinite ? v.toDouble() : 0;
  final s = v.toString().trim();
  if (s.isEmpty) return 0;
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = ar.indexOf(c);
    if (i >= 0) {
      b.write(i);
    } else if (c == '٫') {
      b.write('.');
    } else {
      b.write(c);
    }
  }
  final x = double.tryParse(b.toString());
  return (x == null || !x.isFinite) ? 0 : x;
}

/// رقم بسيط بلا فواصل آلاف (للعرض داخل حقول الإدخال)
String plain(double v, [int d = 2]) {
  if (!v.isFinite) return '';
  final r = double.parse(v.toStringAsFixed(d));
  return r == r.truncateToDouble() ? r.toInt().toString() : r.toString();
}

String money(double usd) => '\$${fmt(usd)}';

String sypText(double syp) => '${fmt(syp, 0)} ل.س';

String todayStr() => DateFormat('yyyy-MM-dd', 'en_US').format(DateTime.now());

String qtyStr(double q) => q == q.truncateToDouble() ? q.toInt().toString() : q.toString();

final Random _rnd = Random.secure();
String uid() =>
    DateTime.now().millisecondsSinceEpoch.toRadixString(36) + _rnd.nextInt(0x7fffffff).toRadixString(36);
