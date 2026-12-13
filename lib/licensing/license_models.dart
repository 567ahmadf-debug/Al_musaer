import '../core/app_exception.dart';

enum LicenseFailure { missing, malformed, unconfigured, badSignature, wrongProduct, notActive, wrongDevice, keystore }

class LicenseException extends AppException {
  LicenseException(this.failure, [String? detail]) : super(_msg(failure, detail));
  final LicenseFailure failure;

  static String _msg(LicenseFailure f, String? d) {
    switch (f) {
      case LicenseFailure.missing:
        return 'التطبيق غير مفعّل';
      case LicenseFailure.malformed:
        return 'رمز الترخيص غير صحيح، تأكد من نسخه كاملاً';
      case LicenseFailure.unconfigured:
        return 'نسخة غير مهيأة: مفتاح المُصدِر غير مضبوط';
      case LicenseFailure.badSignature:
        return 'رمز الترخيص غير صالح (التوقيع لا يطابق)';
      case LicenseFailure.wrongProduct:
        return 'هذا الترخيص لمنتج آخر';
      case LicenseFailure.notActive:
        return 'هذا الترخيص غير فعّال';
      case LicenseFailure.wrongDevice:
        return 'هذا الترخيص مخصص لهاتف آخر. تواصل مع المطوّر لإصدار ترخيص لهذا الهاتف';
      case LicenseFailure.keystore:
        return 'تعذر الوصول إلى مخزن المفاتيح الآمن في الهاتف${d == null ? '' : ' ($d)'}';
    }
  }
}

class LicensePayload {
  const LicensePayload({
    required this.version,
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.devicePublicKey,
    required this.product,
    required this.issuedAt,
    required this.status,
    required this.installId,
  });

  final int version;
  final String id; // رقم الترخيص الفريد
  final String customerId; // معرف الزبون/النسخة
  final String customerName;
  final String devicePublicKey; // المفتاح العام للجهاز (Base64 DER)
  final String product;
  final String issuedAt;
  final String status;
  final String installId;

  factory LicensePayload.fromJson(Map<String, dynamic> j) {
    String s(String k, {bool required = true}) {
      final v = j[k];
      if (v is String && v.isNotEmpty) return v;
      if (required) throw LicenseException(LicenseFailure.malformed);
      return '';
    }

    final v = j['v'];
    if (v is! int) throw LicenseException(LicenseFailure.malformed);
    return LicensePayload(
      version: v,
      id: s('id'),
      customerId: s('cid'),
      customerName: s('cname', required: false),
      devicePublicKey: s('dpk'),
      product: s('prod'),
      issuedAt: s('iat'),
      status: s('status'),
      installId: s('iid', required: false),
    );
  }
}
