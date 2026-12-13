import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:almusaer/licensing/device_key.dart';
import 'package:almusaer/licensing/license_models.dart';
import 'package:almusaer/licensing/license_service.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

/// جهاز وهمي: المفتاح العام ثابت والتوقيع قابل للتحقق
class FakeDevice implements DeviceKeyApi {
  FakeDevice(this.pk);
  final String pk;
  @override
  Future<String> publicKey() async => pk;
  @override
  Future<String> sign(Uint8List data) async => base64Encode([...data.reversed, ...utf8.encode(pk)]);
  @override
  Future<bool> verify(String publicKeyB64, Uint8List data, String signatureB64) async =>
      publicKeyB64 == pk && signatureB64 == base64Encode([...data.reversed, ...utf8.encode(pk)]);
  @override
  Future<String> securityLevel() async => 'fake';
}

void main() {
  late SimpleKeyPair vendor;
  late String vendorPubB64;
  late Directory tmp;

  setUp(() async {
    vendor = await Ed25519().newKeyPair();
    vendorPubB64 = base64.encode((await vendor.extractPublicKey()).bytes);
    tmp = await Directory.systemTemp.createTemp('almusaer_test');
  });
  tearDown(() async => tmp.delete(recursive: true));

  Future<String> issue(Map<String, dynamic> over, {SimpleKeyPair? signer}) async {
    final payload = <String, dynamic>{
      'v': 1,
      'prod': 'almusaer',
      'id': 'ALM-TEST-1',
      'cid': 'C-1',
      'cname': 'زبون',
      'dpk': 'DEVICE_A',
      'iid': 'abc',
      'iat': '2026-12-13T00:00:00Z',
      'status': 'active',
      ...over,
    };
    final bytes = utf8.encode(jsonEncode(payload));
    final sig = await Ed25519().sign(bytes, keyPair: signer ?? vendor);
    return 'ALM1-${b64uEncode(bytes)}.${b64uEncode(sig.bytes)}';
  }

  LicenseService svc(String devicePk) => LicenseService(
        deviceKey: FakeDevice(devicePk),
        vendorPublicKeyB64: vendorPubB64,
        dirProvider: () async => tmp,
      );

  Future<void> expectFail(Future<dynamic> f, LicenseFailure expected) async {
    try {
      await f;
      fail('كان يجب أن يفشل');
    } on LicenseException catch (e) {
      expect(e.failure, expected);
    }
  }

  test('ترخيص صحيح لنفس الجهاز', () async {
    final p = await svc('DEVICE_A').verifyCode(await issue({}));
    expect(p.id, 'ALM-TEST-1');
  });

  test('ترخيص جهاز آخر يُرفض', () async {
    await expectFail(svc('DEVICE_B').verifyCode(await issue({})), LicenseFailure.wrongDevice);
  });

  test('توقيع من مفتاح آخر يُرفض', () async {
    final other = await Ed25519().newKeyPair();
    await expectFail(svc('DEVICE_A').verifyCode(await issue({}, signer: other)), LicenseFailure.badSignature);
  });

  test('تعديل البيانات بعد التوقيع يُرفض', () async {
    final code = await issue({});
    final parts = code.substring(5).split('.');
    final tampered = utf8.decode(b64uDecode(parts[0])).replaceAll('DEVICE_A', 'DEVICE_B');
    final bad = 'ALM1-${b64uEncode(utf8.encode(tampered))}.${parts[1]}';
    await expectFail(svc('DEVICE_B').verifyCode(bad), LicenseFailure.badSignature);
  });

  test('منتج آخر وحالة غير فعالة ورمز مشوّه', () async {
    await expectFail(svc('DEVICE_A').verifyCode(await issue({'prod': 'other'})), LicenseFailure.wrongProduct);
    await expectFail(svc('DEVICE_A').verifyCode(await issue({'status': 'revoked'})), LicenseFailure.notActive);
    await expectFail(svc('DEVICE_A').verifyCode('garbage'), LicenseFailure.malformed);
    await expectFail(svc('DEVICE_A').verifyCode('ALM1-abc'), LicenseFailure.malformed);
  });

  test('مفتاح المُصدِر غير مضبوط', () async {
    final s = LicenseService(deviceKey: FakeDevice('DEVICE_A'), vendorPublicKeyB64: 'REPLACE', dirProvider: () async => tmp);
    await expectFail(s.verifyCode(await issue({})), LicenseFailure.unconfigured);
  });

  test('التفعيل يحفظ ثم يتحقق عند كل تشغيل، ولا يُحفظ رمز خاطئ', () async {
    final s = svc('DEVICE_A');
    await expectFail(s.checkInstalled(), LicenseFailure.missing);
    await expectFail(s.activate('ALM1-xx.yy'), LicenseFailure.malformed);
    await expectFail(s.checkInstalled(), LicenseFailure.missing);
    await s.activate(await issue({}));
    expect((await s.checkInstalled()).customerId, 'C-1');
    // نسخ ملف الترخيص إلى هاتف آخر لا يفيد
    await expectFail(svc('DEVICE_B').checkInstalled(), LicenseFailure.wrongDevice);
  });

  test('رمز الطلب يحتوي المفتاح العام ومعرف النسخة', () async {
    final code = await svc('DEVICE_A').buildRequestCode();
    expect(code.startsWith(kRequestPrefix), isTrue);
    final j = jsonDecode(utf8.decode(b64uDecode(code.substring(kRequestPrefix.length)))) as Map<String, dynamic>;
    expect(j['pk'], 'DEVICE_A');
    expect((j['iid'] as String).length, 16);
    expect(j['app'], 'almusaer');
  });
}
