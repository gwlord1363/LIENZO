import 'package:flutter/services.dart';

/// Backend móvil / escritorio / test para efectos de sonido sutiles.
/// Utiliza sonidos/háptica nativos del sistema con fallback completamente seguro
/// sin requerir archivos MP3 pesados.
class PlatformSfxBackend {
  void playPop() {
    _safeRun(() {
      HapticFeedback.selectionClick();
      SystemSound.play(SystemSoundType.click);
    });
  }

  void playWhoosh() {
    _safeRun(() {
      HapticFeedback.lightImpact();
    });
  }

  void playChime() {
    _safeRun(() {
      HapticFeedback.mediumImpact();
      SystemSound.play(SystemSoundType.click);
    });
  }

  void _safeRun(void Function() fn) {
    try {
      fn();
    } catch (_) {
      // Fallback silencioso en plataformas o tests sin canal de plataforma.
    }
  }
}
