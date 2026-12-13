import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'device_key.dart';
import 'license_models.dart';
import 'vendor_public_key.dart';

const String kLicensePrefix = 'ALM1-';
const String kRequestPrefix = 'ALMREQ1-';
const String kProductId = 'almusaer';

String b64uEncode(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');
Uint8List b64uDecode(String s) => Uint8List.fromList(base64Url.decode(base64Url.normalize(s)));

/// التحقق من الترخيص:
///  1) توقيع Ed25519 من المُصدِر (المفتاح العام فقط داخل التطبيق)
///  2) المنتج والحالة
///  3) المفتاح العام للجهاز داخل الترخيص = مفتاح هذا الجهاز في Keystore
///  4) تحدٍّ عشوائي: يوقّعه Keystore بالمفتاح الخاص ويُتحقق منه بالمفتاح العام في الترخيص
class LicenseService {
  LicenseService({DeviceKeyApi? deviceKey, String? vendorPublicKeyB64, Future<Directory> Function()? dirProvider})
      : _device = deviceKey ?? PlatformDeviceKey(),
        _vendorKeyB64 = vendorPublicKeyB64 ?? kVendorPublicKeyB64,
        _dirProvider = dirProvider ?? getApplicationSupportDirectory;

  final DeviceKeyApi _device;
  final String _vendorKeyB64;
  final Future<Directory> Function() _dirProvider;

  Future<Directory> _licenseDir() async {
    final base = await _dirProvider();
    final d = Directory(p.join(base.path, 'license'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File> _licenseFile() async => File(p.join((await _licenseDir()).path, 'license.dat'));

  Future<String> installId() async {
    final f = File(p.join((await _licenseDir()).path, 'install_id'));
    if (await f.exists()) {
      final t = (await f.readAsString()).trim();
      if (t.isNotEmpty) return t;
    }
    final r = Random.secure();
    final id = List.generate(8, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    await f.writeAsString(id, flush: true);
    return id;
  }

  Future<String> securityLevel() => _device.securityLevel();

  /// رمز طلب التفعيل الذي يرسله الزبون: المفتاح العام + معرف النسخة
  Future<String> buildRequestCode() async {
    final pk = await _device.publicKey();
    final iid = await installId();
    final json = jsonEncode({'app': kProductId, 'v': 1, 'pk': pk, 'iid': iid});
    return kRequestPrefix + b64uEncode(utf8.encode(json));
  }

  Uint8List? _vendorKeyBytes() {
    try {
      final b = base64.decode(_vendorKeyB64);
      return b.length == 32 ? Uint8List.fromList(b) : null;
    } catch (_) {
      return null;
    }
  }

  Future<LicensePayload> verifyCode(String code) async {
    final t = code.replaceAll(RegExp(r'\s+'), '');
    if (!t.startsWith(kLicensePrefix)) throw LicenseException(LicenseFailure.malformed);
    final parts = t.substring(kLicensePrefix.length).split('.');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) throw LicenseException(LicenseFailure.malformed);

    Uint8List payloadBytes;
    Uint8List sigBytes;
    try {
      payloadBytes = b64uDecode(parts[0]);
      sigBytes = b64uDecode(parts[1]);
    } catch (_) {
      throw LicenseException(LicenseFailure.malformed);
    }

    final vendorKey = _vendorKeyBytes();
    if (vendorKey == null) throw LicenseException(LicenseFailure.unconfigured);
    bool sigOk;
    try {
      sigOk = await Ed25519().verify(
        payloadBytes,
        signature: Signature(sigBytes, publicKey: SimplePublicKey(vendorKey, type: KeyPairType.ed25519)),
      );
    } catch (_) {
      sigOk = false;
    }
    if (!sigOk) throw LicenseException(LicenseFailure.badSignature);

    LicensePayload payload;
    try {
      payload = LicensePayload.fromJson(jsonDecode(utf8.decode(payloadBytes)) as Map<String, dynamic>);
    } on LicenseException {
      rethrow;
    } catch (_) {
      throw LicenseException(LicenseFailure.malformed);
    }
    if (payload.version != 1) throw LicenseException(LicenseFailure.malformed);
    if (payload.product != kProductId) throw LicenseException(LicenseFailure.wrongProduct);
    if (payload.status != 'active') throw LicenseException(LicenseFailure.notActive);

    // ربط الترخيص بهذا الهاتف
    final devicePk = await _device.publicKey();
    if (devicePk != payload.devicePublicKey) throw LicenseException(LicenseFailure.wrongDevice);
    final r = Random.secure();
    final nonce = Uint8List.fromList(List.generate(32, (_) => r.nextInt(256)));
    final sig = await _device.sign(nonce);
    final proof = await _device.verify(payload.devicePublicKey, nonce, sig);
    if (!proof) throw LicenseException(LicenseFailure.wrongDevice);
    return payload;
  }

  /// يتحقق من الترخيص المخزّن (يرمي LicenseException إن لم يوجد أو لم يصح)
  Future<LicensePayload> checkInstalled() async {
    final f = await _licenseFile();
    if (!await f.exists()) throw LicenseException(LicenseFailure.missing);
    String code;
    try {
      code = await f.readAsString();
    } catch (_) {
      throw LicenseException(LicenseFailure.missing);
    }
    return verifyCode(code);
  }

  /// تفعيل: يتحقق أولاً ثم يحفظ (لا يُحفظ أي رمز غير صالح)
  Future<LicensePayload> activate(String code) async {
    final payload = await verifyCode(code);
    final f = await _licenseFile();
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(code.replaceAll(RegExp(r'\s+'), ''), flush: true);
    await tmp.rename(f.path);
    return payload;
  }
}
