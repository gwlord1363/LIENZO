import 'package:flutter/foundation.dart';
import 'canvas_sfx_backend_stub.dart'
    if (dart.library.js_interop) 'canvas_sfx_backend_web.dart';

/// Servicio ligero de efectos de sonido (SFX sintetizados / Web Audio API)
/// para micro-feedback educativo en el **Lienzo IA**.
///
/// - **Sin archivos MP3 externos**: sintetiza tonos sutiles en Web Audio API y
///   usa sonidos/háptica del sistema en móvil/escritorio con fallback seguro.
/// - **Control independiente**: puede silenciarse/activarse con [toggle] o
///   [setEnabled] sin afectar la voz narrada.
class CanvasSfxService {
  CanvasSfxService._();

  static final CanvasSfxService instance = CanvasSfxService._();

  final PlatformSfxBackend _backend = PlatformSfxBackend();
  final ValueNotifier<bool> enabledNotifier = ValueNotifier<bool>(true);

  bool _hasUserInteraction = !kIsWeb;

  bool get enabled => enabledNotifier.value;
  bool get hasUserInteraction => _hasUserInteraction;

  void markUserInteraction() {
    _hasUserInteraction = true;
  }

  void setEnabled(bool value) {
    enabledNotifier.value = value;
  }

  bool toggle() {
    final next = !enabledNotifier.value;
    enabledNotifier.value = next;
    if (next) {
      markUserInteraction();
      playPop();
    }
    return next;
  }

  bool get _canPlay => enabled && (!kIsWeb || _hasUserInteraction);

  /// Sonido `pop` suave cuando aparecen los elementos principales de una escena.
  void playPop() {
    if (!_canPlay) return;
    _backend.playPop();
  }

  /// Sonido `whoosh` ligero al cambiar de escena (`1/4 -> 2/4`).
  void playWhoosh() {
    if (!_canPlay) return;
    _backend.playWhoosh();
  }

  /// Acorde corto de éxito (`chime`) al llegar a la escena final resuelta.
  void playChime() {
    if (!_canPlay) return;
    _backend.playChime();
  }
}
