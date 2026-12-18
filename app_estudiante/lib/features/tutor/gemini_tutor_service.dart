import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../quiz/quiz_models.dart';
import 'kai_player_context_builder.dart';
import 'tutor_companion_controller.dart';
import 'tutor_diagnosis_engine.dart';

/// Cuota diaria de consultas IA para controlar el consumo de tokens de Gemini.
class AiDailyQuota {
  final int usedToday;
  final int dailyLimit;
  final String dateKey;

  const AiDailyQuota({
    required this.usedToday,
    required this.dailyLimit,
    required this.dateKey,
  });

  int get remaining => (dailyLimit - usedToday).clamp(0, dailyLimit);
  bool get hasQuota => remaining > 0;
}

/// Respuesta estructurada del Tutor IA Gemini (con fallback offline seguro).
class GeminiTutorResponse {
  final bool success;
  final bool fromAi;
  final bool isQuotaExceeded;
  final bool isOfflineError;
  final String text;
  final String? modelUsed;
  final AiDailyQuota quota;

  const GeminiTutorResponse({
    required this.success,
    required this.fromAi,
    required this.text,
    required this.quota,
    this.isQuotaExceeded = false,
    this.isOfflineError = false,
    this.modelUsed,
  });
}

/// Función inyectable para pruebas unitarias sin realizar llamadas reales a red.
typedef GeminiHttpPostFn = Future<Map<String, dynamic>> Function(
  Uri uri,
  Map<String, dynamic> body,
);

/// Excepción HTTP ligera compatible con Web y Android (sin `dart:io`).
class GeminiHttpException implements Exception {
  final int statusCode;
  final String body;
  final Uri uri;

  const GeminiHttpException({
    required this.statusCode,
    required this.body,
    required this.uri,
  });

  @override
  String toString() => 'HTTP $statusCode ($uri): $body';
}

/// Servicio de Solucionarios y Acompañamiento Inteligente con Vertex AI (Cloud Function `geminiRouter`).
/// - Requiere conexión a internet y Firebase Auth ID Token válido.
/// - Consulta la cuota diaria real en Cloud Firestore (`users/{uid}`).
/// - El contador en Firestore SOLO se descuenta cuando Vertex AI devuelve una respuesta exitosa.
class GeminiTutorService {
  static const String _quotaDatePrefsKey = 'gemini_ai_quota_date_v1';
  static const String _quotaCountPrefsKey = 'gemini_ai_quota_count_v1';
  static const String _explanationCachePrefsKey = 'gemini_explanation_cache_v1';
  static const int _maxCachedExplanations = 80;
  static const int _maxUserMessageChars = 350;
  static const int _maxSustentoChars = 320;

  /// Límite diario estricto de preguntas IA por estudiante
  static const int defaultDailyQuestionLimit = 15;

  /// URL de la Cloud Function enrutadora en Firebase (esfm-2027) respaldada por Vertex AI.
  /// Sobrescribible vía --dart-define=GEMINI_FUNCTION_URL=...
  static const String _cloudFunctionUrl = String.fromEnvironment(
    'GEMINI_FUNCTION_URL',
    defaultValue:
        'https://us-central1-esfm-2027.cloudfunctions.net/geminiRouter',
  );

  /// Modelo por defecto utilizado por la Cloud Function enrutadora
  static const String _defaultModel = 'gemini-3.1-flash-lite';

  @visibleForTesting
  static GeminiHttpPostFn? httpPostOverride;

  /// Fecha YYYY-MM-DD en zona horaria Bolivia (UTC-4), alineada con `functions/index.js`.
  static String _todayDateKey([DateTime? now]) {
    final d = (now ?? DateTime.now()).toUtc().subtract(const Duration(hours: 4));
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  /// Consulta la cuota diaria desde caché local (evita lecturas repetitivas de `users/{uid}`).
  /// Solo consulta Firestore si `refreshFromServer == true`.
  static Future<AiDailyQuota> getDailyQuota({
    int dailyLimit = defaultDailyQuestionLimit,
    DateTime? now,
    bool refreshFromServer = false,
  }) async {
    final today = _todayDateKey(now);

    if (refreshFromServer && Firebase.apps.isNotEmpty) {
      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          final snap = await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .get();
          if (snap.exists && snap.data() != null) {
            final data = snap.data()!;
            final remoteLimit =
                (data['daily_ai_limit'] as num?)?.toInt() ?? dailyLimit;
            final remoteDate = data['ai_quota_date']?.toString() ?? '';
            final remoteUsed = remoteDate == today
                ? ((data['ai_queries_used_today'] as num?)?.toInt() ?? 0)
                : 0;
            final synced = AiDailyQuota(
              usedToday: remoteUsed.clamp(0, remoteLimit),
              dailyLimit: remoteLimit,
              dateKey: today,
            );
            await _cacheQuotaLocally(synced);
            return synced;
          }
        }
      } catch (e) {
        debugPrint('GeminiTutorService Firestore quota read fallback: $e');
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedDate = prefs.getString(_quotaDatePrefsKey);
      if (savedDate != today) {
        await prefs.setString(_quotaDatePrefsKey, today);
        await prefs.setInt(_quotaCountPrefsKey, 0);
        return AiDailyQuota(
          usedToday: 0,
          dailyLimit: dailyLimit,
          dateKey: today,
        );
      }
      final used = prefs.getInt(_quotaCountPrefsKey) ?? 0;
      return AiDailyQuota(
        usedToday: used.clamp(0, dailyLimit),
        dailyLimit: dailyLimit,
        dateKey: today,
      );
    } catch (_) {
      return AiDailyQuota(usedToday: 0, dailyLimit: dailyLimit, dateKey: today);
    }
  }

  static Future<void> _cacheQuotaLocally(AiDailyQuota quota) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_quotaDatePrefsKey, quota.dateKey);
      await prefs.setInt(_quotaCountPrefsKey, quota.usedToday);
    } catch (_) {}
  }

  static Future<AiDailyQuota> _syncQuotaAfterSuccessfulAiResponse({
    required Map<String, dynamic> decoded,
    required AiDailyQuota previousQuota,
    required int dailyLimit,
  }) async {
    final serverQuota = decoded['quota'];
    if (serverQuota is Map) {
      final remoteLimit =
          (serverQuota['dailyLimit'] as num?)?.toInt() ?? dailyLimit;
      final remoteUsed = (serverQuota['usedToday'] as num?)?.toInt() ??
          (previousQuota.usedToday + 1);
      final remoteDate =
          serverQuota['dateKey']?.toString() ?? previousQuota.dateKey;
      final updated = AiDailyQuota(
        usedToday: remoteUsed.clamp(0, remoteLimit),
        dailyLimit: remoteLimit,
        dateKey: remoteDate,
      );
      await _cacheQuotaLocally(updated);
      return updated;
    }

    // Fallback para mocks de pruebas unitarias sin campo `quota` del servidor
    final nextUsed = (previousQuota.usedToday + 1).clamp(0, dailyLimit);
    final updated = AiDailyQuota(
      usedToday: nextUsed,
      dailyLimit: dailyLimit,
      dateKey: previousQuota.dateKey,
    );
    await _cacheQuotaLocally(updated);
    return updated;
  }

  static String _truncate(String input, int maxChars) {
    final clean = input.trim();
    if (clean.length <= maxChars) return clean;
    return '${clean.substring(0, maxChars)}…';
  }

  static Future<String?> _readLocalExplanationCache(String cacheKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_explanationCachePrefsKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = json.decode(raw);
      if (decoded is Map) {
        final hit = decoded[cacheKey];
        if (hit is String && hit.trim().isNotEmpty) return hit.trim();
      }
    } catch (_) {}
    return null;
  }

  static Future<void> _writeLocalExplanationCache(
    String cacheKey,
    String text,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_explanationCachePrefsKey);
      final map = <String, String>{};
      if (raw != null && raw.isNotEmpty) {
        final decoded = json.decode(raw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            map[entry.key.toString()] = entry.value.toString();
          }
        }
      }
      map[cacheKey] = text;
      while (map.length > _maxCachedExplanations) {
        map.remove(map.keys.first);
      }
      await prefs.setString(_explanationCachePrefsKey, json.encode(map));
    } catch (_) {}
  }

  /// Genera un solucionario claro y reutilizable cuando el postulante falla una pregunta.
  /// Usa caché local + caché compartida en servidor (`cacheKey`) para gastar 0 tokens en repeticiones.
  static Future<GeminiTutorResponse> explainWrongAnswer({
    required QuestionModel question,
    required String selectedOption,
    required TutorPersona persona,
    required String studentName,
    String? weakestArea,
    double? overallAccuracy,
    int dailyLimit = defaultDailyQuestionLimit,
  }) async {
    final normOpt = selectedOption.trim().toUpperCase();
    final cacheKey = 'q_${question.id}_$normOpt';

    // 1) Caché local instantánea (0 red, 0 Firestore, 0 tokens IA)
    final localCached = await _readLocalExplanationCache(cacheKey);
    if (localCached != null) {
      final currentQuota = await getDailyQuota(dailyLimit: dailyLimit);
      return GeminiTutorResponse(
        success: true,
        fromAi: true,
        text: localCached,
        modelUsed: 'local-cache',
        quota: currentQuota,
      );
    }

    final chosenText = question.opciones[selectedOption] ?? selectedOption;
    final correctText =
        question.opciones[question.respuestaCorrecta] ?? question.respuestaCorrecta;
    final shortSustento = _truncate(question.sustento, _maxSustentoChars);

    // Prompt compacto y agnóstico al estudiante (nunca menciona letras de incisos)
    final prompt = '''
Examen ESFM Bolivia | ${question.componente} (${question.temaODisciplina}).
Pregunta: ${_truncate(question.pregunta, 420)}
Respuesta elegida por el estudiante: «${_truncate(chosenText, 160)}»
Resultado correcto verificado: «${_truncate(correctText, 160)}»
Sustento: $shortSustento
Explica en español (máx. 110 palabras, sin markdown pesado y SIN mencionar letras de incisos A/B/C/D):
1) Por qué la respuesta elegida no es correcta.
2) Por qué el resultado correcto es «${_truncate(correctText, 120)}».
3) Un truco breve para recordarlo.
''';

    final response = await _sendToGemini(
      prompt: prompt,
      persona: persona,
      studentName: studentName,
      dailyLimit: dailyLimit,
      cacheKey: cacheKey,
      offlineFallback: _buildOfflineQuestionFallback(
        question: question,
        selectedOption: selectedOption,
        persona: persona,
      ),
    );

    if (response.success && response.fromAi && response.text.isNotEmpty) {
      await _writeLocalExplanationCache(cacheKey, response.text);
    }
    return response;
  }

  /// Responde una consulta personalizada del estudiante usando su diagnóstico y contexto actual
  static Future<GeminiTutorResponse> askTutor({
    required String userMessage,
    required TutorPersona persona,
    required String studentName,
    QuestionModel? activeQuestion,
    String? selectedOption,
    TutorDiagnosisReport? diagnosis,
    String? playerContextBlock,
    int dailyLimit = defaultDailyQuestionLimit,
  }) async {
    final trimmedMsg = _truncate(userMessage, _maxUserMessageChars);
    final contextBuffer = StringBuffer();
    if (playerContextBlock != null && playerContextBlock.trim().isNotEmpty) {
      contextBuffer.writeln(playerContextBlock.trim());
    } else if (diagnosis != null) {
      contextBuffer.writeln(
        KaiPlayerContextBuilder.buildContextBlock(diagnosis: diagnosis),
      );
    }
    if (activeQuestion != null) {
      final correctText =
          activeQuestion.opciones[activeQuestion.respuestaCorrecta] ?? '';
      contextBuffer.writeln('Pregunta: ${_truncate(activeQuestion.pregunta, 360)}');
      if (correctText.isNotEmpty) {
        contextBuffer.writeln(
          'Resultado correcto verificado: «${_truncate(correctText, 160)}»',
        );
      }
      if (selectedOption != null) {
        final chosenText = activeQuestion.opciones[selectedOption] ?? '';
        if (chosenText.isNotEmpty) {
          contextBuffer.writeln(
            'Respuesta elegida por el estudiante: «${_truncate(chosenText, 140)}»',
          );
        }
      }
      contextBuffer.writeln(
        'Sustento: ${_truncate(activeQuestion.sustento, _maxSustentoChars)}',
      );
      contextBuffer.writeln(
        'Regla: NO menciones letras de incisos (opción A/B/C/D), indica únicamente el resultado.',
      );
    }

    final prompt = '''
$contextBuffer
Consulta: "$trimmedMsg"
Responde claro y pedagógico en español (máx. 120 palabras, sin tablas).
''';

    final fallback = activeQuestion != null
        ? _buildOfflineQuestionFallback(
            question: activeQuestion,
            selectedOption: selectedOption,
            persona: persona,
          )
        : 'Soy ${persona.displayName}. Sin conexión a internet no puedo generar una respuesta ampliada ahora, pero puedes seguir practicando: enfócate hoy en ${diagnosis?.dailyPlan.focusArea ?? 'tus errores pendientes'} con una meta de ${diagnosis?.dailyPlan.dailyQuestionGoal ?? 20} preguntas.';

    return _sendToGemini(
      prompt: prompt,
      persona: persona,
      studentName: studentName,
      dailyLimit: dailyLimit,
      offlineFallback: fallback,
    );
  }

  static Future<GeminiTutorResponse> _sendToGemini({
    required String prompt,
    required TutorPersona persona,
    required String studentName,
    required int dailyLimit,
    required String offlineFallback,
    String? cacheKey,
  }) async {
    final quota = await getDailyQuota(dailyLimit: dailyLimit);
    if (cacheKey == null && !quota.hasQuota) {
      return GeminiTutorResponse(
        success: false,
        fromAi: false,
        isQuotaExceeded: true,
        quota: quota,
        text:
            'Has alcanzado tu límite diario de ${quota.dailyLimit} consultas guiadas. Mañana se renovará automáticamente.\n\nMientras tanto, aquí tienes mi explicación de estudio:\n$offlineFallback',
      );
    }

    final payload = {
      'model': _defaultModel,
      'prompt': prompt,
      'cacheKey': ?cacheKey,
      'generationConfig': {
        'temperature': 0.4,
        'maxOutputTokens': 280,
      },
    };

    bool hadNetworkFailure = false;
    final uri = Uri.parse(_cloudFunctionUrl);

    try {
      final decoded = httpPostOverride != null
          ? await httpPostOverride!(uri, payload)
          : await _postJson(uri, payload);

      // Si vino de caché compartida en servidor, NO consume cuota del usuario
      final extracted = _extractResponseText(decoded);
      if (extracted != null && extracted.isNotEmpty) {
        final isSharedCacheHit = decoded['cached'] == true;
        final updatedQuota = isSharedCacheHit
            ? quota
            : await _syncQuotaAfterSuccessfulAiResponse(
                decoded: decoded,
                previousQuota: quota,
                dailyLimit: quota.dailyLimit,
              );
        final modelUsed = decoded['modelUsed']?.toString() ?? _defaultModel;
        return GeminiTutorResponse(
          success: true,
          fromAi: true,
          text: extracted,
          modelUsed: modelUsed,
          quota: updatedQuota,
        );
      }
    } on GeminiHttpException catch (e) {
      if (e.statusCode == 403) {
        return GeminiTutorResponse(
          success: false,
          fromAi: false,
          quota: quota,
          text:
              'El Tutor IA requiere un Plan Tutor Premium activo.\n\nMientras tanto, aquí tienes el sustento oficial:\n$offlineFallback',
        );
      }
      if (e.statusCode == 429) {
        final exhausted = AiDailyQuota(
          usedToday: quota.dailyLimit,
          dailyLimit: quota.dailyLimit,
          dateKey: quota.dateKey,
        );
        await _cacheQuotaLocally(exhausted);
        return GeminiTutorResponse(
          success: false,
          fromAi: false,
          isQuotaExceeded: true,
          quota: exhausted,
          text:
              'Has alcanzado tu límite diario de ${exhausted.dailyLimit} consultas guiadas. Mañana se renovará automáticamente.\n\nMientras tanto, aquí tienes mi explicación de estudio:\n$offlineFallback',
        );
      }
      debugPrint('GeminiTutorService HTTP error (quota untouched): $e');
    } on http.ClientException {
      hadNetworkFailure = true;
    } on TimeoutException {
      hadNetworkFailure = true;
    } catch (e) {
      debugPrint('GeminiTutorService (Cloud Function $_defaultModel) error: $e');
    }

    // Error de Vertex AI o de red: NO se descuenta ningún crédito
    return GeminiTutorResponse(
      success: false,
      fromAi: false,
      isOfflineError: hadNetworkFailure,
      quota: quota,
      text: hadNetworkFailure
          ? 'Necesitas conexión a internet para generar la explicación ampliada. Mientras vuelves a conectarte, aquí tienes la guía de estudio:\n\n$offlineFallback'
          : 'El servicio está con mucha demanda en este instante, pero no te detengas. Aquí tienes el solucionario pedagógico:\n\n$offlineFallback',
    );
  }

  static Future<String?> _getFirebaseIdToken() async {
    try {
      if (Firebase.apps.isEmpty) return null;
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      return await user.getIdToken();
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> _postJson(
    Uri uri,
    Map<String, dynamic> body,
  ) async {
    final idToken = await _getFirebaseIdToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (idToken != null && idToken.isNotEmpty)
        'Authorization': 'Bearer $idToken',
    };

    final response = await http
        .post(uri, headers: headers, body: json.encode(body))
        .timeout(const Duration(seconds: 20));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw GeminiHttpException(
      statusCode: response.statusCode,
      body: response.body,
      uri: uri,
    );
  }

  static String? _extractResponseText(Map<String, dynamic> decoded) {
    final directText = decoded['text'];
    if (directText is String && directText.trim().isNotEmpty) {
      return directText.trim();
    }

    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;
    final first = candidates.first;
    if (first is! Map) return null;
    final content = first['content'];
    if (content is! Map) return null;
    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) return null;

    final buffer = StringBuffer();
    for (final p in parts) {
      if (p is Map && p['text'] != null) {
        buffer.write(p['text'].toString());
      }
    }
    final cleaned = buffer.toString().trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  static String _buildOfflineQuestionFallback({
    required QuestionModel question,
    String? selectedOption,
    required TutorPersona persona,
  }) {
    final correctText =
        (question.opciones[question.respuestaCorrecta] ?? '').trim();
    final chosenText =
        selectedOption != null ? (question.opciones[selectedOption] ?? '').trim() : '';
    final intro = selectedOption != null &&
            selectedOption.toUpperCase() !=
                question.respuestaCorrecta.toUpperCase()
        ? (chosenText.isNotEmpty
            ? 'Elegiste «$chosenText», pero el resultado correcto es «$correctText».'
            : 'El resultado correcto es «$correctText».')
        : 'El resultado correcto es «$correctText».';
    return '$intro\n\nFundamento oficial: ${question.sustento}';
  }

  @visibleForTesting
  static Future<void> resetQuotaForTesting() async {
    httpPostOverride = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_quotaDatePrefsKey);
    await prefs.remove(_quotaCountPrefsKey);
  }
}
