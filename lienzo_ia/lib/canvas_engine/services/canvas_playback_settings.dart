import 'package:flutter/foundation.dart';

/// Preferencias globales y reactivas de reproducción del **Lienzo IA**.
///
/// Centraliza los ajustes secundarios de video (Voz, Subtítulos CC y Velocidad)
/// para que puedan configurarse desde el menú de opciones sin saturar la barra
/// inferior de cada tarjeta de animación.
class CanvasPlaybackSettings {
  CanvasPlaybackSettings._();

  static final CanvasPlaybackSettings instance = CanvasPlaybackSettings._();

  final ValueNotifier<bool> voiceEnabledNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<bool> subtitlesEnabledNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<double> speedNotifier = ValueNotifier<double>(1.0);

  bool get voiceEnabled => voiceEnabledNotifier.value;
  bool get subtitlesEnabled => subtitlesEnabledNotifier.value;
  double get speed => speedNotifier.value;

  void setVoiceEnabled(bool enabled) {
    if (voiceEnabledNotifier.value != enabled) {
      voiceEnabledNotifier.value = enabled;
    }
  }

  void setSubtitlesEnabled(bool enabled) {
    if (subtitlesEnabledNotifier.value != enabled) {
      subtitlesEnabledNotifier.value = enabled;
    }
  }

  void setSpeed(double value) {
    final normalized = value.clamp(0.75, 2.0).toDouble();
    if ((speedNotifier.value - normalized).abs() > 0.01) {
      speedNotifier.value = normalized;
    }
  }

  void toggleVoice() => setVoiceEnabled(!voiceEnabled);

  void toggleSubtitles() => setSubtitlesEnabled(!subtitlesEnabled);

  void cycleSpeed() {
    if (speed < 1.2) {
      setSpeed(1.25);
    } else if (speed < 1.45) {
      setSpeed(1.5);
    } else {
      setSpeed(1.0);
    }
  }
}
