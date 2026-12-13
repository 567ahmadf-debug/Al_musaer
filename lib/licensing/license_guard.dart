import 'license_models.dart';
import 'license_service.dart';

/// بوابة التحقق: تستدعيها المستودعات قبل أي قراءة/كتابة، فالتحقق جزء من منطق
/// التطبيق وليس مجرد شاشة. يُعاد التحقق كاملاً كل بضع دقائق وعند كل تشغيل.
class LicenseGuard {
  LicenseGuard(this._service, {Duration recheck = const Duration(minutes: 5)}) : _recheck = recheck;
  final LicenseService _service;
  final Duration _recheck;
  LicensePayload? _info;
  DateTime? _last;

  LicensePayload? get info => _info;

  void reset() {
    _info = null;
    _last = null;
  }

  Future<LicensePayload> require() async {
    final now = DateTime.now();
    final i = _info;
    final l = _last;
    if (i != null && l != null && now.difference(l) < _recheck) return i;
    try {
      final fresh = await _service.checkInstalled();
      _info = fresh;
      _last = now;
      return fresh;
    } on LicenseException {
      reset();
      rethrow;
    }
  }
}
