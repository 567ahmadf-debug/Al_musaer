import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'license_models.dart';

/// واجهة مفتاح الجهاز (تُستبدل بنسخة وهمية في الاختبارات)
abstract class DeviceKeyApi {
  Future<String> publicKey();
  Future<String> sign(Uint8List data);
  Future<bool> verify(String publicKeyB64, Uint8List data, String signatureB64);
  Future<String> securityLevel();
}

/// التنفيذ الحقيقي: مفتاح EC داخل Android Keystore (انظر MainActivity.kt)
class PlatformDeviceKey implements DeviceKeyApi {
  static const MethodChannel _ch = MethodChannel('com.alfarran.almusaer/devicekey');

  Future<T> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      final r = await _ch.invokeMethod<T>(method, args);
      if (r == null) throw LicenseException(LicenseFailure.keystore);
      return r;
    } on PlatformException catch (e) {
      throw LicenseException(LicenseFailure.keystore, e.message);
    } on MissingPluginException {
      throw LicenseException(LicenseFailure.keystore, 'غير مدعوم على هذا النظام');
    }
  }

  @override
  Future<String> publicKey() => _call<String>('getPublicKey');

  @override
  Future<String> sign(Uint8List data) => _call<String>('sign', {'data': base64Encode(data)});

  @override
  Future<bool> verify(String publicKeyB64, Uint8List data, String signatureB64) =>
      _call<bool>('verify', {'publicKey': publicKeyB64, 'data': base64Encode(data), 'signature': signatureB64});

  @override
  Future<String> securityLevel() async {
    try {
      return await _call<String>('securityLevel');
    } catch (_) {
      return 'unknown';
    }
  }
}
