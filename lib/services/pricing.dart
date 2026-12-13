/// قواعد الحساب منقولة حرفياً من HTML (toUSD / toSYP / سعر المبيع)
class Pricing {
  const Pricing(this.rate);
  final double rate; // ل.س لكل 1$

  /// toUSD: عند الليرة: القيمة ÷ الصرف، وإذا كان الصرف 0 تكون النتيجة 0
  double toUsd(double value, String currency) =>
      currency == 'SYP' ? (rate != 0 ? value / rate : 0) : value;

  double toSyp(double value, String currency) => currency == 'USD' ? value * rate : value;

  /// سعر المبيع بالدولار = جملة + ربح (كل منهما بعملته)
  double saleUsd(double wholesale, String wholesaleCur, double profit, String profitCur) =>
      toUsd(wholesale, wholesaleCur) + toUsd(profit, profitCur);
}
