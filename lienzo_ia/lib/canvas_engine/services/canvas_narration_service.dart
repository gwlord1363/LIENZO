import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../utils/math_text_sanitizer.dart';
import 'user_avatar_preference_service.dart';

/// Servicio robusto de narración hablada (Text-to-Speech) en español
/// para el **Lienzo IA** (Android y Web Speech API).
///
/// Protecciones contra `[object SpeechSynthesisErrorEvent]` en Web:
/// - **Compuerta de interacción del usuario (`markUserInteraction`)**: en Web
///   no invoca `speak()` antes del primer clic/toque (evita error `not-allowed`).
/// - **Cancelación controlada con debounce (120 ms)**: solo llama `stop()` si
///   había audio activo e ignora eventos esperados de `interrupted`/`canceled`.
/// - **Fallback automático de voz**: si la voz seleccionada falla al sintetizar,
///   cambia automáticamente a la voz base `es-ES` y reintenta una vez.
/// - **Coordinador exclusivo (`claimPlayback`)**: solo un video habla a la vez.
class CanvasNarrationService {
  CanvasNarrationService._();

  static final CanvasNarrationService instance = CanvasNarrationService._();

  FlutterTts? _tts;
  bool _initialized = false;
  bool _available = false;
  bool _hasUserInteraction = !kIsWeb;
  bool _usingFallbackVoice = false;
  bool _isCancelling = false;
  String _configuredVoiceGender = 'male';
  bool _avatarListenerAttached = false;

  int _sessionId = 0;
  bool _isSpeaking = false;
  bool _isStarting = false;
  bool _isMultiChunkActive = false;
  Completer<void>? _chunkCompleter;
  String _lastCleanText = '';
  double _lastSpeed = 1.0;

  void _completeCurrentChunk() {
    final c = _chunkCompleter;
    _chunkCompleter = null;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  VoidCallback? _onStart;
  VoidCallback? _onComplete;
  void Function(int start, int end)? _onProgress;

  // Coordinador global de reproductor activo (evita que 2 videos se pisen)
  String? _activeOwnerId;
  VoidCallback? _activeEvictCallback;

  /// Delegado opcional de reproducción HD bajo demanda (inyectado desde la app
  /// principal para planes Completo/Tutor VIP: Storage `/audio_hd/` o Chirp 3 HD).
  /// Debe retornar `true` si reprodujo el audio HD o `false` para caer a TTS nativo ($0).
  /// [voiceGender] refleja el ícono del avatar del Lienzo (`'female'` o `'male'`).
  Future<bool> Function({
    required String text,
    required String ownerId,
    required double speed,
    required String voiceGender,
  })? hdSpeakDelegate;

  /// Callback opcional para detener el reproductor HD externo cuando se llama `stop()`.
  Future<void> Function()? hdStopDelegate;

  /// Notificador reactivo del propietario que está hablando actualmente
  /// (permite mostrar botones "Escuchar / Detener" en mensajes y lecturas de KAI).
  final ValueNotifier<String?> activeSpeakerNotifier =
      ValueNotifier<String?>(null);

  bool get isSpeaking => _isSpeaking;
  bool get isBusy => _isSpeaking || _isStarting;
  bool get hasUserInteraction => _hasUserInteraction;
  String? get activeOwnerId => _activeOwnerId;

  /// Registra que el usuario ya interactuó con la app (desbloquea audio en Web).
  void markUserInteraction() {
    _hasUserInteraction = true;
  }

  /// Reclama el foco exclusivo de reproducción/audio para [ownerId].
  /// Cualquier video anterior en el chat recibe [onEvicted] para pausarse
  /// inmediatamente y liberar CPU + audio.
  void claimPlayback(String ownerId, {required VoidCallback onEvicted}) {
    if (_activeOwnerId != null && _activeOwnerId != ownerId) {
      final prevEvict = _activeEvictCallback;
      _activeOwnerId = ownerId;
      _activeEvictCallback = onEvicted;
      stop();
      prevEvict?.call();
    } else {
      _activeOwnerId = ownerId;
      _activeEvictCallback = onEvicted;
    }
  }

  /// Libera el foco cuando el widget se desmonta o pausa.
  void releasePlayback(String ownerId) {
    if (_activeOwnerId == ownerId) {
      _activeOwnerId = null;
      _activeEvictCallback = null;
      stop();
    }
  }

  /// Resuelve el género de voz en el Lienzo según el ícono de avatar:
  /// - `'female'` -> voz femenina
  /// - `'male'` o `'robot'` -> voz masculina (predeterminada del sistema)
  @visibleForTesting
  static String resolveVoiceGenderForCanvas(String avatarGender) {
    final normalized = avatarGender.trim().toLowerCase();
    if (normalized == 'female' || normalized == 'femenino') {
      return 'female';
    }
    return 'male';
  }

  String get activeVoiceGender => resolveVoiceGenderForCanvas(
        UserAvatarPreferenceService.instance.userAvatarGender,
      );

  void _attachAvatarGenderListener() {
    if (_avatarListenerAttached) return;
    _avatarListenerAttached = true;
    UserAvatarPreferenceService.instance.avatarNotifier.addListener(() {
      final targetGender = activeVoiceGender;
      if (targetGender == _configuredVoiceGender) return;
      _configuredVoiceGender = targetGender;
      final tts = _tts;
      if (tts != null && _available && !_usingFallbackVoice) {
        unawaited(_selectBestSpanishVoice(tts, isFemale: targetGender == 'female'));
      }
    });
  }

  Future<void> _ensureInitialized() async {
    _attachAvatarGenderListener();
    if (_initialized) {
      final targetGender = activeVoiceGender;
      if (targetGender != _configuredVoiceGender &&
          _tts != null &&
          _available &&
          !_usingFallbackVoice) {
        _configuredVoiceGender = targetGender;
        await _selectBestSpanishVoice(
          _tts!,
          isFemale: targetGender == 'female',
        );
      }
      return;
    }
    _initialized = true;
    try {
      final tts = FlutterTts();
      _tts = tts;

      await tts.setLanguage('es-US');
      await tts.setVolume(1.0);
      _configuredVoiceGender = activeVoiceGender;
      await tts.setPitch(_configuredVoiceGender == 'female' ? 1.05 : 1.0);

      // Selecciona la voz masculina/femenina en español más natural
      if (!_usingFallbackVoice) {
        await _selectBestSpanishVoice(
          tts,
          isFemale: _configuredVoiceGender == 'female',
        );
      }

      tts.setStartHandler(() {
        _isCancelling = false;
        _isStarting = false;
        _isSpeaking = true;
        activeSpeakerNotifier.value = _activeOwnerId;
        _onStart?.call();
      });

      tts.setProgressHandler((String text, int start, int end, String word) {
        _onProgress?.call(start, end);
      });

      tts.setCompletionHandler(() {
        _isCancelling = false;
        _completeCurrentChunk();
        if (_isMultiChunkActive) return;
        _isStarting = false;
        _isSpeaking = false;
        activeSpeakerNotifier.value = null;
        final cb = _onComplete;
        _onComplete = null;
        _onProgress = null;
        cb?.call();
      });

      tts.setCancelHandler(() {
        _isCancelling = false;
        _completeCurrentChunk();
        if (!_isStarting && !_isMultiChunkActive) {
          _isSpeaking = false;
          activeSpeakerNotifier.value = null;
        }
      });

      tts.setErrorHandler((dynamic err) {
        final msg = (err ?? '').toString().toLowerCase();
        _completeCurrentChunk();
        // Ignora silenciosamente errores esperados al cancelar/interrumpir en Web
        if (_isCancelling ||
            msg.contains('interrupted') ||
            msg.contains('canceled') ||
            msg.contains('cancelled')) {
          _isCancelling = false;
          if (!_isStarting && !_isMultiChunkActive) _isSpeaking = false;
          return;
        }

        // Si la voz elegida falló, intenta una vez con la voz base es-ES
        if (!_usingFallbackVoice &&
            !msg.contains('not-allowed') &&
            _lastCleanText.isNotEmpty) {
          _usingFallbackVoice = true;
          _retryWithFallbackVoice();
          return;
        }

        _isMultiChunkActive = false;
        _isStarting = false;
        _isSpeaking = false;
        activeSpeakerNotifier.value = null;
        final cb = _onComplete;
        _onComplete = null;
        _onProgress = null;
        cb?.call();
      });

      _available = true;
    } catch (_) {
      _tts = null;
      _available = false;
    }
  }

  @visibleForTesting
  static Map<String, String>? pickBestSpanishVoice(
    List<Map<String, String>> voices, {
    required bool isFemale,
  }) {
    const maleHints = [
      'esd',
      'esb',
      'eef',
      'eed',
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
      'esf',
      'esc',
      'eea',
      'eec',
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

    Map<String, String>? bestVoice;
    int bestScore = -9999;

    for (final v in voices) {
      final locale = (v['locale'] ?? '').toString();
      final lowerLocale = locale.toLowerCase();
      final name = (v['name'] ?? '').toString();
      final lowerName = name.toLowerCase();

      if (!lowerLocale.startsWith('es') && !lowerName.contains('spanish')) {
        continue;
      }

      int score = 10;
      if (lowerName.contains('natural') || lowerName.contains('neural')) {
        score += 100;
      }
      if (lowerName.contains('local') || lowerName.contains('offline')) {
        score += 65; // Priorizar voces offline locales sin latencia
      }
      if (lowerName.contains('online')) score += 25;
      if (lowerName.contains('google')) score += 55;
      if (lowerName.contains('wavenet') || lowerName.contains('enhanced')) {
        score += 60;
      }

      final targetHints = isFemale ? femaleHints : maleHints;
      final oppositeHints = isFemale ? maleHints : femaleHints;
      if (targetHints.any((h) => lowerName.contains(h))) score += 45;
      if (oppositeHints.any((h) => lowerName.contains(h))) score -= 35;

      if (lowerLocale.contains('mx') ||
          lowerLocale.contains('419') ||
          lowerLocale.contains('us') ||
          lowerLocale.contains('bo') ||
          lowerLocale.contains('co')) {
        score += 18;
      }
      if (lowerName.contains('espeak') ||
          lowerName.contains('compact') ||
          lowerName.contains('pico') ||
          lowerName.contains('svox')) {
        score -= 55;
      }

      if (score > bestScore) {
        bestScore = score;
        bestVoice = {
          'name': name,
          'locale': locale.isNotEmpty ? locale : 'es-US',
        };
      }
    }

    return bestVoice;
  }

  Future<void> _selectBestSpanishVoice(
    FlutterTts tts, {
    required bool isFemale,
  }) async {
    try {
      final rawVoices = await tts.getVoices;
      if (rawVoices is! List || rawVoices.isEmpty) return;

      final normalizedVoices = rawVoices
          .whereType<Map>()
          .map(
            (v) => v.map((k, val) => MapEntry(k.toString(), val.toString())),
          )
          .toList();

      final bestVoice = pickBestSpanishVoice(
        normalizedVoices,
        isFemale: isFemale,
      );

      if (bestVoice != null) {
        await tts.setVoice(bestVoice);
      }
    } catch (_) {
      // Fallback silencioso a es-US/es-ES por defecto
    }
  }

  Future<void> _retryWithFallbackVoice() async {
    final tts = _tts;
    final retrySession = _sessionId;
    final text = _lastCleanText;
    if (tts == null || text.isEmpty) return;

    try {
      await tts.setLanguage('es-ES');
      final rate = kIsWeb
          ? (_lastSpeed == 1.5 ? 1.20 : 0.96)
          : (_lastSpeed == 1.5 ? 0.60 : 0.48);
      await tts.setSpeechRate(rate);
      await tts.setPitch(1.0);
      if (retrySession != _sessionId) return;
      await tts.speak(text);
    } catch (_) {
      if (retrySession == _sessionId) {
        _isStarting = false;
        _isSpeaking = false;
        final cb = _onComplete;
        _onComplete = null;
        cb?.call();
      }
    }
  }

  /// Lee en voz alta el texto de la escena solo si:
  /// 1) [ownerId] sigue siendo el reproductor activo,
  /// 2) el texto no está vacío, y
  /// 3) en Web, el usuario ya realizó al menos una interacción previa.
  Future<int> speak(
    String rawText, {
    required String ownerId,
    double speed = 1.0,
    VoidCallback? onStart,
    VoidCallback? onComplete,
    void Function(int start, int end)? onProgress,
  }) async {
    if (_activeOwnerId != null && _activeOwnerId != ownerId) {
      return _sessionId;
    }

    final clean = _prepareTextForSpeech(rawText);
    if (clean.isEmpty) {
      return _sessionId;
    }

    // En Web evita disparar SpeechSynthesisErrorEvent ('not-allowed') antes del primer gesto
    if (kIsWeb && !_hasUserInteraction) {
      return _sessionId;
    }

    final mySession = ++_sessionId;
    _lastCleanText = clean;
    _lastSpeed = speed;

    // Si hay delegado de Voz HD activo (planes Completo/Tutor VIP), intentar primero
    if (hdSpeakDelegate != null) {
      try {
        _isStarting = true;
        activeSpeakerNotifier.value = ownerId;
        onStart?.call();
        final handled = await hdSpeakDelegate!(
          text: clean,
          ownerId: ownerId,
          speed: speed,
          voiceGender: activeVoiceGender,
        );
        if (handled) {
          if (mySession == _sessionId) {
            _isStarting = false;
            _isSpeaking = false;
            activeSpeakerNotifier.value = null;
            onComplete?.call();
          }
          return mySession;
        }
      } catch (_) {
        // Fallback silencioso a TTS nativo ($0)
      } finally {
        if (mySession == _sessionId) {
          _isStarting = false;
        }
      }
      if (mySession != _sessionId) return mySession;
    }

    await _ensureInitialized();
    final tts = _tts;
    if (!_available || tts == null || mySession != _sessionId) {
      return mySession;
    }

    try {
      final wasBusy = _isSpeaking || _isStarting;
      _isStarting = true;
      _isSpeaking = false;
      _onStart = null;
      _onComplete = null;
      _onProgress = null;

      // Solo cancela la cola si había una locución activa y espera debounce seguro
      if (wasBusy) {
        _isCancelling = true;
        await tts.stop();
        await Future<void>.delayed(const Duration(milliseconds: 120));
        _isCancelling = false;
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }

      if (mySession != _sessionId) return mySession;

      _onStart = () {
        if (mySession == _sessionId) onStart?.call();
      };
      _onComplete = () {
        if (mySession == _sessionId) onComplete?.call();
      };
      _onProgress = (s, e) {
        if (mySession == _sessionId) onProgress?.call(s, e);
      };

      final rate = kIsWeb
          ? (speed == 1.5 ? 1.24 : (speed == 1.25 ? 1.12 : 1.02))
          : (speed == 1.5 ? 0.62 : (speed == 1.25 ? 0.56 : 0.50));
      await tts.setSpeechRate(rate);
      await tts.setPitch(_configuredVoiceGender == 'female' ? 1.05 : 1.0);
      await tts.setVolume(1.0);

      // Divide respuestas largas en oraciones naturales para leer de inicio a fin sin trabarse
      final chunks = MathTextSanitizer.splitIntoNaturalSpeechChunks(
        clean,
        maxChunkChars: 220,
      );
      if (chunks.length <= 1) {
        _isMultiChunkActive = false;
        await tts.speak(chunks.isEmpty ? clean : chunks.first);
      } else {
        _isMultiChunkActive = true;
        _isSpeaking = true;
        activeSpeakerNotifier.value = ownerId;
        var startedNotified = false;
        for (int i = 0; i < chunks.length; i++) {
          if (mySession != _sessionId) break;
          final chunk = chunks[i];
          final completer = Completer<void>();
          _chunkCompleter = completer;

          if (!startedNotified) {
            startedNotified = true;
            _onStart?.call();
          }
          await tts.speak(chunk);
          if (mySession != _sessionId) break;

          final estimatedMs = (chunk.length * 95).clamp(2400, 30000);
          await completer.future.timeout(
            Duration(milliseconds: estimatedMs),
            onTimeout: () {},
          );
          if (mySession != _sessionId) break;

          if (i < chunks.length - 1) {
            await Future<void>.delayed(const Duration(milliseconds: 90));
          }
        }
        if (mySession == _sessionId) {
          _isMultiChunkActive = false;
          _isStarting = false;
          _isSpeaking = false;
          if (activeSpeakerNotifier.value == ownerId) {
            activeSpeakerNotifier.value = null;
          }
          final cb = _onComplete;
          _onComplete = null;
          _onProgress = null;
          cb?.call();
        }
      }
    } catch (_) {
      if (mySession == _sessionId) {
        _isMultiChunkActive = false;
        _completeCurrentChunk();
        _isCancelling = false;
        _isStarting = false;
        _isSpeaking = false;
        if (activeSpeakerNotifier.value == ownerId) {
          activeSpeakerNotifier.value = null;
        }
      }
    }
    return mySession;
  }

  /// Lee en voz alta cualquier mensaje o historia completa en bloques naturales
  /// (si [ownerId] ya está hablando, lo detiene).
  Future<void> toggleReadMessage({
    required String ownerId,
    required String text,
    double speed = 1.0,
  }) async {
    markUserInteraction();
    if (activeSpeakerNotifier.value == ownerId && (_isSpeaking || _isStarting)) {
      await stop();
      return;
    }
    claimPlayback(ownerId, onEvicted: () {});
    activeSpeakerNotifier.value = ownerId;
    await speak(
      text,
      ownerId: ownerId,
      speed: speed,
      onStart: () => activeSpeakerNotifier.value = ownerId,
      onComplete: () {
        if (activeSpeakerNotifier.value == ownerId) {
          activeSpeakerNotifier.value = null;
        }
      },
    );
  }

  /// Detiene cualquier narración activa e invalida sesiones previas.
  Future<void> stop() async {
    _sessionId++;
    final hadActiveSpeech = _isSpeaking || _isStarting || _isMultiChunkActive;
    _isMultiChunkActive = false;
    _completeCurrentChunk();
    _isStarting = false;
    _isSpeaking = false;
    activeSpeakerNotifier.value = null;
    _onStart = null;
    _onComplete = null;
    _onProgress = null;
    if (hdStopDelegate != null) {
      try {
        await hdStopDelegate!.call();
      } catch (_) {}
    }
    if (!hadActiveSpeech) return;

    _isCancelling = true;
    try {
      await _tts?.stop();
    } catch (_) {
      // Ignorar en entornos sin canal nativo.
    } finally {
      Future<void>.delayed(const Duration(milliseconds: 120), () {
        _isCancelling = false;
      });
    }
  }

  static String _prepareTextForSpeech(String text) {
    return MathTextSanitizer.toNaturalSpanishSpeech(text);
  }
}
