import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Backend Web Audio API sintetizado (0 bytes de MP3 externos).
/// Genera tonos cortos, suaves y agradables (`pop`, `whoosh`, `chime`)
/// usando osciladores y envolventes exponenciales con protección total de errores.
class PlatformSfxBackend {
  JSObject? _audioCtx;

  JSObject? _ensureContext() {
    try {
      if (_audioCtx == null) {
        final ctor = globalContext.getProperty<JSAny?>('AudioContext'.toJS) ??
            globalContext.getProperty<JSAny?>('webkitAudioContext'.toJS);
        if (ctor.isA<JSFunction>()) {
          _audioCtx = (ctor as JSFunction).callAsConstructor<JSObject>();
        }
      }
      final ctx = _audioCtx;
      if (ctx == null) return null;
      final state = ctx.getProperty<JSString?>('state'.toJS)?.toDart;
      if (state == 'suspended') {
        ctx.callMethod<JSAny?>('resume'.toJS);
      }
      return ctx;
    } catch (_) {
      return null;
    }
  }

  /// `pop` suave al aparecer los elementos principales de una escena.
  void playPop() {
    try {
      final ctx = _ensureContext();
      if (ctx == null) return;
      final now = _currentTime(ctx);
      _scheduleTone(
        ctx,
        type: 'sine',
        startFreq: 420.0,
        endFreq: 690.0,
        startTime: now,
        duration: 0.075,
        peakGain: 0.085,
      );
    } catch (_) {}
  }

  /// `whoosh` ligero al cambiar de escena (`1/4 -> 2/4`).
  void playWhoosh() {
    try {
      final ctx = _ensureContext();
      if (ctx == null) return;
      final now = _currentTime(ctx);
      _scheduleTone(
        ctx,
        type: 'triangle',
        startFreq: 240.0,
        endFreq: 540.0,
        startTime: now,
        duration: 0.09,
        peakGain: 0.055,
      );
      _scheduleTone(
        ctx,
        type: 'sine',
        startFreq: 520.0,
        endFreq: 310.0,
        startTime: now + 0.05,
        duration: 0.09,
        peakGain: 0.045,
      );
    } catch (_) {}
  }

  /// `chime` / acorde corto de éxito al llegar a la escena final resuelta.
  void playChime() {
    try {
      final ctx = _ensureContext();
      if (ctx == null) return;
      final now = _currentTime(ctx);
      const notes = [523.25, 659.25, 783.99, 1046.50]; // C5, E5, G5, C6
      for (int i = 0; i < notes.length; i++) {
        _scheduleTone(
          ctx,
          type: 'sine',
          startFreq: notes[i],
          endFreq: notes[i],
          startTime: now + i * 0.055,
          duration: 0.34,
          peakGain: i == notes.length - 1 ? 0.09 : 0.065,
        );
      }
    } catch (_) {}
  }

  double _currentTime(JSObject ctx) {
    final t = ctx.getProperty<JSNumber?>('currentTime'.toJS);
    return t?.toDartDouble ?? 0.0;
  }

  void _scheduleTone(
    JSObject ctx, {
    required String type,
    required double startFreq,
    required double endFreq,
    required double startTime,
    required double duration,
    required double peakGain,
  }) {
    final osc = ctx.callMethod<JSObject>('createOscillator'.toJS);
    final gain = ctx.callMethod<JSObject>('createGain'.toJS);
    final dest = ctx.getProperty<JSObject>('destination'.toJS);

    osc.setProperty('type'.toJS, type.toJS);
    final freqParam = osc.getProperty<JSObject>('frequency'.toJS);
    freqParam.callMethod<JSAny?>(
      'setValueAtTime'.toJS,
      startFreq.toJS,
      startTime.toJS,
    );
    if ((endFreq - startFreq).abs() > 0.5) {
      freqParam.callMethod<JSAny?>(
        'exponentialRampToValueAtTime'.toJS,
        endFreq.toJS,
        (startTime + duration).toJS,
      );
    }

    final gainParam = gain.getProperty<JSObject>('gain'.toJS);
    gainParam.callMethod<JSAny?>(
      'setValueAtTime'.toJS,
      0.0001.toJS,
      startTime.toJS,
    );
    gainParam.callMethod<JSAny?>(
      'linearRampToValueAtTime'.toJS,
      peakGain.toJS,
      (startTime + 0.014).toJS,
    );
    gainParam.callMethod<JSAny?>(
      'exponentialRampToValueAtTime'.toJS,
      0.0001.toJS,
      (startTime + duration).toJS,
    );

    osc.callMethod<JSAny?>('connect'.toJS, gain);
    gain.callMethod<JSAny?>('connect'.toJS, dest);
    osc.callMethod<JSAny?>('start'.toJS, startTime.toJS);
    osc.callMethod<JSAny?>('stop'.toJS, (startTime + duration + 0.02).toJS);
  }
}
