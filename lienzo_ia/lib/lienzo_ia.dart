/// Módulo reutilizable **Lienzo IA** para aplicaciones Flutter educativas.
///
/// Exporta:
/// - [ChatTutorScreen]: pantalla completa de tutor IA con chat + lienzo interactivo.
/// - [AiCanvasWidget] y [AiRichMessageView]: widgets embebibles del lienzo y mensajes ricos.
/// - [AiChatService], [AiConfig], [EsfmSpecialty]: servicios y configuración de IA.
/// - Modelos y utilidades del motor de lienzo (`canvas_engine`).
library;

// Pantalla principal del módulo
export 'features/simulacros/presentation/chat_tutor_screen.dart';

// Widgets embebibles del lienzo
export 'canvas_engine/widgets/ai_canvas_widget.dart';
export 'canvas_engine/widgets/ai_rich_message_view.dart';
export 'canvas_engine/widgets/animated_character_widget.dart';

// Modelos y catálogo del motor de lienzo
export 'canvas_engine/models/ai_response_model.dart';
export 'canvas_engine/library/vector_tool_catalog.dart';
export 'canvas_engine/utils/easy_json_normalizer.dart';
export 'canvas_engine/utils/math_text_sanitizer.dart';

// Servicios de audio, narración, avatar e historial
export 'canvas_engine/services/canvas_narration_service.dart';
export 'canvas_engine/services/canvas_playback_settings.dart';
export 'canvas_engine/services/canvas_sfx_service.dart';
export 'canvas_engine/services/user_avatar_preference_service.dart';
export 'core/services/ai_chat_service.dart';
export 'core/services/canvas_intent_detector.dart';
export 'core/services/chat_history_service.dart';
