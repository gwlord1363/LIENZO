import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:lienzo_ia/lienzo_ia.dart' show MathTextSanitizer;
import 'package:shared_preferences/shared_preferences.dart';
import '../auth/user_model.dart';
import 'ai_plan_quota_policy.dart';
import 'hd_audio_cache.dart';
import 'tutor_companion_controller.dart';

/// Servicio de voz 100% offline para KAI (asistente de Kamui).
/// - Selecciona automáticamente la voz neuronal/natural local en español más
///   humana instalada en el dispositivo (Android Google/Samsung TTS o Web Speech).
/// - Calibra velocidad y entonación por plataforma (Android vs Web) para sonar
///   cálido, claro y natural sin depender de internet ni créditos de API.
/// - Soporta lectura fluida de textos largos, cuentos o artículos académicos
///   divididos en frases naturales con pausas respiratorias (`readAloud` /
///   `toggleReadAloud`).
class TutorVoiceService {
  /// Interruptor maestro de la voz IA en la nube (Google Cloud TTS Chirp 3 HD).
  /// Desactivado temporalmente (`false`): KAI utiliza el motor offline de voz
  /// masculina natural mejorado ($0) sin llamadas remotas hasta habilitarlo luego.
  static const bool enableCloudAiVoice = false;

  static const String _voiceEnabledKey = 'tutor_mascot_voice_enabled_v1';
  static const String _chirpTtsFunctionUrl = String.fromEnvironment(
    'CHIRP_TTS_FUNCTION_URL',
    defaultValue:
        'https://us-central1-esfm-2027.cloudfunctions.net/synthesizeChirpTts',
  );

  static FlutterTts? _tts;
  static AudioPlayer? _audioPlayer;
  static bool _isInitialized = false;
  static bool _platformUnavailable = false;
  static bool _isVoiceEnabled = true;
  static TutorPersona _activePersona = TutorPersona.profeBuho;
  static int _speakSessionId = 0;
  static bool _isMultiChunkActive = false;
  static Completer<void>? _chunkCompleter;
  static Completer<void>? _audioCompleter;

  /// Notificador reactivo para animar el indicador de voz de KAI mientras habla
  static final ValueNotifier<bool> isSpeaking = ValueNotifier<bool>(false);

  /// Identificador de la lectura/texto que KAI está leyendo actualmente (null si no lee nada)
  static final ValueNotifier<String?> activeReadingId =
      ValueNotifier<String?>(null);

  /// Notificador reactivo para reflejar si la voz está activa o silenciada
  static final ValueNotifier<bool> voiceEnabledNotifier =
      ValueNotifier<bool>(true);

  static bool get isVoiceEnabled => _isVoiceEnabled;
  static TutorPersona get activePersona => _activePersona;

  static bool get _isTestBinding {
    try {
      final name = WidgetsBinding.instance.runtimeType.toString();
      return name.contains('TestWidgetsFlutterBinding');
    } catch (_) {
      return false;
    }
  }

  /// Inicializa las preferencias de voz y configura el motor TTS offline en español
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isVoiceEnabled = prefs.getBool(_voiceEnabledKey) ?? true;
      voiceEnabledNotifier.value = _isVoiceEnabled;
      _activePersona =
          TutorPersona.fromString(prefs.getString('tutor_persona_v1'));
    } catch (_) {}

    if (_isTestBinding) {
      _platformUnavailable = true;
      isSpeaking.value = false;
      activeReadingId.value = null;
      return;
    }

    if (_isInitialized || _platformUnavailable) return;

    try {
      final tts = FlutterTts();
      await tts.awaitSpeakCompletion(false);

      tts.setStartHandler(() {
        isSpeaking.value = true;
      });
      tts.setCompletionHandler(() {
        _completeCurrentChunk();
        if (!_isMultiChunkActive) {
          isSpeaking.value = false;
          activeReadingId.value = null;
        }
      });
      tts.setCancelHandler(() {
        _completeCurrentChunk();
        if (!_isMultiChunkActive) {
          isSpeaking.value = false;
        }
      });
      tts.setErrorHandler((_) {
        _isMultiChunkActive = false;
        _completeCurrentChunk();
        isSpeaking.value = false;
        activeReadingId.value = null;
      });

      _tts = tts;
      _isInitialized = true;

      await configureForPersona(_activePersona);
    } on MissingPluginException {
      _platformUnavailable = true;
      isSpeaking.value = false;
    } on PlatformException {
      _platformUnavailable = true;
      isSpeaking.value = false;
    } catch (e) {
      debugPrint('TutorVoiceService: TTS omitido en este entorno ($e)');
      _platformUnavailable = true;
      isSpeaking.value = false;
    }
  }

  static void _completeCurrentChunk() {
    final c = _chunkCompleter;
    _chunkCompleter = null;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  /// Ajusta idioma, selección de voz neural offline, tono y cadencia natural
  static Future<void> configureForPersona(TutorPersona persona) async {
    _activePersona = persona;
    if (_platformUnavailable) return;
    if (!_isInitialized) {
      await init();
    }
    final tts = _tts;
    if (tts == null || _platformUnavailable) return;

    try {
      bool voiceMatched = false;
      try {
        final rawVoices = await tts.getVoices;
        if (rawVoices is List && rawVoices.isNotEmpty) {
          final spanishVoices = rawVoices
              .whereType<Map>()
              .map(
                (v) => v.map((k, val) => MapEntry(k.toString(), val.toString())),
              )
              .where((v) {
                final locale = (v['locale'] ?? '').toLowerCase();
                final name = (v['name'] ?? '').toLowerCase();
                return locale.startsWith('es') || name.contains('spanish');
              })
              .toList();

          if (spanishVoices.isNotEmpty) {
            final chosen = pickBestHumanVoice(spanishVoices, persona);
            if (chosen != null) {
              await tts.setVoice({
                'name': chosen['name'] ?? '',
                'locale': chosen['locale'] ?? 'es-US',
              });
              voiceMatched = true;
            }
          }
        }
      } catch (_) {}

      if (!voiceMatched) {
        try {
          final bo = await tts.isLanguageAvailable('es-BO');
          if (bo == true) {
            await tts.setLanguage('es-BO');
          } else {
            final us = await tts.isLanguageAvailable('es-US');
            if (us == true) {
              await tts.setLanguage('es-US');
            } else {
              final mx = await tts.isLanguageAvailable('es-MX');
              await tts.setLanguage(mx == true ? 'es-MX' : 'es-ES');
            }
          }
        } catch (_) {
          await tts.setLanguage('es-ES');
        }
      }

      // Calibración acústica entusiasta, clara y humana (ideal para Plan 0 y Plan 19):
      // En Web Speech API ~1.04 es ágil y expresivo; en Android/iOS ~0.52 es fluido y entusiasta.
      await tts.setSpeechRate(baseRateForPlatform(1.0));
      await tts.setPitch(enthusiasticMalePitch);
      await tts.setVolume(1.0);
    } on MissingPluginException {
      _platformUnavailable = true;
    } catch (e) {
      debugPrint('TutorVoiceService configureForPersona omitido: $e');
    }
  }

  /// Tono natural y cálido para la voz masculina de KAI en el dispositivo.
  @visibleForTesting
  static const double enthusiasticMalePitch = 1.0;

  @visibleForTesting
  static double baseRateForPlatform(double speedMultiplier) {
    final clamped = speedMultiplier.clamp(0.75, 1.5);
    if (kIsWeb) {
      return (1.02 * clamped).clamp(0.78, 1.45);
    }
    return (0.50 * clamped).clamp(0.38, 0.72);
  }

  /// Resuelve el género de voz para la API/sistema:
  /// - Todo el sistema usa voz masculina (`'male'`) por defecto.
  /// - Únicamente cuando el Lienzo pasa explícitamente `genderOverride: 'female'`
  ///   (al cambiar el ícono de avatar a Femenino), se cambia a `'female'` con
  ///   exactamente la misma cantidad de caracteres.
  @visibleForTesting
  static String resolveVoiceGender({String? genderOverride}) {
    final normalized = genderOverride?.trim().toLowerCase();
    if (normalized == 'female' || normalized == 'femenino') {
      return 'female';
    }
    return 'male';
  }

  /// Extrae un nombre corto y neutral (máx. 24 caracteres) para pronunciarlo
  /// con una cantidad insignificante de caracteres y cachearlo permanentemente.
  @visibleForTesting
  static String sanitizeStudentNameForNeutralSpeech(String rawName) {
    final cleaned = rawName
        .replaceAll(RegExp(r'[^\p{L}\s\x27-]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return '';
    final firstName = cleaned.split(' ').first;
    if (firstName.length <= 24) return firstName;
    return firstName.substring(0, 24).trim();
  }

  /// Puntúa las voces instaladas priorizando voces neurales/naturales **offline**
  /// en español latinoamericano (masculinas por defecto en todo el sistema)
  /// para que KAI suene humano, entusiasta y fluido sin internet.
  @visibleForTesting
  static Map<String, String>? pickBestHumanVoice(
    List<Map<String, String>> voices,
    TutorPersona persona, {
    String? genderOverride,
  }) {
    final isMale = resolveVoiceGender(genderOverride: genderOverride) == 'male';

    const naturalQualityHints = [
      'natural',
      'neural',
      'wavenet',
      'enhanced',
      'studio',
      'premium',
      'hd',
      'google',
    ];
    const roboticPenalties = [
      'espeak',
      'compact',
      'pico',
      'svox',
      'robot',
      'legacy',
    ];

    const maleHints = [
      'esd', // Google es-us-x-esd (masculina neural)
      'esb', // Google es-us-x-esb (masculina)
      'eef', // Google es-es-x-eef (masculina)
      'eed', // Google es-es-x-eed (masculina)
      'male',
      'hombre',
      'jorge',
      'diego',
      'carlos',
      'raul',
      'raúl',
      'alvaro',
      'álvaro',
      'enrique',
      'tomas',
      'tomás',
      'alonso',
      'emilio',
      'mateo',
      'miguel',
      'pablo',
    ];
    const femaleHints = [
      'esf', // Google es-us-x-esf (femenina neural)
      'esc', // Google es-us-x-esc (femenina)
      'eea', // Google es-es-x-eea (femenina)
      'eec', // Google es-es-x-eec (femenina)
      'female',
      'mujer',
      'dalia',
      'elena',
      'sofia',
      'sofía',
      'paulina',
      'monica',
      'mónica',
      'paloma',
      'lucia',
      'lucía',
      'laura',
      'salome',
      'sabina',
      'helena',
    ];

    Map<String, String>? best;
    int bestScore = -9999;

    for (final v in voices) {
      final name = (v['name'] ?? '').toLowerCase();
      final locale = (v['locale'] ?? '').toLowerCase();
      if (!locale.startsWith('es') && !name.contains('spanish')) continue;

      int score = 0;

      // Preferencia fuerte por español latinoamericano (más cercano a Bolivia)
      if (locale.contains('bo') ||
          locale.contains('419') ||
          locale.contains('us') ||
          locale.contains('mx') ||
          locale.contains('co') ||
          locale.contains('pe') ||
          locale.contains('ar')) {
        score += 18;
      } else if (locale.contains('es')) {
        score += 10;
      }

      // Calidad humana / neural
      for (final hint in naturalQualityHints) {
        if (name.contains(hint)) score += 26;
      }

      // Preferir voces 100% offline/locales frente a voces solo-red
      if (name.contains('local') || name.contains('offline')) {
        score += 24;
      } else if (name.contains('network') || name.contains('online')) {
        score += 6;
      }

      // Penalizar motores robóticos antiguos
      for (final bad in roboticPenalties) {
        if (name.contains(bad)) score -= 60;
      }

      final targetHints = isMale ? maleHints : femaleHints;
      final oppositeHints = isMale ? femaleHints : maleHints;

      if (targetHints.any((h) => name.contains(h))) score += 45;
      if (oppositeHints.any((h) => name.contains(h))) score -= 35;

      if (score > bestScore) {
        bestScore = score;
        best = v;
      }
    }

    return best;
  }

  /// Activa o desactiva la voz del tutor y persiste la preferencia
  static Future<void> setVoiceEnabled(bool enabled) async {
    _isVoiceEnabled = enabled;
    voiceEnabledNotifier.value = enabled;
    if (!enabled) {
      await stop();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_voiceEnabledKey, enabled);
    } catch (_) {}
  }

  /// Alterna entre voz activa y silencio
  static Future<bool> toggleVoice() async {
    final next = !_isVoiceEnabled;
    await setVoiceEnabled(next);
    return next;
  }

  /// Limpia emojis, markdown y verbaliza matemáticas, física, química,
  /// precios bolivianos y abreviaciones académicas usando el diccionario
  /// central [MathTextSanitizer.toNaturalSpanishSpeech].
  @visibleForTesting
  static String sanitizeForSpeech(String text) {
    return MathTextSanitizer.toNaturalSpanishSpeech(text);
  }

  /// Divide textos largos (historias, artículos, lecturas completas) en bloques
  /// naturales respetando signos de puntuación para evitar cortes bruscos del TTS.
  @visibleForTesting
  static List<String> splitIntoNaturalChunks(
    String cleanText, {
    int maxChunkChars = 220,
  }) {
    return MathTextSanitizer.splitIntoNaturalSpeechChunks(
      cleanText,
      maxChunkChars: maxChunkChars,
    );
  }

  /// Hace hablar a KAI si la voz está habilitada (o si [force] es true)
  static Future<void> speak(
    String message, {
    bool force = false,
    String? readingId,
    double speedMultiplier = 1.0,
  }) async {
    if ((!_isVoiceEnabled && !force) || message.trim().isEmpty) return;

    if (!_isInitialized && !_platformUnavailable) {
      await init();
    }
    if (_platformUnavailable || _tts == null) return;

    final clean = sanitizeForSpeech(message);
    if (clean.isEmpty) return;

    final chunks = splitIntoNaturalChunks(clean);
    if (chunks.isEmpty) return;

    final mySession = ++_speakSessionId;
    _completeCurrentChunk();

    try {
      await _tts!.stop();
      if (mySession != _speakSessionId) return;

      await _tts!.setSpeechRate(baseRateForPlatform(speedMultiplier));
      await _tts!.setPitch(enthusiasticMalePitch);
      await _tts!.setVolume(1.0);
      _isMultiChunkActive = true;
      activeReadingId.value = readingId;
      isSpeaking.value = true;

      for (int i = 0; i < chunks.length; i++) {
        if (mySession != _speakSessionId) return;
        final chunk = chunks[i];
        final completer = Completer<void>();
        _chunkCompleter = completer;

        await _tts!.speak(chunk);
        if (mySession != _speakSessionId) return;

        // Espera a que termine el fragmento con un límite de seguridad generoso
        final estimatedMs = (chunk.length * 95).clamp(2400, 30000);
        await completer.future.timeout(
          Duration(milliseconds: estimatedMs),
          onTimeout: () {},
        );
        if (mySession != _speakSessionId) return;

        // Pausa respiratoria natural entre párrafos/oraciones
        if (i < chunks.length - 1) {
          await Future<void>.delayed(const Duration(milliseconds: 90));
        }
      }

      if (mySession == _speakSessionId) {
        _isMultiChunkActive = false;
        isSpeaking.value = false;
        activeReadingId.value = null;
      }
    } on MissingPluginException {
      _isMultiChunkActive = false;
      _platformUnavailable = true;
      isSpeaking.value = false;
      activeReadingId.value = null;
    } catch (e) {
      debugPrint('TutorVoiceService speak error: $e');
      if (mySession == _speakSessionId) {
        _isMultiChunkActive = false;
        isSpeaking.value = false;
        activeReadingId.value = null;
      }
    }
  }

  /// Lee en voz alta cualquier texto, historia o lectura completa con KAI.
  /// Si ya estaba leyendo ese mismo [id], detiene la lectura al tocar de nuevo.
  static Future<bool> toggleReadAloud({
    required String id,
    required String text,
    double speedMultiplier = 1.0,
  }) async {
    if (activeReadingId.value == id && isSpeaking.value) {
      await stop();
      return false;
    }
    unawaited(
      speak(
        text,
        force: true,
        readingId: id,
        speedMultiplier: speedMultiplier,
      ),
    );
    return true;
  }

  static AudioPlayer? _ensureAudioPlayer() {
    if (_isTestBinding) return null;
    if (_audioPlayer != null) return _audioPlayer;
    try {
      final player = AudioPlayer();
      player.onPlayerComplete.listen((_) {
        _completeCurrentAudio();
        isSpeaking.value = false;
        activeReadingId.value = null;
      });
      _audioPlayer = player;
      return player;
    } catch (_) {
      return null;
    }
  }

  static void _completeCurrentAudio() {
    final c = _audioCompleter;
    _audioCompleter = null;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  static Future<bool> _playAudioBytes({
    required Uint8List bytes,
    String? localFilePath,
    String? readingId,
    double speedMultiplier = 1.0,
  }) async {
    final player = _ensureAudioPlayer();
    if (player == null || bytes.isEmpty) return false;

    final mySession = ++_speakSessionId;
    _completeCurrentChunk();
    _completeCurrentAudio();

    try {
      await _tts?.stop();
      await player.stop();
      if (mySession != _speakSessionId) return false;

      await player.setPlaybackRate(speedMultiplier.clamp(0.75, 1.5));
      activeReadingId.value = readingId;
      isSpeaking.value = true;

      final completer = Completer<void>();
      _audioCompleter = completer;

      if (!kIsWeb && localFilePath != null && localFilePath.isNotEmpty) {
        await player.play(DeviceFileSource(localFilePath));
      } else {
        await player.play(BytesSource(bytes, mimeType: 'audio/mpeg'));
      }

      await completer.future.timeout(
        const Duration(seconds: 90),
        onTimeout: () {},
      );
      if (mySession == _speakSessionId) {
        isSpeaking.value = false;
        activeReadingId.value = null;
      }
      return true;
    } catch (e) {
      debugPrint('TutorVoiceService HD audio playback fallback: $e');
      if (mySession == _speakSessionId) {
        isSpeaking.value = false;
        activeReadingId.value = null;
      }
      return false;
    }
  }

  /// Tutorial inicial e interfaz: reproduce MP3 pregrabado desde `assets/sounds/`
  /// para TODOS los planes (0% gasto de API). Si el asset aún no existe, usa TTS nativo ($0).
  static Future<void> playTutorialAssetOrFallback(
    String assetKey, {
    String? fallbackText,
    bool force = false,
  }) async {
    if (!_isVoiceEnabled && !force) return;
    final safeKey = assetKey.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final assetPath = 'sounds/tutorial_$safeKey.mp3';

    final player = _ensureAudioPlayer();
    if (player != null) {
      try {
        // Verifica existencia del asset antes de reproducirlo
        await rootBundle.load('assets/$assetPath');
        final mySession = ++_speakSessionId;
        _completeCurrentChunk();
        _completeCurrentAudio();
        await _tts?.stop();
        await player.stop();
        if (mySession != _speakSessionId) return;

        activeReadingId.value = 'tutorial_$safeKey';
        isSpeaking.value = true;
        final completer = Completer<void>();
        _audioCompleter = completer;
        await player.play(AssetSource(assetPath));
        await completer.future.timeout(
          const Duration(seconds: 45),
          onTimeout: () {},
        );
        if (mySession == _speakSessionId) {
          isSpeaking.value = false;
          activeReadingId.value = null;
        }
        return;
      } catch (_) {
        // Asset MP3 aún no empaquetado -> fallback seguro a TTS nativo ($0)
      }
    }

    if (fallbackText != null && fallbackText.trim().isNotEmpty) {
      await speak(fallbackText, force: force, readingId: 'tutorial_$safeKey');
    }
  }

  /// Motor de voz híbrido para las 804 preguntas oficiales y dinámicas:
  /// - Gratuito (0 Bs) y Básico (19 Bs): TTS nativo entusiasta del dispositivo ($0).
  /// - Completo (50/39 Bs) y Tutor Premium (100/79 Bs):
  ///   1) Caché local del dispositivo (`audio_hd`).
  ///   2) Cloud Function `synthesizeChirpTts` con `questionId`: si otro usuario ya generó
  ///      el MP3 en Cloud Storage (`dinamicas_oficiales_2026/{preguntaId}.mp3`), se sirve
  ///      a costo $0 de API (descontando cuota del plan del usuario); si aún no existía,
  ///      se genera una sola vez con Chirp 3 HD y se guarda en Storage junto al JSON.
  static Future<bool> playQuestionHdAudioOrFallback({
    required String questionId,
    required AccessTier tier,
    String? fallbackText,
    double speedMultiplier = 1.0,
    String? voiceGenderOverride,
    void Function(double usedPercent)? onQuotaUpdated,
    bool force = true,
  }) async {
    if (!_isVoiceEnabled && !force) return false;
    final policy = AiPlanQuotaPolicy.forTier(tier);
    final safeId = questionId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    final personaKey = resolveVoiceGender(genderOverride: voiceGenderOverride);
    final localCacheKey = personaKey == 'female' ? '${safeId}_female' : safeId;

    if (enableCloudAiVoice && policy.hasHdVoice && safeId.isNotEmpty && !_isTestBinding) {
      // 1) Caché local del dispositivo (0 red, 0 Storage)
      final cachedBytes =
          await HdAudioLocalCache.read('audio_hd', localCacheKey);
      if (cachedBytes != null && cachedBytes.isNotEmpty) {
        final localPath = await HdAudioLocalCache.getLocalFilePath(
          'audio_hd',
          localCacheKey,
        );
        final played = await _playAudioBytes(
          bytes: cachedBytes,
          localFilePath: localPath,
          readingId: 'hd_q_$localCacheKey',
          speedMultiplier: speedMultiplier,
        );
        if (played) return true;
      }

      // 2) Caché compartida colaborativa en Cloud Storage vía `synthesizeChirpTts`:
      //    si ya existe junto al JSON oficial se devuelve a $0 API; si no, se crea y guarda.
      final cleanText =
          fallbackText != null ? sanitizeForSpeech(fallbackText) : '';
      if (cleanText.isNotEmpty && Firebase.apps.isNotEmpty) {
        try {
          final fbUser = FirebaseAuth.instance.currentUser;
          final idToken = await fbUser?.getIdToken();
          if (idToken != null && idToken.isNotEmpty) {
            final resp = await http
                .post(
                  Uri.parse(_chirpTtsFunctionUrl),
                  headers: {
                    'Content-Type': 'application/json',
                    'Authorization': 'Bearer $idToken',
                  },
                  body: json.encode({
                    'text': cleanText,
                    'questionId': safeId,
                    'persona': personaKey,
                    'speakingRate': speedMultiplier.clamp(0.75, 1.35),
                  }),
                )
                .timeout(const Duration(seconds: 25));

            if (resp.statusCode == 200) {
              final decoded = json.decode(resp.body);
              if (decoded is Map<String, dynamic>) {
                final quota = decoded['quota'];
                if (quota is Map && quota['usedPercent'] is num) {
                  onQuotaUpdated?.call((quota['usedPercent'] as num).toDouble());
                }
                final b64 = decoded['audioBase64']?.toString() ?? '';
                if (b64.isNotEmpty) {
                  final bytes = base64Decode(b64);
                  final savedPath = await HdAudioLocalCache.write(
                    'audio_hd',
                    localCacheKey,
                    bytes,
                  );
                  final played = await _playAudioBytes(
                    bytes: bytes,
                    localFilePath: savedPath,
                    readingId: 'hd_q_$localCacheKey',
                    speedMultiplier: speedMultiplier,
                  );
                  if (played) return true;
                }
              }
            }
          }
        } catch (e) {
          debugPrint('TutorVoiceService shared question HD audio fallback: $e');
        }
      }

      // 3) Lectura directa de respaldo desde `/audio_hd/{questionId}.mp3` si fue subido por Admin
      if (Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null) {
        try {
          final ref = FirebaseStorage.instance.ref('audio_hd/$safeId.mp3');
          final data = await ref.getData(4 * 1024 * 1024); // máx 4 MB
          if (data != null && data.isNotEmpty) {
            final savedPath =
                await HdAudioLocalCache.write('audio_hd', localCacheKey, data);
            final played = await _playAudioBytes(
              bytes: data,
              localFilePath: savedPath,
              readingId: 'hd_q_$localCacheKey',
              speedMultiplier: speedMultiplier,
            );
            if (played) return true;
          }
        } catch (e) {
          debugPrint('TutorVoiceService Storage /audio_hd/$safeId.mp3 fallback: $e');
        }
      }
    }

    if (fallbackText != null && fallbackText.trim().isNotEmpty) {
      await speak(
        fallbackText,
        force: force,
        readingId: 'q_$safeId',
        speedMultiplier: speedMultiplier,
      );
      return true;
    }
    return false;
  }

  /// Hash determinista ligero (FNV-1a 64-bit hex) para cachear MP3 de chat en vivo.
  static String _shortCacheHash(String input) {
    int hash = 0x811c9dc5;
    for (final unit in utf8.encode(input)) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return '${hash.toRadixString(16)}_${input.length}';
  }

  /// Pronuncia únicamente el nombre del estudiante de forma neutral con la voz
  /// masculina HD (`Orus`) en TODOS los planes, sintetizándolo una sola vez
  /// (~5-15 caracteres, costo insignificante) y guardándolo en caché permanente.
  static Future<bool> playCachedStudentNameNeutral(
    String studentName, {
    double speedMultiplier = 1.0,
    bool force = false,
  }) async {
    if (!enableCloudAiVoice || (!_isVoiceEnabled && !force) || _isTestBinding) {
      return false;
    }
    final cleanName = sanitizeStudentNameForNeutralSpeech(studentName);
    if (cleanName.isEmpty) return false;

    final cacheKey = 'name_male_${_shortCacheHash(cleanName.toLowerCase())}';

    // 1) Caché permanente en dispositivo (0 red, 0 caracteres en usos posteriores)
    final cachedBytes = await HdAudioLocalCache.read('audio_hd_name', cacheKey);
    if (cachedBytes != null && cachedBytes.isNotEmpty) {
      final localPath =
          await HdAudioLocalCache.getLocalFilePath('audio_hd_name', cacheKey);
      return _playAudioBytes(
        bytes: cachedBytes,
        localFilePath: localPath,
        readingId: cacheKey,
        speedMultiplier: speedMultiplier,
      );
    }

    // 2) Síntesis única en modo ligero `student_name` (solo el nombre, voz masculina neutral)
    if (Firebase.apps.isNotEmpty) {
      try {
        final fbUser = FirebaseAuth.instance.currentUser;
        final idToken = await fbUser?.getIdToken();
        if (idToken != null && idToken.isNotEmpty) {
          final resp = await http
              .post(
                Uri.parse(_chirpTtsFunctionUrl),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer $idToken',
                },
                body: json.encode({
                  'text': cleanName,
                  'mode': 'student_name',
                  'persona': 'male',
                }),
              )
              .timeout(const Duration(seconds: 12));

          if (resp.statusCode == 200) {
            final decoded = json.decode(resp.body);
            if (decoded is Map<String, dynamic>) {
              final b64 = decoded['audioBase64']?.toString() ?? '';
              if (b64.isNotEmpty) {
                final bytes = base64Decode(b64);
                final savedPath = await HdAudioLocalCache.write(
                  'audio_hd_name',
                  cacheKey,
                  bytes,
                );
                return await _playAudioBytes(
                  bytes: bytes,
                  localFilePath: savedPath,
                  readingId: cacheKey,
                  speedMultiplier: speedMultiplier,
                );
              }
            }
          }
        }
      } catch (e) {
        debugPrint('TutorVoiceService student_name cache fallback: $e');
      }
    }
    return false;
  }

  /// Reproduce voz precargada/compartida del onboarding disponible en TODOS los planes
  /// (desde el Plan Gratuito 0 Bs):
  /// 1) Si `studentName` está presente, reproduce primero el nombre neutral cacheado.
  /// 2) Busca MP3 empaquetado (`assets/sounds/tutorial_<key>.mp3`) -> caché local
  ///    (`audio_hd_onboarding`) -> Cloud Storage compartido vía `onboarding_shared`
  ///    (se genera UNA sola vez para toda la app y luego cuesta $0).
  /// 3) Respaldo seguro a la voz entusiasta del dispositivo ($0) si no hay red.
  static Future<void> playPreloadedWithName({
    required String assetKey,
    String? studentName,
    String? fallbackText,
    bool force = false,
  }) async {
    if (!_isVoiceEnabled && !force) return;
    final safeKey = assetKey.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final assetPath = 'sounds/tutorial_$safeKey.mp3';

    bool hasPreloadedAsset = false;
    try {
      await rootBundle.load('assets/$assetPath');
      hasPreloadedAsset = true;
    } catch (_) {
      hasPreloadedAsset = false;
    }

    if (hasPreloadedAsset) {
      if (studentName != null && studentName.trim().isNotEmpty) {
        await playCachedStudentNameNeutral(studentName, force: force);
      }
      await playTutorialAssetOrFallback(
        safeKey,
        fallbackText: fallbackText,
        force: force,
      );
      return;
    }

    // Modo `onboarding_shared`: disponible para TODOS los planes (0 Bs en adelante)
    // y guardado una sola vez en Cloud Storage (`audio_hd_onboarding/<safeKey>.mp3`).
    final isSharedOnboardingKey =
        RegExp(r'^(welcome|kai)_onboarding_[a-z0-9_]{1,48}$').hasMatch(safeKey);
    final cleanStaticText =
        fallbackText != null ? sanitizeForSpeech(fallbackText) : '';

    if (enableCloudAiVoice &&
        isSharedOnboardingKey &&
        cleanStaticText.isNotEmpty &&
        !_isTestBinding) {
      if (studentName != null && studentName.trim().isNotEmpty) {
        await playCachedStudentNameNeutral(studentName, force: force);
      }

      // 1) Caché local del dispositivo
      final cachedBytes =
          await HdAudioLocalCache.read('audio_hd_onboarding', safeKey);
      if (cachedBytes != null && cachedBytes.isNotEmpty) {
        final localPath = await HdAudioLocalCache.getLocalFilePath(
          'audio_hd_onboarding',
          safeKey,
        );
        final played = await _playAudioBytes(
          bytes: cachedBytes,
          localFilePath: localPath,
          readingId: 'onb_$safeKey',
        );
        if (played) return;
      }

      // 2) Caché compartida en Cloud Storage vía Cloud Function (`onboarding_shared`)
      if (Firebase.apps.isNotEmpty) {
        try {
          final fbUser = FirebaseAuth.instance.currentUser;
          final idToken = await fbUser?.getIdToken();
          if (idToken != null && idToken.isNotEmpty) {
            final resp = await http
                .post(
                  Uri.parse(_chirpTtsFunctionUrl),
                  headers: {
                    'Content-Type': 'application/json',
                    'Authorization': 'Bearer $idToken',
                  },
                  body: json.encode({
                    'text': cleanStaticText,
                    'mode': 'onboarding_shared',
                    'cacheKey': safeKey,
                    'persona': 'male',
                  }),
                )
                .timeout(const Duration(seconds: 15));

            if (resp.statusCode == 200) {
              final decoded = json.decode(resp.body);
              if (decoded is Map<String, dynamic>) {
                final b64 = decoded['audioBase64']?.toString() ?? '';
                if (b64.isNotEmpty) {
                  final bytes = base64Decode(b64);
                  final savedPath = await HdAudioLocalCache.write(
                    'audio_hd_onboarding',
                    safeKey,
                    bytes,
                  );
                  final played = await _playAudioBytes(
                    bytes: bytes,
                    localFilePath: savedPath,
                    readingId: 'onb_$safeKey',
                  );
                  if (played) return;
                }
              }
            }
          }
        } catch (e) {
          debugPrint('TutorVoiceService onboarding_shared fallback: $e');
        }
      }
    }

    if (fallbackText != null && fallbackText.trim().isNotEmpty) {
      await speak(fallbackText, force: force, readingId: 'tutorial_$safeKey');
    }
  }

  /// Motor de voz híbrido BAJO DEMANDA para respuestas en vivo de la IA (solo al pulsar "Escuchar"):
  /// - Gratuito (Plan 0) y Básico (Plan 19): TTS nativo entusiasta del dispositivo ($0).
  /// - Completo y Tutor Premium: caché local -> Cloud Function `synthesizeChirpTts` (Chirp 3 HD,
  ///   MP3 ligero mono con caché compartida en Cloud Storage) sumando costo por caracteres
  ///   al `costUsd` del ciclo -> caché local.
  /// - [voiceGenderOverride] solo debe enviarse desde el Lienzo cuando cambia el ícono de
  ///   género del avatar (`'female'` o `'male'`); en el resto del sistema siempre es `'male'`.
  static Future<void> speakLiveAiOnDemand({
    required String text,
    required AccessTier tier,
    String? readingId,
    String? questionId,
    double speedMultiplier = 1.0,
    String? voiceGenderOverride,
    void Function(double usedPercent)? onQuotaUpdated,
  }) async {
    final clean = sanitizeForSpeech(text);
    if (clean.isEmpty) return;

    final policy = AiPlanQuotaPolicy.forTier(tier);
    if (!enableCloudAiVoice || !policy.hasHdVoice || _isTestBinding) {
      await speak(
        clean,
        force: true,
        readingId: readingId,
        speedMultiplier: speedMultiplier,
      );
      return;
    }

    final personaKey = resolveVoiceGender(genderOverride: voiceGenderOverride);
    final cacheKey = 'chirp_${personaKey}_${_shortCacheHash(clean)}';

    // 1) Caché local (evita llamar dos veces a Chirp 3 HD por la misma respuesta)
    final cachedBytes = await HdAudioLocalCache.read('audio_hd_live', cacheKey);
    if (cachedBytes != null && cachedBytes.isNotEmpty) {
      final localPath =
          await HdAudioLocalCache.getLocalFilePath('audio_hd_live', cacheKey);
      final played = await _playAudioBytes(
        bytes: cachedBytes,
        localFilePath: localPath,
        readingId: readingId ?? cacheKey,
        speedMultiplier: speedMultiplier,
      );
      if (played) return;
    }

    // 2) Generación bajo demanda vía Cloud Function `synthesizeChirpTts`
    if (Firebase.apps.isNotEmpty) {
      try {
        final fbUser = FirebaseAuth.instance.currentUser;
        final idToken = await fbUser?.getIdToken();
        if (idToken != null && idToken.isNotEmpty) {
          final resp = await http
              .post(
                Uri.parse(_chirpTtsFunctionUrl),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer $idToken',
                },
                body: json.encode({
                  'text': clean,
                  'persona': personaKey,
                  if (questionId != null && questionId.trim().isNotEmpty)
                    'questionId': questionId.trim(),
                  'speakingRate': speedMultiplier.clamp(0.75, 1.35),
                }),
              )
              .timeout(const Duration(seconds: 25));

          if (resp.statusCode == 200) {
            final decoded = json.decode(resp.body);
            if (decoded is Map<String, dynamic>) {
              final quota = decoded['quota'];
              if (quota is Map && quota['usedPercent'] is num) {
                onQuotaUpdated?.call((quota['usedPercent'] as num).toDouble());
              }
              final b64 = decoded['audioBase64']?.toString() ?? '';
              if (b64.isNotEmpty) {
                final bytes = base64Decode(b64);
                final savedPath = await HdAudioLocalCache.write(
                  'audio_hd_live',
                  cacheKey,
                  bytes,
                );
                final played = await _playAudioBytes(
                  bytes: bytes,
                  localFilePath: savedPath,
                  readingId: readingId ?? cacheKey,
                  speedMultiplier: speedMultiplier,
                );
                if (played) return;
              }
            }
          }
        }
      } catch (e) {
        debugPrint('TutorVoiceService synthesizeChirpTts fallback a TTS nativo: $e');
      }
    }

    // Fallback seguro a TTS nativo ($0) si no hay red o se agotó la energía
    await speak(
      clean,
      force: true,
      readingId: readingId,
      speedMultiplier: speedMultiplier,
    );
  }

  /// Detiene inmediatamente el habla de KAI (tanto TTS nativo como reproductor MP3 HD)
  static Future<void> stop() async {
    _speakSessionId++;
    _isMultiChunkActive = false;
    _completeCurrentChunk();
    _completeCurrentAudio();
    isSpeaking.value = false;
    activeReadingId.value = null;
    try {
      await _audioPlayer?.stop();
    } catch (_) {}
    if (_tts == null || _platformUnavailable) return;
    try {
      await _tts!.stop();
    } catch (_) {}
  }

  @visibleForTesting
  static void resetForTesting() {
    _speakSessionId++;
    _isMultiChunkActive = false;
    _completeCurrentChunk();
    _completeCurrentAudio();
    _isInitialized = false;
    _platformUnavailable = false;
    _isVoiceEnabled = true;
    _activePersona = TutorPersona.profeBuho;
    isSpeaking.value = false;
    activeReadingId.value = null;
    voiceEnabledNotifier.value = true;
  }
}
