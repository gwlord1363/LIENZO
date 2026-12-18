import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/crypto/aes_gcm_service.dart';
import '../../core/crypto/secure_key_store.dart';
import '../auth/user_model.dart';

/// Bóveda local cifrada AES-256-GCM exclusiva para planes **50 Bs (`vitalicio50bs`)**
/// y **100 Bs (`tutor_vip`)**.
///
/// - Nunca almacena JSON en texto plano.
/// - Cada archivo se cifra con AES-256-GCM + compresión GZIP usando una clave
///   de 32 bytes ligada al dispositivo (guardada en `SecureKeyStore` / TEE) y al `uid`.
/// - Los planes **19 Bs (`mensual20Bs`)** y **0 Bs (`free`)** nunca escriben aquí
///   (`ram_only`), y si un usuario baja de plan o expira su suscripción, la bóveda
///   se purga automáticamente.
class OfficialDynamicVaultService {
  static const String _vaultKeySlot = 'official_dynamic_vault_master_v1';
  static const String _entryPrefix = 'odv1_enc_';
  static const String _indexKey = 'odv1_index_keys';

  /// Solo los planes de 50 Bs y 100 Bs tienen persistencia cifrada offline.
  static bool isEligibleForOfflineVault(AccessTier tier) {
    return tier == AccessTier.vitalicio50Bs || tier == AccessTier.tutorVip;
  }

  /// Deriva una clave AES-256 exacta de 32 bytes ASCII combinando el secreto de hardware
  /// almacenado en `SecureKeyStore` con el `uid` del usuario.
  static Future<String> _resolveVaultKey(String uid) async {
    String? deviceSecret = await SecureKeyStore.getModuleKey(_vaultKeySlot);
    if (deviceSecret == null || deviceSecret.length < 32) {
      deviceSecret = _generateRandomAsciiKey(32);
      await SecureKeyStore.saveModuleKey(_vaultKeySlot, deviceSecret);
    }

    // Mezcla determinista por usuario manteniendo exactamente 32 bytes ASCII válidos para AesGcmService.
    final seed = '$deviceSecret|$uid|ESFM2026_VAULT_V1';
    final out = StringBuffer();
    int acc = 0x5A;
    for (int i = 0; i < 32; i++) {
      final c1 = seed.codeUnitAt(i % seed.length);
      final c2 = seed.codeUnitAt((i * 7 + 13) % seed.length);
      acc = ((acc * 31) ^ c1 ^ (c2 << 1) ^ (i * 17)) & 0xFF;
      // Rango ASCII imprimible seguro [33..126] (1 byte UTF-8 garantizado)
      out.writeCharCode(33 + (acc % 94));
    }
    return out.toString();
  }

  static String _generateRandomAsciiKey(int length) {
    final rng = Random.secure();
    final buf = StringBuffer();
    for (int i = 0; i < length; i++) {
      buf.writeCharCode(33 + rng.nextInt(94));
    }
    return buf.toString();
  }

  static String _storageKey(String uid, String preguntaId) {
    return '$_entryPrefix${uid}_$preguntaId';
  }

  /// Guarda el JSON oficial cifrado con AES-256-GCM en la bóveda local.
  static Future<void> writeEncrypted({
    required String uid,
    required String preguntaId,
    required Map<String, dynamic> payloadJson,
    String? sha256,
  }) async {
    if (uid.isEmpty || preguntaId.isEmpty) return;
    try {
      final key = await _resolveVaultKey(uid);
      final envelope = <String, dynamic>{
        'preguntaId': preguntaId,
        'sha256': sha256,
        'savedAt': DateTime.now().toIso8601String(),
        'payload': payloadJson,
      };
      final encryptedBytes = await AesGcmService.encryptJsonToBytes(
        envelope,
        customKey: key,
        compressGzip: true,
      );
      final encoded = base64Encode(encryptedBytes);

      final prefs = await SharedPreferences.getInstance();
      final sKey = _storageKey(uid, preguntaId);
      await prefs.setString(sKey, encoded);

      final existingKeys = prefs.getStringList(_indexKey) ?? <String>[];
      if (!existingKeys.contains(sKey)) {
        existingKeys.add(sKey);
        await prefs.setStringList(_indexKey, existingKeys);
      }
    } catch (e) {
      debugPrint('OfficialDynamicVaultService.writeEncrypted skipped: $e');
    }
  }

  /// Lee y descifra en memoria RAM una dinámica oficial desde la bóveda local.
  /// Devuelve `null` si no existe o si falla la verificación criptográfica GCM.
  static Future<Map<String, dynamic>?> readEncrypted({
    required String uid,
    required String preguntaId,
  }) async {
    if (uid.isEmpty || preguntaId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final sKey = _storageKey(uid, preguntaId);
      final encoded = prefs.getString(sKey);
      if (encoded == null || encoded.isEmpty) return null;

      final encryptedBytes = Uint8List.fromList(base64Decode(encoded));
      final key = await _resolveVaultKey(uid);
      final envelope = await AesGcmService.decryptBytesInRam(
        encryptedBytes,
        customKey: key,
      );
      final payload = envelope['payload'];
      if (payload is Map<String, dynamic>) {
        return payload;
      }
      if (payload is Map) {
        return Map<String, dynamic>.from(payload);
      }
      return null;
    } catch (e) {
      debugPrint('OfficialDynamicVaultService.readEncrypted miss/invalid: $e');
      return null;
    }
  }

  /// Purga toda la bóveda cifrada local (cuando el plan expira o baja a 19 Bs / 0 Bs).
  static Future<void> purgeAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getStringList(_indexKey) ?? <String>[];
      for (final k in keys) {
        await prefs.remove(k);
      }
      await prefs.remove(_indexKey);
    } catch (e) {
      debugPrint('OfficialDynamicVaultService.purgeAll skipped: $e');
    }
  }
}
