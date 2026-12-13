import 'package:almusaer/core/format.dart';
import 'package:almusaer/services/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Pricing (مطابق لـ toUSD/toSYP في HTML)', () {
    test('بالدولار تبقى القيمة كما هي', () {
      const p = Pricing(15000);
      expect(p.toUsd(10, 'USD'), 10);
    });
    test('الليرة تُقسم على الصرف', () {
      const p = Pricing(15000);
      expect(p.toUsd(30000, 'SYP'), 2);
    });
    test('الصرف صفر يعطي صفراً للليرة', () {
      const p = Pricing(0);
      expect(p.toUsd(30000, 'SYP'), 0);
    });
    test('سعر المبيع = جملة + ربح بعملتيهما', () {
      const p = Pricing(15000);
      expect(p.saleUsd(10, 'USD', 15000, 'SYP'), 11);
      expect(p.saleUsd(30000, 'SYP', 1, 'USD'), 3);
    });
    test('toSyp', () {
      const p = Pricing(15000);
      expect(p.toSyp(2, 'USD'), 30000);
      expect(p.toSyp(500, 'SYP'), 500);
    });
  });

  group('format', () {
    test('fmt مثل toLocaleString en-US', () {
      expect(fmt(1250.5), '1,250.5');
      expect(fmt(1250.456), '1,250.46');
      expect(fmt(15000, 0), '15,000');
      expect(fmt(0), '0');
    });
    test('n مثل Number(v)||0', () {
      expect(n(''), 0);
      expect(n('abc'), 0);
      expect(n('12.5'), 12.5);
      expect(n('١٢٫٥'), 12.5);
      expect(n(null), 0);
    });
    test('plain بلا فواصل آلاف', () {
      expect(plain(1250.5), '1250.5');
      expect(plain(15000, 0), '15000');
    });
  });
}
