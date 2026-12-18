import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lienzo_ia/lienzo_ia.dart' show EasyJsonNormalizer;

enum OfficialDynamicStatus {
  ok,
  notFound,
  trialExhausted,
  forbidden,
  quotaExceeded,
  rateLimited,
  error,
}

class OfficialDynamicResult {
  final OfficialDynamicStatus status;
  final String? preguntaId;
  final Map<String, dynamic>? payloadJson;
  final String persistencePolicy; // 'encrypted_offline' | 'ram_only'
  final String? sha256;
  final double? weightFactor;
  final double? costPercent;
  final double? usedPercent;
  final int? estimatedTokens;
  final int? freeTrialsUsed;
  final int? freeTrialsLimit;
  final String? audioSignedUrl;
  final String? errorMessage;
  final bool fromOfflineVault;

  const OfficialDynamicResult({
    required this.status,
    this.preguntaId,
    this.payloadJson,
    this.persistencePolicy = 'ram_only',
    this.sha256,
    this.weightFactor,
    this.costPercent,
    this.usedPercent,
    this.estimatedTokens,
    this.freeTrialsUsed,
    this.freeTrialsLimit,
    this.audioSignedUrl,
    this.errorMessage,
    this.fromOfflineVault = false,
  });

  bool get isOk => status == OfficialDynamicStatus.ok && payloadJson != null;
  bool get shouldSaveEncryptedOffline =>
      isOk && persistencePolicy == 'encrypted_offline';
}

/// Cliente HTTP seguro para la Cloud Function `getOfficialDynamic`.
class OfficialDynamicService {
  static const String defaultFunctionUrl = String.fromEnvironment(
    'OFFICIAL_DYNAMIC_FUNCTION_URL',
    defaultValue:
        'https://us-central1-esfm-2027.cloudfunctions.net/getOfficialDynamic',
  );

  static final RegExp _preguntaIdRegex =
      RegExp(r'^q2026_(00[1-9]|0[1-9]\d|[1-7]\d{2}|80[0-4])$');

  /// Normaliza un `id` numérico (`1..804`) o cadena (`"q2026_001"` / `"1"`)
  /// al formato oficial `q2026_XXX`. Devuelve `null` si está fuera del banco 2026.
  static String? normalizePreguntaId(Object? rawId) {
    if (rawId == null) return null;
    if (rawId is int) {
      if (rawId >= 1 && rawId <= 804) {
        return 'q2026_${rawId.toString().padLeft(3, '0')}';
      }
      return null;
    }
    final clean = rawId.toString().trim().toLowerCase();
    if (_preguntaIdRegex.hasMatch(clean)) return clean;
    final parsed = int.tryParse(clean);
    if (parsed != null && parsed >= 1 && parsed <= 804) {
      return 'q2026_${parsed.toString().padLeft(3, '0')}';
    }
    return null;
  }

  /// Solicita una dinámica oficial 2026 al backend autenticado con Firebase Auth.
  static Future<OfficialDynamicResult> fetchOfficialDynamic({
    required String preguntaId,
    required String idToken,
    String functionUrl = defaultFunctionUrl,
    http.Client? client,
  }) async {
    final normalized = normalizePreguntaId(preguntaId);
    if (normalized == null) {
      return const OfficialDynamicResult(
        status: OfficialDynamicStatus.notFound,
        errorMessage: 'Pregunta fuera del banco oficial 2026.',
      );
    }

    final httpClient = client ?? http.Client();
    final shouldClose = client == null;
    try {
      final response = await httpClient
          .post(
            Uri.parse(functionUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: json.encode({'preguntaId': normalized}),
          )
          .timeout(const Duration(seconds: 25));

      Map<String, dynamic> decoded = const {};
      try {
        final raw = json.decode(response.body);
        if (raw is Map<String, dynamic>) decoded = raw;
      } catch (_) {}

      if (response.statusCode == 200) {
        final rawPayload = decoded['payloadJson'];
        final payloadJson = rawPayload is Map<String, dynamic>
            ? rawPayload
            : rawPayload is Map
                ? Map<String, dynamic>.from(rawPayload)
                : null;
        if (payloadJson == null) {
          return const OfficialDynamicResult(
            status: OfficialDynamicStatus.error,
            errorMessage: 'Respuesta oficial inválida sin payloadJson.',
          );
        }

        final billing = decoded['billing'] is Map ? decoded['billing'] as Map : const {};
        final quota = decoded['quota'] is Map ? decoded['quota'] as Map : const {};
        final audio = decoded['audio'] is Map ? decoded['audio'] as Map : const {};

        return OfficialDynamicResult(
          status: OfficialDynamicStatus.ok,
          preguntaId: normalized,
          payloadJson: payloadJson,
          persistencePolicy:
              decoded['persistencePolicy']?.toString() == 'encrypted_offline'
                  ? 'encrypted_offline'
                  : 'ram_only',
          sha256: decoded['sha256']?.toString(),
          weightFactor: (billing['weightFactor'] as num?)?.toDouble(),
          costPercent: (billing['costPercent'] as num?)?.toDouble(),
          estimatedTokens: (billing['estimatedTokens'] as num?)?.toInt(),
          usedPercent: (quota['usedPercent'] as num?)?.toDouble(),
          freeTrialsUsed: (quota['freeOfficialTrialsUsed'] as num?)?.toInt(),
          freeTrialsLimit: (quota['freeOfficialTrialsLimit'] as num?)?.toInt(),
          audioSignedUrl: audio['available'] == true
              ? audio['signedUrl']?.toString()
              : null,
        );
      }

      if (response.statusCode == 404) {
        return OfficialDynamicResult(
          status: OfficialDynamicStatus.notFound,
          preguntaId: normalized,
          errorMessage: decoded['error']?.toString(),
        );
      }

      if (response.statusCode == 403) {
        final reason = decoded['forbiddenReason']?.toString();
        return OfficialDynamicResult(
          status: reason == 'free_official_trial_exhausted'
              ? OfficialDynamicStatus.trialExhausted
              : OfficialDynamicStatus.forbidden,
          preguntaId: normalized,
          freeTrialsUsed: (decoded['trialsUsed'] as num?)?.toInt(),
          freeTrialsLimit: (decoded['trialsLimit'] as num?)?.toInt(),
          errorMessage: decoded['error']?.toString(),
        );
      }

      if (response.statusCode == 429) {
        final isRateLimited = decoded['isRateLimited'] == true;
        return OfficialDynamicResult(
          status: isRateLimited
              ? OfficialDynamicStatus.rateLimited
              : OfficialDynamicStatus.quotaExceeded,
          preguntaId: normalized,
          errorMessage: decoded['error']?.toString(),
        );
      }

      return OfficialDynamicResult(
        status: OfficialDynamicStatus.error,
        preguntaId: normalized,
        errorMessage: decoded['error']?.toString() ??
            'Error del servidor (HTTP ${response.statusCode}).',
      );
    } catch (e) {
      return OfficialDynamicResult(
        status: OfficialDynamicStatus.error,
        preguntaId: normalized,
        errorMessage: 'Error de red al cargar dinámica oficial: $e',
      );
    } finally {
      if (shouldClose) httpClient.close();
    }
  }

  /// Elimina referencias fijas a letras de incisos (`Opción A`, `(B)`,
  /// `Respuesta correcta: A (48)`, `Inciso D`) y normaliza el nombre del tutor
  /// (`Robo` -> `KAI`) en textos del lienzo para que el gráfico muestre únicamente
  /// el resultado real y sea independiente del orden aleatorio de las alternativas.
  static String stripHardcodedOptionLetters(
    String raw, {
    String? verifiedResultText,
  }) {
    return EasyJsonNormalizer.stripHardcodedOptionLetters(
      raw,
      verifiedResultText: verifiedResultText,
    );
  }

  /// Recorre recursivamente el JSON de una dinámica oficial, elimina letras
  /// de incisos hardcodeadas y reemplaza `Robo`/`Robo-Bot` por `KAI`.
  static Map<String, dynamic> sanitizePayloadOptionLetters(
    Map<String, dynamic> payload, {
    String? verifiedResultText,
  }) {
    return _sanitizeDynamicNode(
      payload,
      verifiedResultText: verifiedResultText,
    ) as Map<String, dynamic>;
  }

  static dynamic _sanitizeDynamicNode(
    dynamic node, {
    String? keyName,
    String? verifiedResultText,
  }) {
    if (node is Map) {
      final out = <String, dynamic>{};
      node.forEach((k, v) {
        final keyStr = k.toString();
        out[keyStr] = _sanitizeDynamicNode(
          v,
          keyName: keyStr,
          verifiedResultText: verifiedResultText,
        );
      });
      return out;
    }
    if (node is List) {
      return node
          .map(
            (item) => _sanitizeDynamicNode(
              item,
              verifiedResultText: verifiedResultText,
            ),
          )
          .toList();
    }
    if (node is String) {
      // No tocar identificadores técnicos, colores hex ni herramientas
      const skipKeys = {
        'id',
        'tool',
        'th',
        'theme',
        'tr',
        'transition',
        'color',
        'bg',
        'type',
        'shape',
        'action',
        'gender',
        'role',
        'region',
        'preguntaId',
        'sha256',
      };
      if (keyName != null && skipKeys.contains(keyName)) {
        return node;
      }
      if (node.startsWith('#') && node.length <= 9) return node;
      return stripHardcodedOptionLetters(
        node,
        verifiedResultText: verifiedResultText,
      );
    }
    return node;
  }
}
