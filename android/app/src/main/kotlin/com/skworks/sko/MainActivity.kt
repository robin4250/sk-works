package com.skworks.sko

import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterFragmentActivity() {
    private var pending: MethodChannel.Result? = null
    private var prompt: BiometricPrompt? = null
    private val prefs by lazy { getSharedPreferences("sko.secondary-device.v1", MODE_PRIVATE) }
    private fun alias(actor: String) = "sko.secondary-device.v1.$actor"
    private fun device(): String {
        val existing = prefs.getString("device", null)
        if (existing != null) return existing
        return UUID.randomUUID().toString().also { prefs.edit().putString("device", it).commit() }
    }
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "sko.secondary_biometric113")
            .setMethodCallHandler { call, result ->
                val actor = call.argument<String>("actor")
                if (actor == null || !actor.matches(Regex("[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}"))) {
                    result.error("invalid_actor", "Authentication required", null)
                    return@setMethodCallHandler
                }
                val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                when (call.method) {
                    "device" -> result.success(device())
                    "contains" -> result.success(prefs.contains("$actor.data") && keyStore.containsAlias(alias(actor)))
                    "store", "read" -> {
                        if (pending != null) {
                            result.error("busy", "Authentication in progress", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val storing = call.method == "store"
                            val credential = call.argument<String>("credential")
                            if (storing && (credential == null || !credential.matches(Regex("[0-9a-f]{64}")))) {
                                throw IllegalArgumentException("Invalid credential")
                            }
                            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                            if (storing) {
                                keyStore.deleteEntry(alias(actor))
                                val builder = KeyGenParameterSpec.Builder(alias(actor),
                                    KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                                    .setUserAuthenticationRequired(true)
                                if (Build.VERSION.SDK_INT >= 24) builder.setInvalidatedByBiometricEnrollment(true)
                                if (Build.VERSION.SDK_INT >= 30) builder.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG)
                                val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
                                generator.init(builder.build())
                                cipher.init(Cipher.ENCRYPT_MODE, generator.generateKey())
                            } else {
                                val key = keyStore.getKey(alias(actor), null) as SecretKey
                                val iv = Base64.decode(prefs.getString("$actor.iv", null) ?: error("Not registered"), Base64.NO_WRAP)
                                cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, iv))
                            }
                            pending = result
                            val callback = object : BiometricPrompt.AuthenticationCallback() {
                                override fun onAuthenticationError(code: Int, message: CharSequence) {
                                    val target = pending; pending = null; prompt = null
                                    target?.error("authentication_failed", "Use the secondary password to register this device again", null)
                                }
                                override fun onAuthenticationSucceeded(auth: BiometricPrompt.AuthenticationResult) {
                                    val target = pending ?: return
                                    pending = null; prompt = null
                                    try {
                                        val authorized = auth.cryptoObject?.cipher ?: error("No biometric cipher")
                                        if (storing) {
                                            val encrypted = authorized.doFinal(credential!!.toByteArray(Charsets.UTF_8))
                                            check(prefs.edit()
                                                .putString("$actor.data", Base64.encodeToString(encrypted, Base64.NO_WRAP))
                                                .putString("$actor.iv", Base64.encodeToString(authorized.iv, Base64.NO_WRAP)).commit())
                                            target.success(null)
                                        } else {
                                            val encrypted = Base64.decode(prefs.getString("$actor.data", null) ?: error("Not registered"), Base64.NO_WRAP)
                                            val clear = authorized.doFinal(encrypted)
                                            try { target.success(mapOf("device" to device(), "credential" to String(clear, Charsets.UTF_8))) }
                                            finally { clear.fill(0) }
                                        }
                                    } catch (_: Exception) { target.error("storage_failed", "Device authentication failed", null) }
                                }
                            }
                            prompt = BiometricPrompt(this, ContextCompat.getMainExecutor(this), callback)
                            val info = BiometricPrompt.PromptInfo.Builder()
                                .setTitle(call.argument<String>("reason") ?: "SKO identity verification")
                                .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
                                .setNegativeButtonText("Cancel").build()
                            prompt!!.authenticate(info, BiometricPrompt.CryptoObject(cipher))
                        } catch (_: Exception) {
                            pending = null; prompt = null
                            result.error("unavailable", "Use the secondary password to register this device again", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
    override fun onStop() {
        prompt?.cancelAuthentication()
        super.onStop()
    }
}
