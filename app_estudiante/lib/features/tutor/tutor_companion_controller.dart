import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/feedback_service.dart';
import '../auth/user_model.dart';
import '../quiz/quiz_models.dart';
import 'tutor_mascot_widget.dart';
import 'tutor_voice_service.dart';

/// Identidad unificada del Tutor Robot 3D (sin género, basado en modelos `.glb`).
/// Se mantienen los valores del enum por compatibilidad interna, pero ambos
/// apuntan al único **Robo-Bot** neutro y simplificado.
enum TutorPersona {
  profeBuho,
  profeBuha;

  static const TutorPersona roboBot = TutorPersona.profeBuho;
  static const TutorPersona roboNova = TutorPersona.profeBuho;

  String get id => 'kai';

  String get displayName => 'KAI';

  String get roleLabel => 'Asistente IA de Kamui';

  String get voiceLabel => 'Voz Natural';

  String get sampleGreeting =>
      'Hola, soy KAI de Kamui. Toca cualquier opción o escríbeme si necesitas ayuda con un tema.';

  static TutorPersona fromString(String? raw) => TutorPersona.profeBuho;
}

/// Controlador global reactivo de Robo-Bot 3D omnipresente.
/// Incluye:
/// - `verificarRespuesta(bool esCorrecta)` con disparo instantáneo de animación 3D/Rive y audio.
/// - `actualizarRobotPorPlan(int nivelDePlan)` (`0 = Gratis`, `1 = Entrada`, `2 = Completo`, `3 = VIP IA`).
/// - Gestión de personalidad/voz, visibilidad rápida y ofertas contextuales con Gemini IA.
class TutorCompanionController extends ChangeNotifier {
  static const String _personaKey = 'tutor_persona_v1';
  static const String _hasChosenPersonaKey = 'has_chosen_tutor_persona_v1';
  static const String _visibleKey = 'tutor_overlay_visible_v1';

  TutorPersona _persona = TutorPersona.profeBuho;
  bool _hasChosenPersona = false;
  bool _isVisible = true;
  bool _isInitialized = false;

  /// Nivel visual de evolución del Robot 3D:
  /// 0 = Gratis (Guía Básico), 1 = Entrada (Compañero de Pruebas),
  /// 2 = Completo (Tutor Multifuncional), 3 = VIP (Súper Tutor con IA)
  int _robotPlanLevel = 0;
  int _reactionRevision = 0;
  bool? _lastAnswerWasCorrect;

  TutorMascotState _currentMood = TutorMascotState.neutral;
  String? _floatingPrompt;
  bool _isGlowing = false;
  QuestionModel? _activeQuestion;
  String? _activeSelectedOption;

  TutorPersona get persona => _persona;
  bool get hasChosenPersona => _hasChosenPersona;
  bool get isVisible => _isVisible;
  bool get isInitialized => _isInitialized;
  int get robotPlanLevel => _robotPlanLevel;
  int get reactionRevision => _reactionRevision;
  bool? get lastAnswerWasCorrect => _lastAnswerWasCorrect;
  TutorMascotState get currentMood => _currentMood;
  String? get floatingPrompt => _floatingPrompt;
  bool get isGlowing => _isGlowing;
  QuestionModel? get activeQuestion => _activeQuestion;
  String? get activeSelectedOption => _activeSelectedOption;

  TutorCompanionController() {
    loadPreferences();
  }

  /// Convierte cualquier [AccessTier] en su nivel de evolución 3D (`0..3`).
  static int planLevelFromTier(AccessTier tier) {
    switch (tier) {
      case AccessTier.free:
        return 0;
      case AccessTier.mensual20Bs:
        return 1;
      case AccessTier.vitalicio50Bs:
        return 2;
      case AccessTier.tutorVip:
        return 3;
    }
  }

  /// Etiqueta descriptiva oficial para cada nivel de evolución de Robo-Bot 3D.
  static String planTitleForLevel(int level) {
    switch (level.clamp(0, 3)) {
      case 0:
        return 'El Guía Básico';
      case 1:
        return 'El Compañero de Pruebas';
      case 2:
        return 'El Tutor Multifuncional';
      case 3:
      default:
        return 'El Súper Tutor';
    }
  }

  /// Cambia el aspecto del tutor según el Plan del estudiante:
  /// `0 = Gratis (Básico)`, `1 = Entrada (19 Bs)`, `2 = Completo (50 Bs)`, `3 = VIP (Tutor IA)`.
  void actualizarRobotPorPlan(int nivelDePlan) {
    final clamped = nivelDePlan.clamp(0, 3);
    if (_robotPlanLevel != clamped) {
      _robotPlanLevel = clamped;
      notifyListeners();
    }
  }

  /// Sincroniza el aspecto 3D de Robo-Bot directamente con el [AccessTier] actual.
  void syncRobotWithTier(AccessTier tier) {
    actualizarRobotPorPlan(planLevelFromTier(tier));
  }

  /// Verifica la respuesta de un cuestionario activando instantáneamente la animación
  /// 3D / Rive ("Celebración/Bien hecho" o "Intentar de nuevo") y el efecto de sonido.
  void verificarRespuesta(
    bool esCorrecta, {
    int streak = 1,
    int? secondsSpent,
    QuestionModel? question,
    String? selectedOption,
    bool playSound = true,
  }) {
    _reactionRevision++;
    _lastAnswerWasCorrect = esCorrecta;

    if (esCorrecta) {
      if (playSound) {
        if (streak > 0 && streak % 3 == 0) {
          FeedbackService.reproducirSonido('streak.wav');
        } else {
          FeedbackService.reproducirSonido('victoria.mp3');
        }
      }

      if (secondsSpent != null && secondsSpent <= 3 && question != null) {
        triggerImpulsivityDoubt(
          secondsSpent: secondsSpent,
          question: question,
          selectedOption: selectedOption,
          wasWrong: false,
        );
      } else {
        triggerCorrectAnswer(streak: streak);
      }
    } else {
      if (playSound) {
        FeedbackService.reproducirSonido('error.mp3');
      }

      if (secondsSpent != null && secondsSpent <= 5 && question != null) {
        triggerImpulsivityDoubt(
          secondsSpent: secondsSpent,
          question: question,
          selectedOption: selectedOption,
          wasWrong: true,
        );
      } else if (question != null && selectedOption != null) {
        triggerWrongAnswerOffer(
          question: question,
          selectedOption: selectedOption,
        );
      } else {
        _currentMood = TutorMascotState.dudando;
        _isGlowing = true;
        _floatingPrompt = 'Intenta nuevamente paso a paso';
        notifyListeners();
      }
    }
  }

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _persona = TutorPersona.fromString(prefs.getString(_personaKey));
      _hasChosenPersona = prefs.getBool(_hasChosenPersonaKey) ?? false;
      _isVisible = prefs.getBool(_visibleKey) ?? true;
      await TutorVoiceService.configureForPersona(_persona);
    } catch (_) {}
    _isInitialized = true;
    notifyListeners();
  }

  /// Cambia entre Robo-Bot (voz masculina) y Robo-Nova (voz femenina)
  Future<void> setPersona(
    TutorPersona newPersona, {
    bool speakSample = false,
  }) async {
    _persona = newPersona;
    _hasChosenPersona = true;
    _currentMood = TutorMascotState.saludando;
    notifyListeners();

    await TutorVoiceService.configureForPersona(newPersona);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_personaKey, newPersona.id);
      await prefs.setBool(_hasChosenPersonaKey, true);
    } catch (_) {}

    if (speakSample) {
      await TutorVoiceService.speak(newPersona.sampleGreeting, force: true);
    }
  }

  /// Interruptor rápido para mostrar u ocultar el robot cuando el postulante quiera concentrarse
  Future<void> setVisible(bool visible) async {
    if (_isVisible == visible) return;
    _isVisible = visible;
    if (!visible) {
      await TutorVoiceService.stop();
    } else {
      _currentMood = TutorMascotState.saludando;
    }
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_visibleKey, visible);
    } catch (_) {}
  }

  Future<void> toggleVisibility() => setVisible(!_isVisible);

  /// Anima el saludo 3D al ingresar a una vista o sesión
  void triggerGreeting({String? prompt}) {
    _currentMood = TutorMascotState.saludando;
    _isGlowing = false;
    _floatingPrompt = prompt;
    notifyListeners();
  }

  /// Reacción positiva al acertar una pregunta (celebra racha o asiente feliz)
  void triggerCorrectAnswer({int streak = 1}) {
    _currentMood = streak >= 3
        ? TutorMascotState.celebrando
        : TutorMascotState.asintiendo;
    _isGlowing = false;
    _activeQuestion = null;
    _activeSelectedOption = null;
    _floatingPrompt = streak >= 3
        ? 'Racha x$streak consecutiva'
        : 'Correcto, buen razonamiento';
    notifyListeners();
  }

  /// Alerta interactiva cuando el estudiante responde demasiado rápido (impulsividad)
  void triggerImpulsivityDoubt({
    required int secondsSpent,
    QuestionModel? question,
    String? selectedOption,
    bool wasWrong = false,
  }) {
    _currentMood = TutorMascotState.dudando;
    _isGlowing = wasWrong;
    _activeQuestion = question;
    _activeSelectedOption = selectedOption;
    _floatingPrompt = wasWrong
        ? 'Marcaste en ${secondsSpent}s. ¿Revisamos juntos por qué?'
        : 'Respondiste en ${secondsSpent}s. Toma un segundo para verificar cada enunciado';
    notifyListeners();
  }

  /// Cuando el postulante falla una pregunta, Robo-Bot brilla y ofrece explicar con Gemini IA
  void triggerWrongAnswerOffer({
    required QuestionModel question,
    required String selectedOption,
  }) {
    _currentMood = TutorMascotState.dudando;
    _isGlowing = true;
    _activeQuestion = question;
    _activeSelectedOption = selectedOption;
    _floatingPrompt = '¿Te explico por qué es esa respuesta?';
    notifyListeners();
  }

  /// Actualiza el contexto de la pregunta actual sin brillo de error
  void setQuestionContext(QuestionModel? question, {String? selectedOption}) {
    _activeQuestion = question;
    _activeSelectedOption = selectedOption;
    _isGlowing = false;
    _floatingPrompt = null;
    _currentMood = TutorMascotState.neutral;
    notifyListeners();
  }

  /// Muestra una explicación breve en la burbuja flotante cuando el usuario
  /// consulta para qué sirve una tarjeta u opción de la app.
  void explainOption({
    required String title,
    required String explanation,
  }) {
    _currentMood = TutorMascotState.saludando;
    _isGlowing = false;
    _floatingPrompt = '$title: $explanation';
    notifyListeners();
  }

  /// Limpia el estado contextual al salir de una sesión
  void clearContext() {
    _activeQuestion = null;
    _activeSelectedOption = null;
    _isGlowing = false;
    _floatingPrompt = null;
    _lastAnswerWasCorrect = null;
    _currentMood = TutorMascotState.neutral;
    notifyListeners();
  }
}
