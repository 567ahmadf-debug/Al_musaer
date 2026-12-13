package com.alfarran.almusaer

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyInfo
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.spec.ECGenParameterSpec
import java.security.spec.X509EncodedKeySpec

/**
 * مفتاح الجهاز: زوج مفاتيح EC (P-256) يُولَّد داخل Android Keystore.
 * المفتاح الخاص غير قابل للتصدير ولا يغادر الـKeystore (StrongBox إن توفّر، ثم TEE).
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.alfarran.almusaer/devicekey"
        private const val ALIAS = "almusaer_device_key_v1"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getPublicKey" -> result.success(publicKeyB64())
                    "sign" -> {
                        val data = call.argument<String>("data") ?: throw IllegalArgumentException("data")
                        result.success(signBytes(Base64.decode(data, Base64.NO_WRAP)))
                    }
                    "verify" -> {
                        val pub = call.argument<String>("publicKey") ?: throw IllegalArgumentException("publicKey")
                        val data = call.argument<String>("data") ?: throw IllegalArgumentException("data")
                        val sig = call.argument<String>("signature") ?: throw IllegalArgumentException("signature")
                        result.success(verifyBytes(pub, Base64.decode(data, Base64.NO_WRAP), sig))
                    }
                    "securityLevel" -> result.success(securityLevel())
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("KEYSTORE", e.message ?: e.javaClass.simpleName, null)
            }
        }
    }

    private fun keyStore(): KeyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    private fun ensureKey(): KeyStore {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            throw IllegalStateException("يتطلب Android 6.0 أو أحدث")
        }
        val ks = keyStore()
        if (!ks.containsAlias(ALIAS)) generate()
        return ks
    }

    private fun spec(strongBox: Boolean): KeyGenParameterSpec {
        val b = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_SIGN)
            .setAlgorithmParameterSpec(ECGenParameterSpec("secp256r1"))
            .setDigests(KeyProperties.DIGEST_SHA256)
        if (strongBox && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) b.setIsStrongBoxBacked(true)
        return b.build()
    }

    private fun generate() {
        try {
            val g = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore")
            g.initialize(spec(true))
            g.generateKeyPair()
        } catch (e: Exception) {
            val g2 = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore")
            g2.initialize(spec(false))
            g2.generateKeyPair()
        }
    }

    private fun publicKeyB64(): String {
        val cert = ensureKey().getCertificate(ALIAS) ?: throw IllegalStateException("no certificate")
        return Base64.encodeToString(cert.publicKey.encoded, Base64.NO_WRAP)
    }

    private fun signBytes(data: ByteArray): String {
        val pk = ensureKey().getKey(ALIAS, null) as PrivateKey
        val s = Signature.getInstance("SHA256withECDSA")
        s.initSign(pk)
        s.update(data)
        return Base64.encodeToString(s.sign(), Base64.NO_WRAP)
    }

    private fun verifyBytes(pubB64: String, data: ByteArray, sigB64: String): Boolean {
        val pub = KeyFactory.getInstance("EC").generatePublic(X509EncodedKeySpec(Base64.decode(pubB64, Base64.NO_WRAP)))
        val s = Signature.getInstance("SHA256withECDSA")
        s.initVerify(pub)
        s.update(data)
        return s.verify(Base64.decode(sigB64, Base64.NO_WRAP))
    }

    @Suppress("DEPRECATION")
    private fun securityLevel(): String {
        return try {
            val pk = ensureKey().getKey(ALIAS, null) as PrivateKey
            val info = KeyFactory.getInstance(pk.algorithm, "AndroidKeyStore").getKeySpec(pk, KeyInfo::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                when (info.securityLevel) {
                    KeyProperties.SECURITY_LEVEL_STRONGBOX -> "strongbox"
                    KeyProperties.SECURITY_LEVEL_TRUSTED_ENVIRONMENT -> "tee"
                    else -> "software"
                }
            } else if (info.isInsideSecureHardware) "hardware" else "software"
        } catch (e: Exception) {
            "unknown"
        }
    }
}
