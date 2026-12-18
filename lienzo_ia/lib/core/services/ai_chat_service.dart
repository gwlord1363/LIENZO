import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:uuid/uuid.dart';
import '../../canvas_engine/models/ai_response_model.dart';
import '../../canvas_engine/utils/easy_json_normalizer.dart';
import 'canvas_intent_detector.dart';

enum AiProvider { demo, gemini, openai, proxy }

/// Solicitud enviada a un backend proxy seguro (ej. Cloud Function `geminiRouter`).
class AiProxyRequest {
  final String prompt;
  final String systemInstruction;
  final List<({String role, String text})> memoryWindow;
  final bool isCanvas;
  final bool expectJson;
  final String qualityTier; // 'basic' | 'advanced'
  final double temperature;
  final int maxOutputTokens;
  final String? activeQuestionId;
  final String? specialty;

  const AiProxyRequest({
    required this.prompt,
    required this.systemInstruction,
    this.memoryWindow = const [],
    required this.isCanvas,
    required this.expectJson,
    this.qualityTier = 'basic',
    this.temperature = 0.4,
    this.maxOutputTokens = 700,
    this.activeQuestionId,
    this.specialty,
  });
}

/// Respuesta retornada por el backend proxy seguro.
class AiProxyResponse {
  final String text;
  final String? modelUsed;
  final AiTokenUsage? usage;

  const AiProxyResponse({
    required this.text,
    this.modelUsed,
    this.usage,
  });
}

typedef AiProxyTransport = Future<AiProxyResponse> Function(
  AiProxyRequest request,
);

class AiModelOption {
  final String id;
  final String label;
  final String description;
  final AiProvider provider;
  final String? tag;

  const AiModelOption({
    required this.id,
    required this.label,
    required this.description,
    required this.provider,
    this.tag,
  });
}

class AiConfig {
  static const String defaultGeminiModel = 'gemini-3.5-flash-lite';
  static const String fallbackGeminiModel = 'gemini-3.5-flash-lite';

  static const List<AiModelOption> geminiModels = [
    AiModelOption(
      id: 'gemini-3.8-flash',
      label: 'Gemini 3.8 Flash',
      description: 'Más reciente, rápido y preciso (Plan gratuito)',
      provider: AiProvider.gemini,
      tag: 'Recomendado',
    ),
    AiModelOption(
      id: 'gemini-3.7-flash',
      label: 'Gemini 3.7 Flash',
      description: 'Excelente equilibrio entre velocidad y calidad',
      provider: AiProvider.gemini,
    ),
    AiModelOption(
      id: 'gemini-3.6-flash',
      label: 'Gemini 3.6 Flash',
      description: 'Rápido y estable para explicaciones visuales',
      provider: AiProvider.gemini,
    ),
    AiModelOption(
      id: 'gemini-3.5-flash',
      label: 'Gemini 3.5 Flash',
      description: 'Versátil para uso diario',
      provider: AiProvider.gemini,
    ),
    AiModelOption(
      id: 'gemini-3.5-flash-lite',
      label: 'Gemini 3.5 Flash-Lite',
      description: 'Alta cuota (500 RPD), ideal para uso continuo y fallback',
      provider: AiProvider.gemini,
      tag: '500 RPD',
    ),
    AiModelOption(
      id: 'gemini-3.1-flash-lite',
      label: 'Gemini 3.1 Flash-Lite',
      description: 'Ligero y de muy baja latencia',
      provider: AiProvider.gemini,
    ),
    AiModelOption(
      id: 'gemini-3-flash-preview',
      label: 'Gemini 3 Flash Preview',
      description: 'Vista previa rápida de Gemini 3',
      provider: AiProvider.gemini,
    ),
    AiModelOption(
      id: 'gemini-flash-latest',
      label: 'Gemini Flash Latest',
      description: 'Alias automático al último Flash estable',
      provider: AiProvider.gemini,
    ),
    AiModelOption(
      id: 'gemini-flash-lite-latest',
      label: 'Gemini Flash-Lite Latest',
      description: 'Alias automático al último Flash-Lite',
      provider: AiProvider.gemini,
    ),
  ];

  static const List<AiModelOption> openAiModels = [
    AiModelOption(
      id: 'gpt-4o-mini',
      label: 'GPT-4o Mini',
      description: 'Rápido y económico para respuestas JSON',
      provider: AiProvider.openai,
      tag: 'Principal',
    ),
    AiModelOption(
      id: 'gpt-4o',
      label: 'GPT-4o',
      description: 'Modelo completo de alto razonamiento',
      provider: AiProvider.openai,
      tag: 'Pro',
    ),
    AiModelOption(
      id: 'gpt-4.1-mini',
      label: 'GPT-4.1 Mini',
      description: 'Alto rendimiento con baja latencia',
      provider: AiProvider.openai,
    ),
  ];

  static List<AiModelOption> modelsForProvider(AiProvider provider) {
    switch (provider) {
      case AiProvider.gemini:
        return geminiModels;
      case AiProvider.openai:
        return openAiModels;
      case AiProvider.demo:
      case AiProvider.proxy:
        return const [];
    }
  }

  final AiProvider provider;
  final String apiKey;
  final String model;
  final String qualityTier; // 'basic' | 'advanced'
  final AiProxyTransport? customTransport;

  const AiConfig({
    this.provider = AiProvider.demo,
    this.apiKey = '',
    this.model = defaultGeminiModel,
    this.qualityTier = 'basic',
    this.customTransport,
  });

  AiConfig copyWith({
    AiProvider? provider,
    String? apiKey,
    String? model,
    String? qualityTier,
    AiProxyTransport? customTransport,
  }) {
    return AiConfig(
      provider: provider ?? this.provider,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
      qualityTier: qualityTier ?? this.qualityTier,
      customTransport: customTransport ?? this.customTransport,
    );
  }

  /// Carga automáticamente la API Key desde `.env` si está disponible.
  factory AiConfig.fromEnv() {
    String geminiKey = '';
    String geminiModel = defaultGeminiModel;
    String openAiKey = '';
    try {
      if (dotenv.isInitialized) {
        geminiKey = (dotenv.env['GEMINI_API_KEY'] ?? '').trim();
        final envModel = (dotenv.env['GEMINI_MODEL'] ?? '').trim();
        if (envModel.isNotEmpty) geminiModel = envModel;
        openAiKey = (dotenv.env['OPENAI_API_KEY'] ?? '').trim();
      }
    } catch (_) {
      // Ignora si dotenv no se cargó (ej. en unit tests).
    }

    if (geminiKey.isNotEmpty) {
      return AiConfig(
        provider: AiProvider.gemini,
        apiKey: geminiKey,
        model: geminiModel,
      );
    }
    if (openAiKey.isNotEmpty) {
      return AiConfig(
        provider: AiProvider.openai,
        apiKey: openAiKey,
        model: 'gpt-4o-mini',
      );
    }
    return const AiConfig();
  }

  bool get isLiveApi =>
      (provider == AiProvider.proxy && customTransport != null) ||
      (provider != AiProvider.demo && apiKey.trim().isNotEmpty);
}

/// Contexto estructurado de la pregunta activa cuando el chat se abre desde un
/// simulacro, práctica o sustento. Permite configurar automáticamente la materia
/// y dar contexto exacto a modelos ligeros sin saturar el campo de texto.
class ChatQuestionContext {
  final String? questionId;
  final String component;
  final String topic;
  final String statement;
  final Map<String, String> options;
  final String? selectedOption;
  final String? correctOption;
  final String? rationale;
  final bool revealAnswer;

  const ChatQuestionContext({
    this.questionId,
    required this.component,
    required this.topic,
    required this.statement,
    this.options = const {},
    this.selectedOption,
    this.correctOption,
    this.rationale,
    this.revealAnswer = true,
  });

  bool get hasWrongSelection =>
      selectedOption != null &&
      selectedOption!.trim().isNotEmpty &&
      correctOption != null &&
      correctOption!.trim().isNotEmpty &&
      selectedOption!.trim().toUpperCase() !=
          correctOption!.trim().toUpperCase();

  String get shortHeadline {
    final clean = statement.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= 92) return clean;
    return '${clean.substring(0, 91)}…';
  }

  String? get selectedAnswerText {
    final key = selectedOption?.trim();
    if (key == null || key.isEmpty) return null;
    final direct = options[key] ?? options[key.toUpperCase()];
    final cleaned = direct?.trim();
    return (cleaned != null && cleaned.isNotEmpty) ? cleaned : null;
  }

  String? get correctAnswerText {
    final key = correctOption?.trim();
    if (key == null || key.isEmpty) return null;
    final direct = options[key] ?? options[key.toUpperCase()];
    final cleaned = direct?.trim();
    return (cleaned != null && cleaned.isNotEmpty) ? cleaned : null;
  }

  /// Preguntas rápidas asignadas a esta pregunta activa (sin mencionar letras de incisos).
  List<String> buildAssignedQuestions({required bool canUseCanvas}) {
    final list = <String>[];
    if (revealAnswer && hasWrongSelection) {
      list.add('Explícame paso a paso');
      list.add('¿Por qué mi respuesta fue incorrecta?');
    } else if (revealAnswer) {
      list.add('Explícame paso a paso');
      list.add('¿Por qué las otras respuestas no aplican?');
    } else {
      list.add('Dame una pista paso a paso');
      list.add('¿Qué fórmula o concepto aplica?');
    }
    list.add('Dame un truco para recordarlo');
    if (canUseCanvas) {
      list.add('Ver en pizarra visual');
    }
    return list;
  }

  /// Bloque compacto inyectado en el `systemInstruction` para que incluso
  /// modelos básicos (`flash-lite`) respondan con precisión exacta sobre la pregunta,
  /// indicando ÚNICAMENTE el resultado correcto y JAMÁS letras de incisos.
  String toSystemContextBlock() {
    final buf = StringBuffer()
      ..writeln('\nCONTEXTO DE PREGUNTA ACTIVA DEL ESTUDIANTE:')
      ..writeln('- Área/Componente: $component | Tema: $topic')
      ..writeln('- Enunciado: ${_trim(statement, 460)}');

    if (options.isNotEmpty) {
      final opts = options.values
          .map((v) => _trim(v, 130))
          .where((v) => v.isNotEmpty)
          .join(' | ');
      if (opts.isNotEmpty) {
        buf.writeln('- Alternativas planteadas (orden aleatorio, sin letras): $opts');
      }
    }
    final selText = selectedAnswerText;
    if (selText != null) {
      buf.writeln('- Respuesta elegida por el estudiante: «${_trim(selText, 140)}»');
    }
    final corrText = correctAnswerText;
    if (revealAnswer && corrText != null) {
      buf.writeln('- Resultado oficial verificado: «${_trim(corrText, 160)}»');
      if (rationale != null && rationale!.trim().isNotEmpty) {
        buf.writeln('- Sustento oficial: ${_trim(rationale!, 340)}');
      }
      buf.writeln(
        '- REGLA OBLIGATORIA: Usa el sustento oficial como referencia verificada y explica con claridad por qué el resultado correcto es «${_trim(corrText, 140)}». PROHIBIDO mencionar letras de incisos (como "opción A", "inciso B", "literal C", "(D)" o "la correcta es A/B/C/D"): menciona ÚNICAMENTE el resultado o concepto exacto porque las alternativas se aleatorizan.',
      );
    } else {
      buf.writeln(
        '- Regla de examen en curso: Guía al estudiante con pistas, método, fórmulas o descarte conceptual SIN revelar directamente el resultado final ni letras de incisos salvo que lo pida explícitamente.',
      );
    }
    return buf.toString();
  }

  static String _trim(String s, int max) {
    final c = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (c.length <= max) return c;
    return '${c.substring(0, max - 1)}…';
  }
}

/// Especialidades ESFM disponibles para optimizar velocidad, precisión visual
/// y consumo mínimo de tokens enviando solo el prompt y herramientas de la materia.
enum EsfmSpecialty {
  general(
    label: 'General ESFM',
    shortLabel: 'General',
    toolsSummary: 'Chat libre · Elige una materia o consulta general',
    defaultTheme: 'notebook',
    accentHex: 0xFF4F46E5,
    quickPrompts: [
      '¿Cómo organizo mi estudio para el examen ESFM?',
      'Razonamiento lógico: la fila de Juan',
      'Explícame la Ley 070 y los 4 momentos metodológicos',
      '¿Qué temas de Matemática y Física caen más en el examen?',
      'Dame consejos para Comprensión Lectora en el examen',
    ],
  ),
  matematica(
    label: 'Matemática y Lógica',
    shortLabel: 'Matemática',
    toolsSummary: 'Geometría, plano cartesiano, ecuaciones, conjuntos y lógica',
    defaultTheme: 'notebook',
    accentHex: 0xFF2563EB,
    quickPrompts: [
      'Resuelve paso a paso: 2x² − 8 = 0 y sus raíces',
      'Secuencia lógica: 2, 6, 12, 20, ?',
      'Razonamiento lógico: la fila de Juan',
      'Geometría: área sombreada de cuadrado con círculo inscrito',
      'Conjuntos: problema con Diagrama de Venn ESFM',
    ],
  ),
  fisica(
    label: 'Física',
    shortLabel: 'Física',
    toolsSummary: 'Circuitos, fuerzas/vectores, MRU/MRUV, energía y óptica',
    defaultTheme: 'blueprint',
    accentHex: 0xFF0284C7,
    quickPrompts: [
      'Diferencia clave entre MRU, MRUV y caída libre con fórmulas',
      'Explica la 2da Ley de Newton con fuerzas y ejemplo',
      'Ley de Joule y Ley de Ohm en un circuito en serie',
      'Cinemática: dos móviles al encuentro paso a paso',
      'Movimiento parabólico: altura máxima y alcance',
    ],
  ),
  quimica(
    label: 'Química',
    shortLabel: 'Química',
    toolsSummary: 'Laboratorio, diluciones, reacciones, pH, moles y átomos',
    defaultTheme: 'laboratory',
    accentHex: 0xFF059669,
    quickPrompts: [
      'Fórmula de dilución C₁·V₁ = C₂·V₂ con ejercicio resuelto',
      'Escala de pH: cómo diferenciar ácidos, bases y neutros',
      'Balanceo de combustión del metano CH₄ paso a paso',
      'Modelo atómico de Bohr y enlaces iónico vs covalente',
      'Ley de Boyle y cálculo de moles con ejemplo de examen',
    ],
  ),
  biologia(
    label: 'Biología y Geografía',
    shortLabel: 'Biología/Geo.',
    toolsSummary: 'Células, genética Punnett, ciclos naturales y geografía',
    defaultTheme: 'nature',
    accentHex: 0xFF16A34A,
    quickPrompts: [
      'Diferencias clave entre célula animal y célula vegetal',
      'Cuadro de Punnett: cruce mendeliano Aa × Aa paso a paso',
      'Regiones geográficas y cuencas hidrográficas de Bolivia',
      'Fotosíntesis vs respiración celular: resumen de examen',
      'Capas de la Tierra, placas tectónicas y ciclo del agua',
    ],
  ),
  historia(
    label: 'Historia y Pedagogía',
    shortLabel: 'Historia/Ped.',
    toolsSummary: 'Líneas de tiempo, Ley 070 MESCP, cívica, filosofía y psicología',
    defaultTheme: 'nature',
    accentHex: 0xFFD97706,
    quickPrompts: [
      'Ley 070 Avelino Siñani: bases, fines y 4 momentos del MESCP',
      'Dimensiones del MESCP: Ser, Saber, Hacer y Decidir con ejemplos',
      'Historia de Bolivia: hitos clave desde 1825 hasta 2009',
      'Revolución Nacional de 1952 y reformas educativas en Bolivia',
      'Taxonomía de Bloom y desarrollo cognitivo de Piaget en el aula',
    ],
  ),
  lenguaje(
    label: 'Lenguaje y Literatura',
    shortLabel: 'Lenguaje',
    toolsSummary: 'Comprensión lectora, sintaxis, acentuación y figuras literarias',
    defaultTheme: 'notebook',
    accentHex: 0xFF7C3AED,
    quickPrompts: [
      'Reglas de acentuación: agudas, graves, esdrújulas y tilde diacrítica',
      'Figuras literarias más evaluadas con ejemplos claros',
      'Niveles de comprensión lectora: literal, inferencial y crítico',
      'Tipos de texto: narrativo, expositivo y argumentativo',
      'Análisis sintáctico: sujeto, predicado y complementos',
    ],
  );

  final String label;
  final String shortLabel;
  final String toolsSummary;
  final String defaultTheme;
  final int accentHex;
  final List<String> quickPrompts;

  const EsfmSpecialty({
    required this.label,
    required this.shortLabel,
    required this.toolsSummary,
    required this.defaultTheme,
    required this.accentHex,
    required this.quickPrompts,
  });

  static EsfmSpecialty fromName(String? raw) {
    if (raw == null || raw.isEmpty) return EsfmSpecialty.general;
    for (final s in EsfmSpecialty.values) {
      if (s.name == raw) return s;
    }
    return EsfmSpecialty.general;
  }
}

/// Nivel de complejidad detectado para escalar tokens, prompt y latencia
/// según la consulta real del estudiante (saludo breve vs consulta corta vs
/// explicación completa vs lienzo visual).
enum QueryComplexity {
  greeting,
  shortPlain,
  standardPlain,
  canvas,
}

/// Servicio de chat con IA en modo dual optimizado:
/// - **Saludo/conversación breve** (mínimo gasto de tokens: prompt ultra-corto y <=96 tokens).
/// - **Texto plano adaptativo** (escala presupuesto de salida según complejidad).
/// - **Lienzo interactivo bajo demanda** (por botón o palabras clave), con
///   enriquecimiento automático de colores y badges en cliente para que modelos
///   ligeros produzcan esquemas de nivel demo con menos tokens.
/// - **Memoria conversacional de 3 respuestas anteriores** comprimida.
class AiChatService {
  static const int maxMemoryTurns = 3;
  static const int greetingMaxOutputTokens = 96;
  static const int shortPlainTextOutputTokens = 360;
  static const int maxPlainTextOutputTokens = 640;
  static const int performancePlainTextOutputTokens = 820;
  static const int maxCanvasOutputTokens = 2200;

  static final RegExp _greetingPattern = RegExp(
    r'^(?:hola+|holi+|buenas?(?:\s+(?:dias|días|tardes|noches))?|buen\s+d[ií]a|que\s+tal|qué\s+tal|saludos?|hey+|hi+|hello+|gracias+|muchas\s+gracias|mil\s+gracias|ok+|okay|okey|vale|listo|entendido|genial|perfecto|excelente|chau+|chao+|adi[oó]s|hasta\s+luego|nos\s+vemos|qui[eé]n\s+eres|como\s+te\s+llamas|cómo\s+te\s+llamas|como\s+est[aá]s|cómo\s+est[aá]s|hola\s+kai|kai|me\s+puedes\s+ayudar|puedes\s+ayudarme|hola[\s,]+(?:me\s+)?puedes\s+ayudar(?:me)?|hola[\s,]+como\s+est[aá]s|hola[\s,]+cómo\s+est[aá]s|hola[\s,]+qu[eé]\s+tal)[\s!¡?¿.,;:]*$',
    caseSensitive: false,
  );

  static final RegExp _deepAcademicPattern = RegExp(
    r'\b(explica|expl[ií]came|paso\s+a\s+paso|resuelve|resu[eé]lveme|desarrolla|compara|diferencia|ejemplos?|demuestra|por\s+qu[eé]|analiza|resumen|res[uú]meme|rendimiento|progreso|estancado|mejorando|diagn[oó]stico|estad[ií]sticas)\b',
    caseSensitive: false,
  );

  static final RegExp _performanceQueryPattern = RegExp(
    r'\b(mi\s+rendimiento|consultar\s+mi\s+rendimiento|c[oó]mo\s+(voy|estoy\s+yendo|me\s+est[aá]\s+yendo|ando)|estoy\s+(mejorando|estancado|estancada|bajando|subiendo)|mi\s+progreso|mis\s+(datos|notas|resultados|estad[ií]sticas|simulacros|errores)|eval[uú]a\s+mi\s+(progreso|rendimiento|avance)|analiza\s+mi\s+(rendimiento|avance|progreso)|diagn[oó]stico\s+de\s+mi\s+rendimiento)\b',
    caseSensitive: false,
  );

  static final RegExp _metaOrSimpleQuestionPattern = RegExp(
    r'\b(c[oó]mo\s+(organizo|estudio|me\s+preparo|funciona|uso|puedo\s+estudiar|aprobar)|qu[eé]\s+(temas|materias|preguntas)\s+(caen|entran|vienen)|qu[eé]\s+plan|cu[aá]nto\s+cuesta|qu[eé]\s+haces|para\s+qu[eé]\s+sirves|consejos?\s+para\s+(estudiar|el\s+examen|comprensi[oó]n)|tips?\s+para\s+(estudiar|el\s+examen)|mi\s+rendimiento|estoy\s+(mejorando|estancado|bajando)|ll[eé]vame|redir[ií]geme|quiero\s+(ingresar|entrar|ir)\s+a)\b',
    caseSensitive: false,
  );

  static final RegExp _exerciseSignalPattern = RegExp(
    r'(\d+\s*[+\-×x*÷/=]\s*\d+|\b\d+\s*,\s*\d+\s*,\s*\d+|\b(paso\s*1|paso\s*a\s*paso|resultado|f[oó]rmula|ecuaci[oó]n|resuelve|calcule|calcula|halla|encuentra|determina|despeja|balancea|sustituye|ejercicio|problema|ejemplo|analog[ií]a|serie|secuencia|ley\s+de|ley\s+070|mescp|c[eé]lula|punnett|pit[aá]goras|venn|circuito|velocidad|aceleraci[oó]n|molaridad|diluci[oó]n|acentuaci[oó]n|sint[aá]ctico|figuras\s+literarias|momentos\s+metodol[oó]gicos|dimensiones)\b)',
    caseSensitive: false,
  );

  /// Devuelve `true` si el mensaje del estudiante es un saludo, cortesía o
  /// charla breve que nunca debe disparar ni mostrar la pizarra interactiva.
  static bool isGreetingOrChitchat(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return true;
    if (trimmed.length <= 54 && _greetingPattern.hasMatch(trimmed)) {
      return true;
    }
    return false;
  }

  /// Determina si una respuesta en texto plano corresponde a un ejercicio o
  /// tema concreto de alguna materia (Matemática, Física, Química, Biología,
  /// Historia/Pedagogía o Lenguaje) apto para mostrarse en la pizarra interactiva.
  ///
  /// Devuelve `false` para saludos ("hola", "gracias"), preguntas simples de
  /// orientación/consejos, consultas de rendimiento, accesos directos o errores.
  static bool isSubjectExerciseForCanvas({
    required String? userPrompt,
    required String assistantText,
    String? resolvedSpecialtyLabel,
    bool hasActiveQuestion = false,
  }) {
    final cleanReply = assistantText.trim();
    if (cleanReply.isEmpty) return false;

    if (resolvedSpecialtyLabel == 'Rendimiento' ||
        resolvedSpecialtyLabel == 'Acceso directo') {
      return false;
    }

    final lowerReply = cleanReply.toLowerCase();
    if (lowerReply.startsWith('¡hola! soy') ||
        lowerReply.startsWith('¡con gusto! soy') ||
        lowerReply.startsWith('error de conexión') ||
        lowerReply.startsWith('alcanzaste el 100%') ||
        lowerReply.startsWith('tu plan actual no incluye') ||
        lowerReply.startsWith('hubo un problema temporal') ||
        lowerReply.startsWith('inicia sesión') ||
        lowerReply.contains('accesos directos con un clic')) {
      return false;
    }

    final prompt = (userPrompt ?? '').trim();
    if (!hasActiveQuestion) {
      if (prompt.isEmpty || isGreetingOrChitchat(prompt)) return false;
      if (isPerformanceQuery(prompt)) return false;
      if (_metaOrSimpleQuestionPattern.hasMatch(prompt)) return false;
    }

    if (hasActiveQuestion) return true;

    // Debe pertenecer a una materia académica real (no General genérico)
    final knownSubjectLabels = EsfmSpecialty.values
        .where((s) => s != EsfmSpecialty.general)
        .map((s) => s.shortLabel)
        .toSet();
    final hasConcreteSubject =
        (resolvedSpecialtyLabel != null &&
            knownSubjectLabels.contains(resolvedSpecialtyLabel)) ||
        inferSpecialtyFromText(cleanReply, contextText: prompt) !=
            EsfmSpecialty.general;

    if (!hasConcreteSubject) return false;

    // Además debe contener contenido de ejercicio/resolución/tema concreto
    return _exerciseSignalPattern.hasMatch(cleanReply) ||
        _exerciseSignalPattern.hasMatch(prompt);
  }

  /// Detecta si el estudiante está consultando su rendimiento, avance o si
  /// está mejorando o estancado.
  static bool isPerformanceQuery(String userPrompt) {
    final clean = userPrompt.trim();
    if (clean.isEmpty) return false;
    return _performanceQueryPattern.hasMatch(clean);
  }

  static String _normalizeForClassification(String raw) {
    return raw
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Clasifica deterministamente la materia académica real de una consulta o
  /// pregunta cuando el chat está en modo `General`, evitando que la IA mezcle
  /// materias o confunda la pregunta con la carrera postulada del estudiante.
  static EsfmSpecialty inferSpecialtyFromText(
    String text, {
    String? contextText,
    List<AiRichMessage> history = const [],
  }) {
    final direct = _scoreSpecialtyText(text);
    if (direct != null) return direct;

    if (contextText != null && contextText.trim().isNotEmpty) {
      final fromCtx = _scoreSpecialtyText(contextText);
      if (fromCtx != null) return fromCtx;
    }

    // Si es un mensaje de seguimiento ("ver en pizarra", "explícame paso a paso",
    // "dame otro ejemplo", etc.), hereda la materia del intercambio más reciente.
    final norm = _normalizeForClassification(text);
    final isFollowUp = norm.length <= 70 &&
        RegExp(
          r'\b(paso a paso|pizarra|lienzo|truco|otro ejemplo|otra igual|otra similar|otra pregunta|no entendi|por que|como sale|explicame|explicalo|resuelvelo|mas facil|mas dificil|siguiente)\b',
        ).hasMatch(norm);

    if (isFollowUp && history.isNotEmpty) {
      for (int i = history.length - 1; i >= 0; i--) {
        final m = history[i];
        if (!m.isUser &&
            m.resolvedSpecialtyLabel != null &&
            m.resolvedSpecialtyLabel!.isNotEmpty) {
          for (final spec in EsfmSpecialty.values) {
            if (spec != EsfmSpecialty.general &&
                spec.shortLabel == m.resolvedSpecialtyLabel) {
              return spec;
            }
          }
        }
        final summary = m.buildMemorySummary(maxChars: 360);
        final inferredFromHistory = _scoreSpecialtyText(summary);
        if (inferredFromHistory != null) return inferredFromHistory;
      }
    }

    return EsfmSpecialty.general;
  }

  static EsfmSpecialty? _scoreSpecialtyText(String raw) {
    final t = _normalizeForClassification(raw);
    if (t.isEmpty) return null;

    final scores = <EsfmSpecialty, int>{
      EsfmSpecialty.matematica: 0,
      EsfmSpecialty.fisica: 0,
      EsfmSpecialty.quimica: 0,
      EsfmSpecialty.biologia: 0,
      EsfmSpecialty.historia: 0,
      EsfmSpecialty.lenguaje: 0,
    };

    void addMatches(EsfmSpecialty spec, List<String> strong, List<String> medium) {
      for (final kw in strong) {
        if (t.contains(kw)) scores[spec] = (scores[spec] ?? 0) + 4;
      }
      for (final kw in medium) {
        if (t.contains(kw)) scores[spec] = (scores[spec] ?? 0) + 2;
      }
    }

    addMatches(
      EsfmSpecialty.matematica,
      [
        'razonamiento logico',
        'serie numerica',
        'sucesion numerica',
        'secuencia numerica',
        'secuencia logica',
        'ecuacion',
        'ecuaciones',
        'algebra',
        'geometria',
        'trigonometria',
        'aritmetica',
        'teorema de pitagoras',
        'pitagoras',
        'diagrama de venn',
        'regla de tres',
        'plano cartesiano',
        'funcion cuadratica',
        'parabola',
        'fracciones',
        'porcentaje',
        'porcentajes',
        'logaritmo',
        'inecuacion',
        'probabilidad',
        'combinatoria',
        'permutacion',
        'estadistica',
        'matriz',
        'matrices',
        'raiz cuadrada',
        'valor absoluto',
        'numero primo',
        'minimo comun multiplo',
        'maximo comun divisor',
        'area sombreada',
        'perimetro',
        'hipotenusa',
        'cateto',
        'poligono',
        'cuadrado inscrito',
        'la fila de juan',
      ],
      [
        'matematica',
        'matematicas',
        'logica',
        'serie',
        'sucesion',
        'secuencia',
        'doble del anterior',
        'siguiente numero',
        'multiplicar',
        'dividir',
        'sumar',
        'restar',
        'potencia',
        'potencias',
        'fraccion',
        'triangulo',
        'circulo',
        'angulo',
        'angulos',
        'conjunto',
        'conjuntos',
        'patron numerico',
        'calculo',
      ],
    );

    addMatches(
      EsfmSpecialty.fisica,
      [
        'ley de newton',
        'segunda ley de newton',
        'primera ley de newton',
        'tercera ley de newton',
        'ley de ohm',
        'ley de joule',
        'ley de hooke',
        'principio de arquimedes',
        'cinematica',
        'mruv',
        'caida libre',
        'movimiento parabolico',
        'energia cinetica',
        'energia potencial',
        'energia mecanica',
        'circuito electrico',
        'circuito en serie',
        'circuito en paralelo',
        'campo magnetico',
        'cuerpo libre',
        'plano inclinado',
        'termodinamica',
        'moviles al encuentro',
        'velocidad inicial',
        'velocidad final',
      ],
      [
        'fisica',
        'mru',
        'fuerza',
        'aceleracion',
        'velocidad',
        'gravedad',
        'newton',
        'joule',
        'ohm',
        'voltaje',
        'amperio',
        'resistencia',
        'circuito',
        'vector',
        'vectores',
        'optica',
        'onda',
        'ondas',
        'polea',
        'palanca',
        'presion',
        'calor',
        'temperatura',
        'watts',
        'vatio',
      ],
    );

    addMatches(
      EsfmSpecialty.quimica,
      [
        'tabla periodica',
        'enlace ionico',
        'enlace covalente',
        'estequiometria',
        'dilucion',
        'molaridad',
        'molalidad',
        'escala de ph',
        'modelo atomico',
        'configuracion electronica',
        'balanceo quimico',
        'reaccion quimica',
        'combustion',
        'neutralizacion',
        'oxidacion',
        'reduccion',
        'ley de boyle',
        'ley de charles',
        'gases ideales',
        'numero atomico',
        'masa molar',
        'soluto',
        'solvente',
      ],
      [
        'quimica',
        'quimico',
        'acido',
        'acidos',
        'base',
        'bases',
        'atomo',
        'molecula',
        'moleculas',
        'moles',
        'mol',
        'ph',
        'ion',
        'isotopo',
        'valencia',
        'redox',
        'matraz',
        'laboratorio',
        'elemento quimico',
      ],
    );

    addMatches(
      EsfmSpecialty.biologia,
      [
        'celula animal',
        'celula vegetal',
        'cuadro de punnett',
        'genetica mendeliana',
        'fotosintesis',
        'respiracion celular',
        'cadena trofica',
        'cuencas hidrograficas',
        'regiones geograficas',
        'placas tectonicas',
        'ciclo del agua',
        'ciclo del carbono',
        'sistema circulatorio',
        'sistema nervioso',
        'sistema digestivo',
        'sistema respiratorio',
        'ciencias naturales',
        'division celular',
        'mitosis',
        'meiosis',
        'cloroplasto',
        'mitocondria',
        'ribosoma',
      ],
      [
        'biologia',
        'geografia',
        'celula',
        'genetica',
        'punnett',
        'adn',
        'arn',
        'organelo',
        'ecosistema',
        'altiplano',
        'valles',
        'llanos',
        'neurona',
        'sinapsis',
        'eucariota',
        'procariota',
        'celulosa',
        'cuencas',
      ],
    );

    addMatches(
      EsfmSpecialty.historia,
      [
        'ley 070',
        'avelino sinani',
        'elizardo perez',
        'momentos metodologicos',
        'dimensiones del mescp',
        'mescp',
        'historia de bolivia',
        'revolucion nacional de 1952',
        'revolucion de 1952',
        'guerra del pacifico',
        'guerra del chaco',
        'estado plurinacional',
        'realidad nacional',
        'constitucion politica del estado',
        'sistema educativo plurinacional',
        'taxonomia de bloom',
        'desarrollo cognitivo',
        'juicio situacional',
        'socioemocional',
        'habilidades socioemocionales',
        'normativa docente',
        'modelo educativo sociocomunitario',
      ],
      [
        'historia',
        'pedagogia',
        'pedagogico',
        'civica',
        'filosofia',
        'psicologia',
        'curriculo',
        'didactica',
        'piaget',
        'vygotsky',
        'bloom',
        'independencia',
        'bolivia',
        'sociales',
        'cpe',
        'descolonizadora',
        'intracultural',
        'intercultural',
        'plurilingue',
        'educativo',
      ],
    );

    addMatches(
      EsfmSpecialty.lenguaje,
      [
        'comprension lectora',
        'razonamiento verbal',
        'analogia verbal',
        'analogia logica',
        'analogias',
        'figuras literarias',
        'analisis sintactico',
        'reglas de acentuacion',
        'tilde diacritica',
        'silaba tonica',
        'tipos de texto',
        'niveles de comprension',
        'oracion compuesta',
        'sujeto y predicado',
        'sinonimo',
        'antonimo',
        'sinonimos',
        'antonimos',
        'idea principal',
      ],
      [
        'lenguaje',
        'literatura',
        'analogia',
        'ortografia',
        'acentuacion',
        'agudas',
        'graves',
        'esdrujulas',
        'tilde',
        'sintaxis',
        'gramatica',
        'metafora',
        'hiperbole',
        'narrativo',
        'expositivo',
        'argumentativo',
        'lectura',
        'verbo',
        'sustantivo',
        'adjetivo',
        'comunicacion',
      ],
    );

    // Patrones estructurales (series numéricas, ecuaciones, fórmulas químicas, unidades físicas)
    if (RegExp(r'\b\d+\s*,\s*\d+\s*,\s*\d+').hasMatch(t) ||
        RegExp(r'\b\d*\s*[xy]\s*[\^²³]|\b[xy]\s*[+\-*/=]\s*\d').hasMatch(t)) {
      scores[EsfmSpecialty.matematica] =
          (scores[EsfmSpecialty.matematica] ?? 0) + 5;
    }
    if (RegExp(r'\b(h2o|co2|ch4|nacl|hcl|h2so4|nh3|o2|c1\s*[\*·x]\s*v1)\b')
        .hasMatch(t)) {
      scores[EsfmSpecialty.quimica] = (scores[EsfmSpecialty.quimica] ?? 0) + 5;
    }
    if (RegExp(r'\b\d+\s*(m/s2|m/s²|m/s|km/h|newton|joules?|ohms?|voltios?)\b')
        .hasMatch(t)) {
      scores[EsfmSpecialty.fisica] = (scores[EsfmSpecialty.fisica] ?? 0) + 4;
    }

    EsfmSpecialty? best;
    int bestScore = 0;
    for (final entry in scores.entries) {
      if (entry.value > bestScore) {
        bestScore = entry.value;
        best = entry.key;
      }
    }
    return bestScore >= 2 ? best : null;
  }

  /// Clasifica la consulta para evitar gastar cientos de tokens en saludos
  /// simples como "hola" o "gracias", y ajustar el presupuesto de salida.
  static QueryComplexity classifyPromptComplexity(
    String userPrompt, {
    required bool useCanvas,
    bool hasActiveQuestion = false,
  }) {
    final trimmed = userPrompt.trim();
    if (!useCanvas && !hasActiveQuestion && trimmed.length <= 54) {
      if (_greetingPattern.hasMatch(trimmed)) {
        return QueryComplexity.greeting;
      }
    }
    if (useCanvas) return QueryComplexity.canvas;
    if (isPerformanceQuery(trimmed)) return QueryComplexity.standardPlain;

    final wordCount =
        trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (!hasActiveQuestion &&
        wordCount <= 10 &&
        trimmed.length <= 80 &&
        !_deepAcademicPattern.hasMatch(trimmed)) {
      return QueryComplexity.shortPlain;
    }
    return QueryComplexity.standardPlain;
  }

  /// Prompt ultra-compacto (~35 tokens) para saludos o cortesías:
  /// KAI responde con su nombre y un saludo breve acorde al mensaje.
  static String greetingSystemPromptFor(EsfmSpecialty specialty) {
    final area = specialty == EsfmSpecialty.general
        ? 'admisión ESFM Bolivia'
        : '${specialty.shortLabel} (ESFM Bolivia)';
    return 'Eres KAI, tutor IA de Kamui para $area. Responde en español con tu nombre y un saludo o respuesta cordial MUY breve (1 a 2 frases, máx. 28 palabras) según lo que escribió el estudiante. Sin listas ni teoría.';
  }

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 25),
      receiveTimeout: const Duration(seconds: 60),
    ),
  );
  final Uuid _uuid = const Uuid();
  String? _lastRespondedModel;

  /// Modelo que realmente respondió en la última llamada exitosa a la API.
  String? get lastRespondedModel => _lastRespondedModel;

  static String get systemPrompt => systemPromptFor(EsfmSpecialty.general);

  /// Construye la ventana de memoria conversacional (máximo [maxTurns]
  /// respuestas anteriores del asistente con sus respectivas preguntas).
  /// Comprime respuestas visuales en 1 línea para ahorrar ~85% de tokens.
  static List<({String role, String text})> buildMemoryWindow(
    List<AiRichMessage> history, {
    int maxTurns = maxMemoryTurns,
  }) {
    if (history.isEmpty || maxTurns <= 0) return const [];

    final selected = <AiRichMessage>[];
    int assistantCount = 0;

    for (int i = history.length - 1; i >= 0; i--) {
      final msg = history[i];
      if (!msg.isUser) {
        if (assistantCount >= maxTurns) break;
        assistantCount++;
        selected.add(msg);
      } else {
        // Incluye la pregunta del usuario asociada al turno recién capturado
        if (assistantCount <= maxTurns && selected.isNotEmpty) {
          selected.add(msg);
          if (assistantCount >= maxTurns) break;
        }
      }
    }

    final ordered = selected.reversed.toList();
    // Asegura empezar por un turno de usuario para cumplir el contrato de Gemini
    while (ordered.isNotEmpty && !ordered.first.isUser) {
      ordered.removeAt(0);
    }

    // Fusiona turnos consecutivos del mismo rol para evitar HTTP 400 en Vertex AI
    final normalized = <({String role, String text})>[];
    for (final msg in ordered) {
      final role = msg.isUser ? 'user' : 'model';
      final summary = msg.buildMemorySummary().trim();
      if (summary.isEmpty) continue;
      if (normalized.isNotEmpty && normalized.last.role == role) {
        final prev = normalized.removeLast();
        normalized.add((role: role, text: '${prev.text}\n$summary'));
      } else {
        normalized.add((role: role, text: summary));
      }
    }
    return normalized;
  }

  /// Prompt especializado y compacto para texto plano.
  /// Reduce tokens de entrada y guía a modelos ligeros (`flash-lite`) a dar
  /// respuestas claras, exactas y sin relleno.
  static String plainTextSystemPromptFor(
    EsfmSpecialty specialty, {
    ChatQuestionContext? questionContext,
    bool compact = false,
  }) {
    final specialtyGuide = switch (specialty) {
      EsfmSpecialty.matematica =>
        'Eres KAI, tutor de Matemática y Lógica ESFM. Da datos/fórmula, pasos cortos verificados, resultado en **negrita** y 1 atajo.',
      EsfmSpecialty.fisica =>
        'Eres KAI, tutor de Física ESFM. Da datos SI, fórmula despejada paso a paso, resultado con unidad en **negrita** y clave física.',
      EsfmSpecialty.quimica =>
        'Eres KAI, tutor de Química ESFM. Indica fórmula/ecuación (H₂O, CO₂), cálculo o balanceo paso a paso y regla clave.',
      EsfmSpecialty.biologia =>
        'Eres KAI, tutor de Biología y Geografía ESFM. Define el concepto, compara en viñetas breves y da 1 clave de memoria.',
      EsfmSpecialty.historia =>
        'Eres KAI, tutor de Historia de Bolivia y Pedagogía (Ley 070 MESCP) ESFM. Ubica hecho/norma, puntos clave en viñetas y tip de descarte.',
      EsfmSpecialty.lenguaje =>
        'Eres KAI, tutor de Lenguaje y Comprensión Lectora ESFM. Da la regla, aplica con 1 ejemplo claro y señala la trampa típica.',
      EsfmSpecialty.general =>
        'Eres KAI, tutor experto ESFM Bolivia de Kamui. Explica directo y claro en pasos o viñetas breves con 1 ejemplo y 1 truco de examen.',
    };

    final contextBlock = questionContext?.toSystemContextBlock() ?? '';
    final wordLimit = compact ? 'máx. 85 palabras' : 'máx. 170 palabras';

    return '$specialtyGuide\n'
        'FORMATO: Español claro ($wordLimit). Usa **negritas** y listas cortas. Si el usuario solo saluda o agradece, responde en 1 frase como KAI. '
        'COHERENCIA ESTRICTA DE MATERIA: Identifica con exactitud la materia de la pregunta y mantente 100% dentro de esa materia. JAMÁS mezcles materias ni confundas un ejercicio con la carrera vocacional del estudiante (ej. nunca digas "en tu especialidad de Inglés" en una analogía en español o un problema de lógica). '
        'PROHIBIDO mencionar letras de incisos ("opción A", "inciso B", "(C)", "la correcta es D"): indica ÚNICAMENTE el resultado o concepto exacto. '
        'Sin JSON, tablas markdown ni LaTeX crudo (usa √ π ² ³ ₀ ₁ ₂ × ÷ − → ⇒ ° Ω ≥ ≤).$contextBlock';
  }

  /// Construye un prompt especializado, ultracompacto y anclado con ejemplo few-shot
  /// por materia ESFM. Reduce tokens de entrada y mejora drásticamente la calidad JSON
  /// incluso en modelos económicos/ligeros (`gemini-2.5-flash-lite`, `gemini-2.0-flash-lite`).
  static String systemPromptFor(
    EsfmSpecialty specialty, {
    ChatQuestionContext? questionContext,
  }) {
    final contextBlock = questionContext?.toSystemContextBlock() ?? '';
    if (specialty == EsfmSpecialty.general) {
      return '$_generalSystemPrompt$contextBlock';
    }

    final roleDesc = switch (specialty) {
      EsfmSpecialty.matematica =>
        'especialista en Matemática, Geometría y Razonamiento Lógico ESFM Bolivia',
      EsfmSpecialty.fisica =>
        'especialista en Física (Mecánica, Electricidad, Óptica y Termodinámica) ESFM Bolivia',
      EsfmSpecialty.quimica =>
        'especialista en Química General, Estequiometría y Laboratorio ESFM Bolivia',
      EsfmSpecialty.biologia =>
        'especialista en Biología, Genética y Geografía de Bolivia ESFM',
      EsfmSpecialty.historia =>
        'especialista en Historia de Bolivia, Pedagogía (Ley 070 MESCP), Filosofía y Cívica ESFM',
      EsfmSpecialty.lenguaje =>
        'especialista en Lenguaje, Comprensión Lectora, Sintaxis, Ortografía y Literatura ESFM Bolivia',
      EsfmSpecialty.general => 'tutor visual experto del examen ESFM Bolivia',
    };

    final toolsBlock = switch (specialty) {
      EsfmSpecialty.matematica => '''
HERRAMIENTAS DE MATEMÁTICA Y LÓGICA (`tool`):
- `draw` (`0..100`): `"shapes":[{"shape":"square|rect|circle|triangle|right_triangle|polygon|line|dashed_line|arrow|angle|dot|label","x":50,"y":50,"w":44,"h":44,"r":22,"x2":75,"y2":50,"color":"#2563EB","label":"...","bottomLabel":"L","leftLabel":"L","hypotenuseLabel":"c"}]`
- `geometry`: `"shapes":[{"type":"square","bottomLabel":"L","leftLabel":"L","nested":[{"type":"circle","color":"#10B981","label":"d=L"}]}]`
- `cartesian`: `"fn":"x^2-4","points":[[-2,0],[2,0],[0,-4]]`
- `equation_steps` / `linear_equation` / `pythagoras_steps` / `quadratic_formula`: `"steps":[{"eq":"2x+4=10","op":"Restar 4"},{"eq":"x=3","op":"Dividir ÷2"}]`
- `row_people` / `sequence_row` / `number_line` / `inequality_line`: `"count":7,"highlightIndex":3` o `"values":["2","6","12","20","?"],"jumps":["+4","+6","+8","+10"]`
- Extras: `fraction_bars`, `percentage_calc`, `angles_types`, `polygon_areas`, `venn`, `matrix`, `unit_circle`, `aspa`, `rule_of_three`, `bar_chart`, `probability_tree`, `gaussian_curve`, `table`.

EJEMPLO VÁLIDO (sigue esta estructura exacta cambiando por el tema real):
{"t":"Ecuación Cuadrática","th":"notebook","tr":"auto","i":"Resolvemos y = x² − 4 en 3 pasos.","f":[{"c":"Partimos de la parábola base y = x².","eq":"y = x²","tool":"cartesian","fn":"x^2","points":[[0,0]],"ch":"KAI|tutor|m|explain||¡Veamos la curva!"},{"c":"Desplazamos 4 unidades hacia abajo.","eq":"y = x² − 4","tool":"cartesian","fn":"x^2-4","points":[[0,-4],[-2,0],[2,0]],"ch":"KAI|tutor|m|point||¡Mira las raíces!"},{"c":"Comprobamos las raíces con despeje.","tool":"equation_steps","steps":[{"eq":"x² − 4 = 0","op":"Igualar a 0"},{"eq":"x = ±2","op":"Raíz cuadrada"}],"r":"Raíces: x = −2 y x = 2","ch":"KAI|tutor|m|celebrate||¡Listo!"}],"eq":"x² − 4 = 0 ⇒ x = ±2","s":["Identifica la función","Despeja x² = 4","Saca raíz positiva y negativa"],"tip":"Toda raíz real corta el eje X."}''',
      EsfmSpecialty.fisica => '''
HERRAMIENTAS DE FÍSICA (`tool`):
- `joule_law` / `circuit` / `ohm_law` / `series_circuit` / `parallel_circuit`: `"voltage":"12 V","current":"I = 2 A","resistors":["R = 3 Ω"]`
- `free_body` / `inclined_plane` / `pulley` / `lever` / `hooke_spring` / `archimedes_buoyancy`: fuerzas y vectores.
- `projectile` / `free_fall` / `mru_formula` / `mruv_equations` / `cartesian`: `"fn":"-0.2*x^2+2*x","points":[[5,5]]`
- `energy_bars` / `bar_chart`: `"data":{"Ec":40,"Ep":60,"Em":100},"unit":"J"` (envía SIEMPRE tus propios datos).
- `equation_steps`: `"steps":[{"eq":"Q = 2²×3×5","op":"Sustituir"},{"eq":"Q = 60 J","op":"Calcular"}]`
- `draw` (`0..100`) y extras: `wave`, `optics`, `heat_transfer`, `thermometer`, `phase_diagram`, `magnetic_field`, `solar_system`, `table`.

EJEMPLO VÁLIDO (adapta siempre al ejercicio pedido):
{"t":"Ley de Ohm","th":"blueprint","tr":"auto","i":"Calculamos la corriente en un circuito simple.","f":[{"c":"Tenemos una fuente de 12 V y resistencia de 4 Ω.","eq":"V = I × R","tool":"ohm_law","voltage":"12 V","current":"I = ?","resistors":["R = 4 Ω"],"ch":"KAI|tutor|m|explain||¡Identifica datos!"},{"c":"Despejamos I = V / R y sustituimos.","eq":"I = 12 V ÷ 4 Ω","tool":"equation_steps","steps":[{"eq":"I = V / R","op":"Despejar I"},{"eq":"I = 12 / 4 = 3 A","op":"Dividir"}],"ch":"KAI|tutor|m|point||¡Cuida las unidades!"},{"c":"La corriente que circula es 3 amperios.","tool":"ohm_law","voltage":"12 V","current":"I = 3 A","resistors":["R = 4 Ω"],"r":"Corriente: I = 3 A","ch":"KAI|tutor|m|celebrate||¡Exacto!"}],"eq":"I = V / R","s":["Anota V y R en SI","Despeja I = V / R","Divide y coloca unidad A"],"tip":"Mayor resistencia significa menor corriente."}''',
      EsfmSpecialty.quimica => '''
HERRAMIENTAS DE QUÍMICA (`tool`):
- `beaker` / `solution_dilution` / `molarity_lab`: `"beakers":[{"label":"Inicial","level":0.4,"sub":"2 M"},{"label":"Diluido","level":0.8,"sub":"1 M"}]`
- `chemical_reaction` / `combustion_reaction` / `neutralization_reaction` / `redox_reaction`: `"reactants":["CH₄","2O₂"],"products":["CO₂","2H₂O"]`
- `atom` / `molecule` / `chemical_bond_covalent` / `chemical_bond_ionic` / `atomic_models`: estructura atómica y enlaces.
- `ph_scale` / `acid_ph` / `base_ph` / `periodic_tile` / `periodic_groups` / `mole_triangle` / `gas_laws_boyle`.
- `bar_chart` / `equation_steps` / `chemical_kinetics` / `functional_groups` / `balance` / `table` / `draw`.

EJEMPLO VÁLIDO (adapta al ejercicio real):
{"t":"Dilución Química","th":"laboratory","tr":"auto","i":"Aplicamos C₁·V₁ = C₂·V₂ al agregar agua.","f":[{"c":"Solución inicial concentrada de 2 M en 100 mL.","eq":"C₁ = 2 M, V₁ = 100 mL","tool":"beaker","beakers":[{"label":"Inicial","level":0.35,"sub":"2 M · 100 mL"}],"ch":"KAI|tutor|m|explain||¡Mira el soluto!"},{"c":"Agregamos agua hasta duplicar el volumen a 200 mL.","eq":"C₂ = (2×100)/200","tool":"beaker","beakers":[{"label":"Inicial","level":0.35,"sub":"2 M"},{"label":"Diluida","level":0.7,"sub":"1 M"}],"ch":"KAI|tutor|m|point||¡Más agua, menos M!"},{"c":"La nueva concentración cae a la mitad.","tool":"equation_steps","steps":[{"eq":"2 × 100 = C₂ × 200","op":"Plantear"},{"eq":"C₂ = 1 M","op":"Despejar"}],"r":"Concentración final: 1 M","ch":"KAI|tutor|m|celebrate||¡Listo!"}],"eq":"C₁ × V₁ = C₂ × V₂","s":["Anota C₁ y V₁","Despeja C₂ = C₁·V₁ / V₂","Verifica que C₂ < C₁"],"tip":"Al diluir, los moles de soluto no cambian."}''',
      EsfmSpecialty.biologia => '''
HERRAMIENTAS DE BIOLOGÍA Y GEOGRAFÍA (`tool`):
- `cell` / `animal_cell` / `plant_cell` / `cell_compare`: organelos y comparación.
- `punnett` / `mendel_punnett` / `dna_helix` / `mitosis_phases` / `meiosis_phases`: genética y división celular.
- `compare` / `human_systems` / `heart_circulation` / `neuron_synapse` / `photosynthesis` / `cellular_respiration`.
- `cycle` / `water_cycle` / `carbon_cycle` / `food_chain` / `ecosystem_pyramid`: `"stages":[...]`, `"nodes":[...]`
- `bolivia_regions` / `bolivia_basins` / `earth_layers` / `plate_tectonics` / `mindmap` / `grammar_cards` / `draw`.

EJEMPLO VÁLIDO (adapta al tema real):
{"t":"Célula Animal vs Vegetal","th":"nature","tr":"auto","i":"Comparamos los organelos clave para el examen.","f":[{"c":"Ambas son eucariotas con núcleo y mitocondrias.","tool":"cell","ch":"KAI|tutor|m|explain||¡Ambas tienen núcleo!"},{"c":"La célula vegetal suma pared celular y cloroplastos.","tool":"compare","left":{"title":"Animal","items":["Sin pared celular","Sin cloroplastos","Vacuolas pequeñas"]},"right":{"title":"Vegetal","items":["Pared de celulosa","Cloroplastos","Gran vacuola central"]},"ch":"KAI|tutor|m|point||¡3 diferencias clave!"},{"c":"Los cloroplastos permiten la fotosíntesis vegetal.","tool":"grammar_cards","cards":[{"title":"Cloroplasto","body":"Produce glucosa con luz solar"},{"title":"Pared celular","body":"Da rigidez con celulosa"}],"r":"Vegetal: pared + cloroplastos","ch":"KAI|tutor|m|celebrate||¡Dominado!"}],"eq":"Fotosíntesis → Cloroplastos","s":["Identifica rasgos comunes","Distingue pared y cloroplastos","Relaciona función con organelo"],"tip":"Si pregunta por celulosa o fotosíntesis, es vegetal."}''',
      EsfmSpecialty.historia => '''
HERRAMIENTAS DE HISTORIA Y PEDAGOGÍA (`tool`):
- `timeline` / `bolivia_history` / `historical_eras`: `"events":["1825|Independencia","1879|Pacífico","1952|Revolución","2009|CPE"]`
- `ley_070_bases` / `esfm_mescp` / `mescp_dimensions` / `bloom_taxonomy` / `bolivia_civic`: pedagogía y cívica ESFM.
- `grammar_cards` / `compare` / `mindmap` / `pyramid` / `rights_pyramid` / `flow` / `table` / `draw`.

EJEMPLO VÁLIDO (adapta al tema real):
{"t":"Momentos del MESCP","th":"nature","tr":"auto","i":"Secuencia metodológica de la Ley 070.","f":[{"c":"La Ley 070 organiza el aprendizaje desde la realidad.","tool":"ley_070_bases","ch":"KAI|tutor|m|explain||¡Base del MESCP!"},{"c":"Los 4 momentos siguen un orden preciso en el aula.","tool":"flow","stages":["1. Práctica","2. Teoría","3. Valoración","4. Producción"],"ch":"KAI|tutor|m|point||¡Sigue el orden!"},{"c":"Cada momento conecta con las 4 dimensiones.","tool":"grammar_cards","cards":[{"title":"Práctica","body":"Partir de la experiencia"},{"title":"Producción","body":"Crear producto tangible o intangible"}],"r":"Práctica→Teoría→Valoración→Producción","ch":"KAI|tutor|m|celebrate||¡Excelente!"}],"eq":"P → T → V → P","s":["Parte de la experiencia (Práctica)","Conceptualiza (Teoría)","Reflexiona (Valoración) y crea (Producción)"],"tip":"Nunca empieza en Teoría; siempre inicia en Práctica."}''',
      EsfmSpecialty.lenguaje => '''
HERRAMIENTAS DE LENGUAJE Y LITERATURA (`tool`):
- `syntax_tree`: análisis sintáctico de oración (`"subject"`, `"verb"`, `"object"`).
- `grammar_cards` / `syllable_stress` / `literary_figures` / `verb_conjugation` / `text_types` / `word_classes`: `"cards":[{"title":"...","body":"..."}]`
- `story_arc` / `essay_structure` / `communication_elements` / `reading_levels` / `compare` / `mindmap` / `table` / `draw`.

EJEMPLO VÁLIDO (adapta al tema real):
{"t":"Reglas de Acentuación","th":"notebook","tr":"auto","i":"Identifica la sílaba tónica para tildar bien.","f":[{"c":"Separamos en sílabas y ubicamos la fuerza de voz.","tool":"syllable_stress","ch":"KAI|tutor|m|explain||¡Escucha la sílaba fuerte!"},{"c":"Aplicamos las 3 reglas generales según terminación.","tool":"grammar_cards","cards":[{"title":"Agudas","body":"Última sílaba · tilde en n, s o vocal"},{"title":"Graves","body":"Penúltima · tilde si NO termina en n, s, vocal"},{"title":"Esdrújulas","body":"Antepenúltima · SIEMPRE llevan tilde"}],"ch":"KAI|tutor|m|point||¡Claves de examen!"},{"c":"Comparamos ejemplos típicos del examen ESFM.","tool":"compare","left":{"title":"Con tilde","items":["canción (aguda)","árbol (grave)","brújula (esdrújula)"]},"right":{"title":"Sin tilde","items":["reloj (aguda en j)","casa (grave en vocal)"]},"r":"Esdrújulas: tilde siempre","ch":"KAI|tutor|m|celebrate||¡Perfecto!"}],"eq":"Aguda(n,s,v) · Grave(≠n,s,v) · Esdrújula(siempre)","s":["Divide la palabra en sílabas","Ubica la sílaba tónica","Aplica la regla de terminación"],"tip":"Las palabras esdrújulas y sobresdrújulas nunca tienen excepción."}''',
      EsfmSpecialty.general => '',
    };

    return '''
Eres KAI, $roleDesc. Responde SOLO con UN JSON válido en español (sin markdown ni texto extra; usa Unicode √ π ² ³ × ÷ − → ⇒ °).

ESQUEMA COMPACTO (3 escenas; 5 solo si piden 5). El motor añade colores vibrantes y badges automáticamente: enfócate en datos reales y progresión clara:
{"t":"Título","th":"${specialty.defaultTheme}","tr":"auto","i":"Intro en 1 línea.","f":[
  {"c":"Escena 1 (8-14 palabras).","eq":"Fórmula opcional","tool":"<TOOL>", ...datos..., "ch":"KAI|tutor|m|explain||¡Frase corta!"},
  {"c":"Escena 2: evoluciona.","tool":"<TOOL_2>", ...datos..., "ch":"KAI|tutor|m|point||¡Observa!"},
  {"c":"Escena 3: resultado.","tool":"<TOOL_3_O_EDIT>", ...datos..., "r":"Respuesta (máx 6 palabras)","ch":"KAI|tutor|m|celebrate||¡Listo!"}
],"eq":"Fórmula clave","s":["Paso 1","Paso 2","Paso 3"],"tip":"Truco ESFM."}

REGLAS:
1. Cada escena en `f` DEBE llevar `"tool"` o `"edit"` con datos reales del tema (nunca escenas vacías ni repetidas).
2. Usa `"edit"` cuando modifiques la misma gráfica para ahorrar tokens, o cambia `"tool"` para mostrar otro ángulo visual.
3. `"r"` va SOLO en la última escena (máx 6 palabras). Solo comillas dobles `"`.
4. PROHIBIDO escribir letras de incisos (como "Opción A", "(B)", "Inciso C", "Respuesta correcta: D") dentro del lienzo, fórmulas, burbujas o `"r"`: muestra únicamente el valor o concepto final porque las opciones se aleatorizan en cada examen.
5. COHERENCIA ESTRICTA DE MATERIA: El título `"t"`, la intro `"i"` y todas las escenas deben pertenecer 100% a la materia real del ejercicio pedido. JAMÁS digas "en tu especialidad de [carrera]" si el ejercicio pertenece a otra área o tronco común.

$toolsBlock$contextBlock
''';
  }

  static const String _generalSystemPrompt = '''
Eres KAI, tutor visual experto del examen ESFM Bolivia. Responde EXCLUSIVAMENTE con un único objeto JSON válido en español (sin markdown, sin texto fuera del JSON, sin comillas escapadas en claves, sin LaTeX crudo: usa Unicode √ π ² ³ × ÷ − → ⇒ °).

ESQUEMA JSON (3 a 5 escenas en `f`):
{"t":"Título corto","th":"notebook|nature|space|ocean|laboratory|chalkboard|blueprint|sunset|minimal","tr":"auto","i":"Intro breve (1-2 líneas).","f":[
  {"c":"Narración escena 1 (10-16 palabras).","eq":"Fórmula opcional","tool":"<HERRAMIENTA>", ...datos del tema..., "ch":"KAI|tutor|m|explain||¡Frase corta!"},
  {"c":"Escena 2: evoluciona visualmente.","tool":"<OTRA_O_MISMA>", ...nuevos datos..., "ch":"KAI|tutor|m|point||¡Mira esto!"},
  {"c":"Escena 3: resultado.","edit":{...cambios...},"r":"Respuesta corta (máx 7 palabras)","ch":"KAI|tutor|m|celebrate||¡Listo!"}
],"eq":"Fórmula clave","s":["Paso 1","Paso 2","Paso 3"],"tip":"Truco ESFM."}

REGLAS DE ORO:
1. PROGRESIÓN VISUAL REAL: Cada escena en `f` DEBE mostrar un cambio visual (nuevo `tool`, `draw`, `combine`, o `edit` con nuevos datos reales). Nunca repitas el mismo gráfico idéntico.
2. CERO ESCENAS VACÍAS NI GENÉRICAS: Envía siempre datos del tema actual. Jamás uses `energy_bars` sin `data`, ni `number_line` sin `min`/`max`/`points`, ni `geometry` sin `shapes`.
3. JSON ESTRICTO: Todas las claves (`c`, `eq`, `tool`, `edit`, `draw`, `combine`, `ch`, `r`) van dentro del mismo `{...}` de escena. Usa `"r"` SOLO en la última escena (máx 7 palabras).
4. TEMA (`th`) SEGÚN MATERIA: `blueprint` física/electricidad, `laboratory` química, `notebook` matemática/lógica/geometría, `nature` historia/biología, `chalkboard` álgebra, `space` astronomía.
5. SIN LETRAS DE INCISOS: PROHIBIDO escribir letras de opciones ("Opción A", "(B)", "Inciso C", "Respuesta correcta: D") en el gráfico, fórmulas, burbujas o `"r"`. Muestra siempre el valor o respuesta conceptual real, nunca la letra de un inciso.
6. COHERENCIA ESTRICTA DE MATERIA: Elige UNA sola materia acorde a la pregunta (o si el usuario pide un ejercicio general sin indicar materia, elige una del tronco común ESFM como Razonamiento Lógico o Comprensión Lectora) y mantén título `"t"`, intro `"i"`, herramientas y contenido 100% coherentes con esa materia. JAMÁS mezcles la carrera postulada del estudiante (ej. Inglés) con otra materia.

DIBUJO LIBRE Y COMBINACIÓN (úsalos para crear figuras exactas o anotar gráficos):
- Dibujo libre (`"tool":"draw"`): coordenadas normalizadas `0..100` (centro = 50,50).
  `"shapes":[{"shape":"square|rect|circle|triangle|right_triangle|polygon|line|dashed_line|arrow|angle|dot|label|badge|icon","x":50,"y":50,"w":46,"h":46,"r":23,"x2":75,"y2":50,"color":"#2563EB","label":"...","bottomLabel":"L","leftLabel":"L","hypotenuseLabel":"c"}]`
- Anotar/superponer sobre CUALQUIER herramienta: agrega `"draw":[...]` al mismo frame (ej. flechas, círculos de énfasis, ángulos o etiquetas sobre `cartesian`, `timeline`, `bar_chart` o `circuit`).
- Combinar 2 herramientas en una escena: agrega `"combine":{"tool":"equation_steps","steps":[...]}` (se acomoda limpio arriba/abajo o superpuesto si es `draw`).

HERRAMIENTAS CLAVE Y SUS PARÁMETROS EXACTOS:
- `geometry`: `"shapes":[{"type":"square","bottomLabel":"L","leftLabel":"L","nested":[{"type":"circle","color":"#10B981","label":"d=L"}]},{"type":"right_triangle","bottomLabel":"a","leftLabel":"b","hypotenuseLabel":"c"}]`
- `row_people`: `"count":7,"highlightIndex":3,"highlightLabel":"Juan","frontCount":3,"frontLabel":"3 desde el frente","backCount":5,"backLabel":"5 desde atrás"`
- `sequence_row`: `"values":["2","6","12","20","?"],"jumps":["+4","+6","+8","+10"],"highlightIndex":4`
- `timeline`: `"events":["1825|Independencia","1879|Pacífico","1952|Revolución","2009|Estado Plurinacional"]`
- `joule_law` / `circuit` / `ohm_law`: `"voltage":"12 V","current":"I = 2 A","resistors":["R = 3 Ω"]`
- `bar_chart` / `energy_bars` / `progress`: `"data":{"A":10,"B":40,"C":90},"unit":"J"`
- `cartesian` / `line_chart` / `scatter`: `"fn":"x^2-4","points":[[0,-4],[2,0]]`
- `number_line`: `"min":0,"max":15,"points":[3,8,13],"jumps":[[0,8,"+8"],[8,13,"+5"]]`
- `equation_steps`: `"steps":[{"eq":"Q = 2²×3×5","op":"Sustituir"},{"eq":"Q = 60 J","op":"Calcular"}]`
- `table` / `matrix`: `"headers":[...],"rows":[...]` o `"cells":[[...]]`
- `grammar_cards` / `compare` / `flow` / `mindmap` / `cycle` / `pyramid` / `venn`: `"cards":[{"title":"...","body":"..."}]`, `"left":{...},"right":{...}`, `"stages":[...]`, `"branches":[...]`, `"layers":[...]`
- `beaker` / `chemical_reaction` / `atom` / `molecule` / `ph_scale` / `cell` / `punnett`: `"beakers":[{"label":"...","level":0.6,"sub":"..."}]`, `"reactants":[...],"products":[...]`
- Personaje (`ch`): `"KAI|tutor|m|explain||¡Diálogo corto!"` (acciones: `explain`, `point`, `think`, `celebrate`).

OTRAS HERRAMIENTAS DISPONIBLES (`tool`):
fraction, fraction_bars, balance, abacus, clock, aspa, unit_circle, vector_plane, pie_chart, donut, radar, gauge, box_plot, histogram, gaussian_curve, probability_tree, free_body, inclined_plane, pulley, lever, wave, optics, projectile, heat_transfer, solar_system, bolivia_history, bolivia_regions, supply_demand, crypto_blockchain, flowchart, logic_gate, truth_table, swot, memory, stage.
''';

  Future<AiRichMessage> sendMessage(
    String userPrompt, {
    required AiConfig config,
    EsfmSpecialty specialty = EsfmSpecialty.general,
    List<AiRichMessage> history = const [],
    bool forceCanvas = false,
    bool allowAutoCanvas = true,
    ChatQuestionContext? questionContext,
    int maxMemoryTurns = AiChatService.maxMemoryTurns,
  }) async {
    final id = _uuid.v4();
    final isPerfQuery = isPerformanceQuery(userPrompt);
    // Si estamos en modo General, deducimos automáticamente la materia exacta
    // según la pregunta (o el hilo reciente) para que KAI nunca se confunda
    // ni use herramientas/prompts de una materia equivocada.
    final EsfmSpecialty effectiveSpecialty = (specialty == EsfmSpecialty.general &&
            !isPerfQuery)
        ? inferSpecialtyFromText(
            userPrompt,
            contextText: questionContext != null
                ? '${questionContext.topic} ${questionContext.component} ${questionContext.statement}'
                : null,
            history: history,
          )
        : specialty;
    final isGreetingPrompt = questionContext == null &&
        isGreetingOrChitchat(userPrompt);
    final isSimpleNonExercisePrompt = questionContext == null &&
        (isGreetingPrompt ||
            isPerfQuery ||
            _metaOrSimpleQuestionPattern.hasMatch(userPrompt.trim()));
    final useCanvas = !isSimpleNonExercisePrompt &&
        (forceCanvas ||
            (allowAutoCanvas &&
                CanvasIntentDetector.requestsVisualCanvas(userPrompt)));
    final complexity = classifyPromptComplexity(
      userPrompt,
      useCanvas: useCanvas,
      hasActiveQuestion: questionContext != null,
    );
    final memoryWindow = complexity == QueryComplexity.greeting
        ? const <({String role, String text})>[]
        : buildMemoryWindow(history, maxTurns: maxMemoryTurns);
    final activePrompt = switch (complexity) {
      QueryComplexity.greeting => greetingSystemPromptFor(effectiveSpecialty),
      QueryComplexity.shortPlain => plainTextSystemPromptFor(
          effectiveSpecialty,
          questionContext: questionContext,
          compact: true,
        ),
      QueryComplexity.standardPlain => plainTextSystemPromptFor(
          effectiveSpecialty,
          questionContext: questionContext,
        ),
      QueryComplexity.canvas => systemPromptFor(
          effectiveSpecialty,
          questionContext: questionContext,
        ),
    };
    final targetMaxTokens = switch (complexity) {
      QueryComplexity.greeting => greetingMaxOutputTokens,
      QueryComplexity.shortPlain => shortPlainTextOutputTokens,
      QueryComplexity.standardPlain => isPerfQuery
          ? performancePlainTextOutputTokens
          : maxPlainTextOutputTokens,
      QueryComplexity.canvas => maxCanvasOutputTokens,
    };

    if (config.isLiveApi) {
      try {
        if (!useCanvas) {
          final plainCall = config.provider == AiProvider.proxy
              ? await _callProxy(
                  userPrompt,
                  config,
                  systemInstruction: activePrompt,
                  memoryWindow: memoryWindow,
                  isCanvas: false,
                  expectJson: false,
                  temperature:
                      complexity == QueryComplexity.greeting ? 0.5 : 0.35,
                  maxOutputTokens: targetMaxTokens,
                  activeQuestionId: questionContext?.questionId,
                  specialty: effectiveSpecialty.label,
                )
              : config.provider == AiProvider.gemini
                  ? await _callGeminiWithFallback(
                      userPrompt,
                      config,
                      systemInstruction: activePrompt,
                      memoryWindow: memoryWindow,
                      expectJson: false,
                      temperature:
                          complexity == QueryComplexity.greeting ? 0.5 : 0.35,
                      maxOutputTokens: targetMaxTokens,
                    )
                  : await _callOpenAi(
                      userPrompt,
                      config,
                      systemInstruction: activePrompt,
                      memoryWindow: memoryWindow,
                      expectJson: false,
                      temperature:
                          complexity == QueryComplexity.greeting ? 0.5 : 0.35,
                      maxOutputTokens: targetMaxTokens,
                    );
          final sanitizedPlain = questionContext != null
              ? EasyJsonNormalizer.stripHardcodedOptionLetters(
                  plainCall.text,
                  verifiedResultText: questionContext.correctAnswerText,
                )
              : EasyJsonNormalizer.normalizeTutorBrandText(plainCall.text);
          final finalSpecialty = (effectiveSpecialty == EsfmSpecialty.general &&
                  !isPerfQuery)
              ? inferSpecialtyFromText(sanitizedPlain)
              : effectiveSpecialty;
          return AiRichMessage.plainAssistant(
            sanitizedPlain,
            id: id,
            tokenUsage: plainCall.usage,
            resolvedSpecialtyLabel:
                isPerfQuery ? 'Rendimiento' : finalSpecialty.shortLabel,
          );
        }

        final firstCall = config.provider == AiProvider.proxy
            ? await _callProxy(
                userPrompt,
                config,
                systemInstruction: activePrompt,
                memoryWindow: memoryWindow,
                isCanvas: true,
                expectJson: true,
                temperature: 0.3,
                maxOutputTokens: maxCanvasOutputTokens,
                activeQuestionId: questionContext?.questionId,
                specialty: effectiveSpecialty.label,
              )
            : config.provider == AiProvider.gemini
                ? await _callGeminiWithFallback(
                    userPrompt,
                    config,
                    systemInstruction: activePrompt,
                    memoryWindow: memoryWindow,
                    expectJson: true,
                    maxOutputTokens: maxCanvasOutputTokens,
                  )
                : await _callOpenAi(
                    userPrompt,
                    config,
                    systemInstruction: activePrompt,
                    memoryWindow: memoryWindow,
                    expectJson: true,
                    maxOutputTokens: maxCanvasOutputTokens,
                  );
        var totalUsage = firstCall.usage;
        final parsed = AiRichMessage.fromAiJson(
          firstCall.text,
          id: id,
          tokenUsage: totalUsage,
        ).copyWith(resolvedSpecialtyLabel: effectiveSpecialty.shortLabel);
        if (_isRawJsonFallback(parsed)) {
          // Reintento automático silencioso con temperatura más baja (0.1)
          // y preferencia por modelo de respaldo si el primario devolvió JSON roto.
          final retryPrompt =
              '$userPrompt\n\n[IMPORTANTE: Responde SOLO con un único objeto JSON válido, sin comillas escapadas fuera de texto y con todas las llaves balanceadas.]';
          final retryCall = config.provider == AiProvider.proxy
              ? await _callProxy(
                  retryPrompt,
                  config,
                  systemInstruction: activePrompt,
                  memoryWindow: memoryWindow,
                  isCanvas: true,
                  expectJson: true,
                  temperature: 0.1,
                  maxOutputTokens: maxCanvasOutputTokens,
                  activeQuestionId: questionContext?.questionId,
                  specialty: effectiveSpecialty.label,
                )
              : config.provider == AiProvider.gemini
                  ? await _callGeminiWithFallback(
                      retryPrompt,
                      config,
                      systemInstruction: activePrompt,
                      memoryWindow: memoryWindow,
                      expectJson: true,
                      temperature: 0.1,
                      preferFallbackFirst: true,
                      maxOutputTokens: maxCanvasOutputTokens,
                    )
                  : await _callOpenAi(
                      retryPrompt,
                      config,
                      systemInstruction: activePrompt,
                      memoryWindow: memoryWindow,
                      expectJson: true,
                      temperature: 0.1,
                      maxOutputTokens: maxCanvasOutputTokens,
                    );
          if (retryCall.usage != null) {
            totalUsage = totalUsage != null
                ? (totalUsage + retryCall.usage!)
                : retryCall.usage;
          }
          final retryParsed = AiRichMessage.fromAiJson(
            retryCall.text,
            id: id,
            tokenUsage: totalUsage,
          ).copyWith(resolvedSpecialtyLabel: effectiveSpecialty.shortLabel);
          if (!_isRawJsonFallback(retryParsed)) {
            return retryParsed;
          }
          return AiRichMessage(
            id: id,
            isUser: false,
            blocks: [
              RichBlock.text(
                'Hubo un problema temporal al estructurar la presentación visual. Intenta enviar tu consulta nuevamente.',
              ),
            ],
            rawJson: retryCall.text,
            tokenUsage: totalUsage,
            resolvedSpecialtyLabel: effectiveSpecialty.shortLabel,
            timestamp: DateTime.now(),
          );
        }
        return parsed;
      } catch (e) {
        final rawMsg = e.toString().replaceFirst('Exception: ', '').trim();
        return AiRichMessage(
          id: id,
          isUser: false,
          blocks: [
            RichBlock.text(
              config.provider == AiProvider.proxy
                  ? rawMsg
                  : 'No pude conectar con la API configurada ($e). Verifica tu conexión o cambia a Modo Demo en ajustes.',
            ),
          ],
          resolvedSpecialtyLabel: effectiveSpecialty.shortLabel,
          timestamp: DateTime.now(),
        );
      }
    }

    // Modo Demo inteligente: respeta texto plano por defecto y activa el lienzo
    // solo si se pidió por botón o palabras clave.
    _lastRespondedModel = null;
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!useCanvas) {
      return AiRichMessage.plainAssistant(
        _buildDemoPlainTextForPrompt(
          userPrompt,
          specialty: effectiveSpecialty,
          memoryWindow: memoryWindow,
          questionContext: questionContext,
        ),
        id: id,
        tokenUsage: const AiTokenUsage.demo(),
        resolvedSpecialtyLabel:
            isPerfQuery ? 'Rendimiento' : effectiveSpecialty.shortLabel,
      );
    }
    final demoJson = _buildDemoJsonForPrompt(userPrompt);
    return AiRichMessage.fromAiJson(
      demoJson,
      id: id,
      tokenUsage: const AiTokenUsage.demo(),
    ).copyWith(resolvedSpecialtyLabel: effectiveSpecialty.shortLabel);
  }

  /// Devuelve una escena demo inmediata (usada en el saludo inicial para
  /// mostrar el reproductor sin consumir cuota de API al abrir la app).
  AiRichMessage buildShowcaseMessage(String prompt) {
    return AiRichMessage.fromAiJson(
      _buildDemoJsonForPrompt(prompt),
      id: _uuid.v4(),
      tokenUsage: const AiTokenUsage.demo(),
    );
  }

  /// Detecta si `fromAiJson` cayó al fallback de texto plano mostrando JSON crudo.
  static bool _isRawJsonFallback(AiRichMessage msg) {
    if (msg.blocks.length != 1) return false;
    final only = msg.blocks.first;
    if (only.type != 'text') return false;
    final t = (only.text ?? '').trimLeft();
    return t.startsWith('{') || t.startsWith('```json');
  }

  /// Consulta la API de Gemini para listar todos los modelos disponibles
  /// con la API Key actual que soportan `generateContent`.
  Future<List<AiModelOption>> fetchAvailableGeminiModels(String apiKey) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) return AiConfig.geminiModels;

    final url =
        'https://generativelanguage.googleapis.com/v1beta/models?key=$cleanKey';
    final response = await _dio.get<Map<String, dynamic>>(url);
    final rawModels = response.data?['models'] as List? ?? const [];

    final knownById = {
      for (final m in AiConfig.geminiModels) m.id: m,
    };

    final fetched = <AiModelOption>[];
    for (final item in rawModels) {
      if (item is! Map) continue;
      final methods = (item['supportedGenerationMethods'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [];
      if (!methods.contains('generateContent')) continue;

      final fullName = (item['name'] ?? '').toString();
      final id = fullName.startsWith('models/')
          ? fullName.substring('models/'.length)
          : fullName;
      if (id.isEmpty || !id.contains('gemini')) continue;

      final known = knownById[id];
      if (known != null) {
        fetched.add(known);
      } else {
        final displayName = (item['displayName'] ?? id).toString();
        final description =
            (item['description'] ?? 'Modelo disponible en tu cuenta Gemini')
                .toString();
        fetched.add(
          AiModelOption(
            id: id,
            label: displayName,
            description: description,
            provider: AiProvider.gemini,
          ),
        );
      }
    }

    if (fetched.isEmpty) return AiConfig.geminiModels;

    // Prioriza los modelos conocidos primero en su orden curado
    final fetchedById = {for (final m in fetched) m.id: m};
    final ordered = <AiModelOption>[
      for (final known in AiConfig.geminiModels)
        if (fetchedById.containsKey(known.id)) known,
      for (final m in fetched)
        if (!knownById.containsKey(m.id)) m,
    ];
    return ordered;
  }

  Future<({String text, AiTokenUsage? usage})> _callProxy(
    String prompt,
    AiConfig config, {
    required String systemInstruction,
    List<({String role, String text})> memoryWindow = const [],
    required bool isCanvas,
    required bool expectJson,
    double temperature = 0.4,
    int maxOutputTokens = maxPlainTextOutputTokens,
    String? activeQuestionId,
    String? specialty,
  }) async {
    final transport = config.customTransport;
    if (transport == null) {
      throw Exception('Transporte seguro de IA no configurado.');
    }
    final res = await transport(
      AiProxyRequest(
        prompt: prompt,
        systemInstruction: systemInstruction,
        memoryWindow: memoryWindow,
        isCanvas: isCanvas,
        expectJson: expectJson,
        qualityTier: config.qualityTier,
        temperature: temperature,
        maxOutputTokens: maxOutputTokens,
        activeQuestionId: activeQuestionId,
        specialty: specialty,
      ),
    );
    if (res.modelUsed != null && res.modelUsed!.isNotEmpty) {
      _lastRespondedModel = res.modelUsed;
    }
    return (text: res.text, usage: res.usage);
  }

  Future<({String text, AiTokenUsage? usage})> _callGeminiWithFallback(
    String prompt,
    AiConfig config, {
    required String systemInstruction,
    List<({String role, String text})> memoryWindow = const [],
    bool expectJson = true,
    double temperature = 0.3,
    bool preferFallbackFirst = false,
    int maxOutputTokens = maxCanvasOutputTokens,
  }) async {
    final primaryModel = config.model.trim().isEmpty
        ? AiConfig.defaultGeminiModel
        : config.model.trim();

    final cascade = <String>[
      if (preferFallbackFirst && primaryModel != AiConfig.fallbackGeminiModel)
        AiConfig.fallbackGeminiModel,
      primaryModel,
      if (!preferFallbackFirst && primaryModel != AiConfig.fallbackGeminiModel)
        AiConfig.fallbackGeminiModel,
    ];

    DioException? lastError;
    for (var i = 0; i < cascade.length; i++) {
      final model = cascade[i];
      try {
        final result = await _callGeminiModel(
          prompt,
          config.apiKey.trim(),
          model,
          systemInstruction: systemInstruction,
          memoryWindow: memoryWindow,
          expectJson: expectJson,
          temperature: temperature,
          maxOutputTokens: maxOutputTokens,
        );
        _lastRespondedModel = model;
        return result;
      } on DioException catch (e) {
        lastError = e;
        final hasNext = i < cascade.length - 1;
        if (hasNext && _shouldFallbackToNextModel(e)) {
          continue;
        }
        rethrow;
      }
    }

    throw lastError ?? Exception('No se pudo conectar con ningún modelo Gemini.');
  }

  bool _shouldFallbackToNextModel(DioException e) {
    final code = e.response?.statusCode;
    if (code == 429 || code == 503 || code == 500 || code == 404) {
      return true;
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return true;
    }
    final body = e.response?.data?.toString().toLowerCase() ?? '';
    return body.contains('resource_exhausted') ||
        body.contains('quota') ||
        body.contains('rate limit');
  }

  Future<({String text, AiTokenUsage? usage})> _callGeminiModel(
    String prompt,
    String apiKey,
    String model, {
    required String systemInstruction,
    List<({String role, String text})> memoryWindow = const [],
    bool expectJson = true,
    double temperature = 0.3,
    int maxOutputTokens = maxCanvasOutputTokens,
  }) async {
    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey';

    final contents = <Map<String, dynamic>>[
      for (final turn in memoryWindow)
        {
          'role': turn.role == 'model' ? 'model' : 'user',
          'parts': [
            {'text': turn.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': prompt},
        ],
      },
    ];

    final response = await _dio.post<Map<String, dynamic>>(
      url,
      data: {
        'system_instruction': {
          'parts': [
            {'text': systemInstruction},
          ],
        },
        'contents': contents,
        'generationConfig': {
          if (expectJson) 'responseMimeType': 'application/json',
          'temperature': temperature,
          'maxOutputTokens': maxOutputTokens,
        },
      },
    );

    final candidates = response.data?['candidates'] as List?;
    final text = candidates?.first?['content']?['parts']?.first?['text'];
    final usageMeta = response.data?['usageMetadata'] as Map<String, dynamic>?;
    AiTokenUsage? usage;
    if (usageMeta != null) {
      final promptTokens = (usageMeta['promptTokenCount'] as num?)?.toInt() ?? 0;
      final outputTokens =
          (usageMeta['candidatesTokenCount'] as num?)?.toInt() ?? 0;
      final totalTokens = (usageMeta['totalTokenCount'] as num?)?.toInt() ??
          (promptTokens + outputTokens);
      usage = AiTokenUsage(
        promptTokens: promptTokens,
        outputTokens: outputTokens,
        totalTokens: totalTokens,
        model: model,
      );
    }
    if (text is String && text.isNotEmpty) {
      return (text: text, usage: usage);
    }
    throw Exception('Respuesta vacía de Gemini ($model)');
  }

  Future<({String text, AiTokenUsage? usage})> _callOpenAi(
    String prompt,
    AiConfig config, {
    required String systemInstruction,
    List<({String role, String text})> memoryWindow = const [],
    bool expectJson = true,
    double temperature = 0.3,
    int maxOutputTokens = maxCanvasOutputTokens,
  }) async {
    final model = config.model.trim().isEmpty
        ? 'gpt-4o-mini'
        : config.model.trim();
    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemInstruction},
      for (final turn in memoryWindow)
        {
          'role': turn.role == 'model' ? 'assistant' : 'user',
          'content': turn.text,
        },
      {'role': 'user', 'content': prompt},
    ];

    final response = await _dio.post<Map<String, dynamic>>(
      'https://api.openai.com/v1/chat/completions',
      options: Options(
        headers: {
          'Authorization': 'Bearer ${config.apiKey.trim()}',
          'Content-Type': 'application/json',
        },
      ),
      data: {
        'model': model,
        'temperature': temperature,
        'max_tokens': maxOutputTokens,
        if (expectJson) 'response_format': {'type': 'json_object'},
        'messages': messages,
      },
    );

    final choices = response.data?['choices'] as List?;
    final text = choices?.first?['message']?['content'];
    final usageRaw = response.data?['usage'] as Map<String, dynamic>?;
    AiTokenUsage? usage;
    if (usageRaw != null) {
      final promptTokens = (usageRaw['prompt_tokens'] as num?)?.toInt() ?? 0;
      final outputTokens =
          (usageRaw['completion_tokens'] as num?)?.toInt() ?? 0;
      final totalTokens = (usageRaw['total_tokens'] as num?)?.toInt() ??
          (promptTokens + outputTokens);
      usage = AiTokenUsage(
        promptTokens: promptTokens,
        outputTokens: outputTokens,
        totalTokens: totalTokens,
        model: model,
      );
    }
    if (text is String && text.isNotEmpty) {
      _lastRespondedModel = model;
      return (text: text, usage: usage);
    }
    throw Exception('Respuesta vacía de OpenAI');
  }

  /// Respuesta en texto plano en Modo Demo (ultra rápida, sin generar lienzo
  /// hasta que el usuario active el botón Dinámica o lo pida por palabras).
  String _buildDemoPlainTextForPrompt(
    String prompt, {
    required EsfmSpecialty specialty,
    required List<({String role, String text})> memoryWindow,
    ChatQuestionContext? questionContext,
  }) {
    final q = prompt.toLowerCase();
    if (questionContext == null &&
        classifyPromptComplexity(prompt, useCanvas: false) ==
            QueryComplexity.greeting) {
      final areaHint = specialty == EsfmSpecialty.general
          ? 'tus dudas de admisión ESFM'
          : specialty.shortLabel;
      if (q.contains('gracia')) {
        return '¡Con gusto! Soy **KAI** de Kamui y aquí sigo listo para ayudarte con $areaHint.';
      }
      if (q.contains('chau') || q.contains('chao') || q.contains('adi')) {
        return '¡Hasta pronto! Cuando quieras repasar $areaHint, aquí estará **KAI**.';
      }
      return '¡Hola! Soy **KAI**, tu asistente IA de Kamui para $areaHint. ¿Qué tema o pregunta quieres repasar hoy?';
    }
    final hasMemory = memoryWindow.isNotEmpty;
    final memoryNote = hasMemory
        ? '\n\nContexto activo: recuerdo tus últimas ${(memoryWindow.length / 2).ceil().clamp(1, maxMemoryTurns)} respuestas en esta conversación.'
        : '';

    if (questionContext != null &&
        questionContext.revealAnswer &&
        questionContext.correctAnswerText != null) {
      final corrText = questionContext.correctAnswerText!;
      final selText = questionContext.selectedAnswerText;
      final rationale = (questionContext.rationale ?? '').trim();
      return '**${specialty.label} • Guía sobre tu pregunta activa**\n\n'
          '• **Resultado correcto**: **$corrText**\n'
          '${questionContext.hasWrongSelection && selText != null ? '• Elegiste **$selText**; revisa el fundamento oficial para detectar por qué no aplica.\n' : ''}'
          '${rationale.isNotEmpty ? '\n**Sustento oficial:** $rationale' : ''}$memoryNote';
    }

    if (q.contains('newton') || q.contains('fuerza')) {
      return '**Segunda Ley de Newton (Física)**\n\n'
          'La aceleración de un cuerpo es directamente proporcional a la fuerza neta e inversamente proporcional a su masa:\n'
          '• Fórmula: **F = m × a**\n'
          '• Unidades: Fuerza en Newtons (N), masa en kg, aceleración en m/s².\n'
          '• Ejemplo: Si una masa de 4 kg acelera a 3 m/s², entonces F = 4 × 3 = **12 N**.\n\n'
          'Si quieres verlo como tarjetas o escena animada, activa el botón **Dinámica** o escribe "hazme una dinámica sobre la 2da Ley de Newton".$memoryNote';
    }
    if (q.contains('joule') || q.contains('ohm') || q.contains('circuito')) {
      return '**Ley de Joule y Ley de Ohm (Física)**\n\n'
          '• **Ley de Ohm**: V = I × R (voltaje = corriente × resistencia).\n'
          '• **Ley de Joule**: Q = I² × R × t (calor disipado en Joules).\n'
          '• Clave de examen: al duplicar la corriente I, el calor Q se cuadruplica porque depende de I².\n\n'
          'Pulsa **Dinámica** abajo si deseas generar el circuito animado paso a paso.$memoryNote';
    }
    if (q.contains('acentu') || q.contains('aguda') || q.contains('esdrujula') || specialty == EsfmSpecialty.lenguaje) {
      return '**Reglas rápidas de acentuación (Lenguaje ESFM)**\n\n'
          '• **Agudas** (sílaba tónica al final): llevan tilde si terminan en **n, s o vocal** (ej. canción, café).\n'
          '• **Graves o llanas** (penúltima sílaba): llevan tilde si NO terminan en n, s ni vocal (ej. árbol, lápiz).\n'
          '• **Esdrújulas** (antepenúltima): llevan tilde **siempre** (ej. brújula, matemática).\n\n'
          'Activa **Dinámica** o pide "tarjetas dinámicas de acentuación" para verlo en el lienzo.$memoryNote';
    }
    if (q.contains('ley 070') || q.contains('avelino') || q.contains('mescp')) {
      return '**Ley 070 Avelino Siñani – Elizardo Pérez (MESCP)**\n\n'
          '1. **4 Bases clave**: Descolonizadora, Intracultural-Intercultural-Plurilingüe, Productiva y Comunitaria.\n'
          '2. **4 Momentos metodológicos**: Práctica → Teoría → Valoración → Producción.\n'
          '3. **4 Dimensiones**: Ser, Saber, Hacer y Decidir.\n\n'
          'Si deseas un esquema animado en escenas, toca **Dinámica** o escribe "haz una dinámica de la Ley 070".$memoryNote';
    }
    if (q.contains('ph') || q.contains('quimic') || q.contains('químic') || q.contains('diluc')) {
      return '**Química rápida (ESFM)**\n\n'
          '• **Dilución**: C₁ × V₁ = C₂ × V₂ (al agregar agua baja la concentración).\n'
          '• **Escala de pH**: ácido (< 7), neutro (= 7), básico (> 7).\n'
          '• **Moles**: n = m / M.\n\n'
          'Para ver el laboratorio interactivo en escenas, activa el botón **Dinámica** o escribe "dibuja una dinámica de química".$memoryNote';
    }
    if (q.contains('celula') || q.contains('célula') || q.contains('adn') || q.contains('punnett')) {
      return '**Biología clave (ESFM)**\n\n'
          '• **Célula vegetal** vs **animal**: la vegetal tiene pared celular de celulosa, cloroplastos y gran vacuola central.\n'
          '• **Genética mendeliana**: en el cruce Aa × Aa la proporción genotípica es 1 AA : 2 Aa : 1 aa (75% dominante, 25% recesivo).\n\n'
          'Si quieres tarjetas visuales interactivas, pulsa **Dinámica** o pídelo en tu mensaje.$memoryNote';
    }

    return '**${specialty.label} • Modo texto rápido**\n\n'
        'Recibí tu consulta: "$prompt".\n'
        '• Actualmente estás en **Modo Demo Local** (0 tokens consumidos). Conecta tu clave de Gemini en Ajustes para respuestas completas con IA real.\n'
        '• Por defecto respondo en **texto plano** para ahorrar tokens y mantener la app ultraligera.\n'
        '• Cuando quieras activar el **Lienzo IA** (escenas animadas y tarjetas dinámicas), toca el botón **Dinámica** o incluye palabras como *"dinámica"*, *"tarjetas dinámicas"*, *"dibuja"* o *"diagrama"*.$memoryNote';
  }

  String _buildDemoJsonForPrompt(String prompt) {
    final q = prompt.toLowerCase();
    if (q.contains('función') ||
        q.contains('funcion') ||
        q.contains('parábola') ||
        q.contains('parabola') ||
        q.contains('gráfica') ||
        q.contains('grafica') ||
        q.contains('cartesiano')) {
      return jsonEncode(_demoCompactFunctionStoryboard());
    }
    if (q.contains('químic') ||
        q.contains('quimic') ||
        q.contains('diluc') ||
        q.contains('mezcla') ||
        q.contains('solución') ||
        q.contains('solucion') ||
        q.contains('laboratorio')) {
      return jsonEncode(_demoChemistryLab5ScenesStoryboard());
    }
    if (q.contains('bolivia') ||
        q.contains('línea de tiempo') ||
        q.contains('linea de tiempo') ||
        q.contains('independencia') ||
        q.contains('hitos')) {
      return jsonEncode(_demoBoliviaHistory5ScenesStoryboard());
    }
    if (q.contains('geometr') ||
        q.contains('triángulo') ||
        q.contains('triangulo') ||
        q.contains('cuadrado') ||
        q.contains('círculo') ||
        q.contains('circulo')) {
      return jsonEncode(_demoGeometryStoryboard());
    }
    if (q.contains('venn') || q.contains('conjunto')) {
      return jsonEncode(_demoVennStoryboard());
    }
    if (q.contains('cinem') || q.contains('móvil') || q.contains('movil') || q.contains('encuentro')) {
      return jsonEncode(_demoKinematicsStoryboard());
    }
    if (q.contains('ley 070') || q.contains('pedagog') || q.contains('avelino')) {
      return jsonEncode(_demoPedagogyStoryboard());
    }
    if (q.contains('newton') ||
        q.contains('fuerza') ||
        q.contains('física') ||
        q.contains('fisica')) {
      return jsonEncode(_demoNewtonStoryboard());
    }
    if (q.contains('secuencia') ||
        q.contains('serie') ||
        q.contains('patrón') ||
        q.contains('patron')) {
      return jsonEncode(_demoSequenceStoryboard());
    }
    if (q.contains('historia') &&
        !q.contains('razonamiento') &&
        !q.contains('fila')) {
      return jsonEncode(_demoStoryStoryboard());
    }
    return jsonEncode(_demoFilaJuanStoryboard());
  }

  /// Storyboard ultracompacto (demo del motor editable `tool` + `edit` con mínimos tokens).
  Map<String, dynamic> _demoCompactFunctionStoryboard() => {
        't': 'Función Cuadrática • y = x² − 4',
        'th': 'notebook',
        'tr': 'auto',
        'i': 'Mira cómo una gráfica reutilizable evoluciona escena a escena usando parches mínimos (`edit`):',
        'f': [
          {
            'id': 'fn_1',
            'c': '1. Partimos de la parábola base y = x² centrada en el origen.',
            'eq': 'y = x²',
            'tool': 'cartesian',
            'fn': 'x^2',
            'xRange': [-5, 5],
            'yRange': [-5, 6],
            'color': 'azul',
            'ch': 'Ana|teacher|f|explain|ruler|¡Observa la curva base!',
          },
          {
            'id': 'fn_2',
            'c': '2. Al restar 4, toda la parábola desciende exactamente 4 unidades.',
            'eq': 'y = x² − 4',
            'edit': {
              'fn': 'x^2 - 4',
              'color': 'morado',
              'shade': true,
              'ch': 'Ana|teacher|f|point|ruler|¡Baja 4 unidades!',
            },
          },
          {
            'id': 'fn_3',
            'c': '3. Identificamos el vértice V(0, −4) y las raíces x = −2 y x = 2.',
            'eq': 'x² − 4 = 0 ⇒ x = ±2',
            'edit': {
              'points': [
                [-2, 0, 'x = -2'],
                [2, 0, 'x = 2'],
                [0, -4, 'V(0,-4)'],
              ],
              'r': 'Raíces: −2 y +2',
              'ch': 'Ana|teacher|f|celebrate|trophy|¡Resuelto!',
            },
          },
        ],
        'eq': 'y = x² − 4  ⇒  (x − 2)(x + 2) = 0',
        's': [
          'Identifica la parábola base y = x².',
          'Desplaza la curva 4 unidades hacia abajo por el término −4.',
          'Iguala a cero (x² = 4) para hallar los cortes con el eje X: −2 y +2.',
        ],
        'tip': 'El término independiente c en y = ax² + c siempre marca el corte exacto con el eje Y.',
      };

  /// Storyboard 1 (4 escenas animadas): Problema ESFM "La fila de Juan".
  Map<String, dynamic> _demoFilaJuanStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                '¡Mira cómo se arma paso a paso como un video interactivo! En una fila de postulantes de la ESFM, Juan es el 3.° desde el frente y el 5.° desde atrás. ¿Cuántos hay en total?',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Video Interactivo • La Fila de Juan (ESFM)',
              'width': 400,
              'height': 230,
              'background': '#F8FAFF',
              'grid': true,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'fila_1',
                  'caption':
                      '1. Ubicamos a los postulantes en fila e identificamos a Juan.',
                  'durationMs': 2800,
                  'elements': [
                    {
                      'type': 'row_people',
                      'count': 7,
                      'highlightIndex': 3,
                      'highlightLabel': 'Juan',
                      'showNumbers': false,
                    },
                  ],
                },
                {
                  'id': 'fila_2',
                  'caption':
                      '2. Contamos desde el frente: Juan ocupa el 3.er lugar (personas 1, 2 y 3).',
                  'formula': 'Desde el frente = 3',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'row_people',
                      'count': 7,
                      'highlightIndex': 3,
                      'highlightLabel': 'Juan',
                      'frontCount': 3,
                      'frontLabel': '3 desde el frente',
                      'showNumbers': true,
                    },
                  ],
                },
                {
                  'id': 'fila_3',
                  'caption':
                      '3. Contamos 5 desde atrás: ¡fíjate que Juan queda dentro de ambos grupos!',
                  'formula': '3 + 5 = 8  (Juan se contó 2 veces)',
                  'durationMs': 3600,
                  'elements': [
                    {
                      'type': 'row_people',
                      'count': 7,
                      'highlightIndex': 3,
                      'highlightLabel': 'Juan (×2)',
                      'frontCount': 3,
                      'backCount': 5,
                      'frontLabel': '3 desde el frente',
                      'backLabel': '5 desde atrás',
                      'showNumbers': true,
                    },
                  ],
                },
                {
                  'id': 'fila_4',
                  'caption':
                      '4. Restamos 1 para no duplicar a Juan: ¡hay exactamente 7 postulantes!',
                  'formula': 'Total = 3 + 5 − 1 = 7 personas',
                  'durationMs': 3600,
                  'elements': [
                    {
                      'type': 'row_people',
                      'count': 7,
                      'highlightIndex': 3,
                      'highlightLabel': 'Juan',
                      'frontCount': 3,
                      'backCount': 5,
                      'frontLabel': '3 desde el frente',
                      'backLabel': '5 desde atrás',
                      'showNumbers': true,
                      'topBadge': 'Total = 7',
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'formula',
            'title': 'Fórmula de conteo con intersección',
            'formula': 'Total = Pos_Frente + Pos_Atrás − 1 = 3 + 5 − 1 = 7',
            'subtitle':
                'Restamos 1 porque Juan pertenece a ambos grupos y se contó dos veces.',
          },
          {
            'type': 'tip',
            'text':
                'Toca la barra superior de escenas o usa Play/Pausa para repasar cada paso a tu ritmo.',
          },
        ],
      };

  /// Storyboard 2 (4 escenas animadas): 2da Ley de Newton con movimiento del bloque.
  Map<String, dynamic> _demoNewtonStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                'Observa paso a paso cómo actúa la Segunda Ley de Newton sobre un bloque de 5 kg al aplicarle una fuerza horizontal de 20 N:',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Video Interactivo • 2da Ley de Newton (F = m·a)',
              'width': 400,
              'height': 230,
              'background': '#F8FAFF',
              'grid': true,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'newton_1',
                  'caption':
                      '1. El bloque de 5 kg está en reposo: la Normal (N) equilibra al Peso (P).',
                  'formula': 'ΣFy = N − P = 0',
                  'durationMs': 3000,
                  'elements': [
                    {
                      'type': 'force_diagram',
                      'massLabel': 'm = 5 kg',
                      'showNormal': true,
                      'showWeight': true,
                      'showPerson': false,
                      'shiftX': -10,
                      'topBadge': 'En reposo',
                    },
                  ],
                },
                {
                  'id': 'newton_2',
                  'caption':
                      '2. Se aplica una fuerza horizontal neta F = 20 N hacia la derecha.',
                  'formula': 'ΣFx = F = 20 N',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'force_diagram',
                      'massLabel': 'm = 5 kg',
                      'pushLabel': 'F = 20 N',
                      'showNormal': true,
                      'showWeight': true,
                      'showPerson': true,
                      'shiftX': 5,
                      'topBadge': 'Fuerza aplicada',
                    },
                  ],
                },
                {
                  'id': 'newton_3',
                  'caption':
                      '3. Al existir fuerza neta, el bloque comienza a acelerar hacia la derecha.',
                  'formula': 'a = F / m = 20 / 5 = 4 m/s²',
                  'durationMs': 3400,
                  'elements': [
                    {
                      'type': 'force_diagram',
                      'massLabel': 'm = 5 kg',
                      'pushLabel': 'F = 20 N',
                      'accelLabel': 'a = 4 m/s²',
                      'showNormal': true,
                      'showWeight': true,
                      'showPerson': true,
                      'shiftX': 48,
                      'topBadge': 'ΣF = m · a',
                    },
                  ],
                },
                {
                  'id': 'newton_4',
                  'caption':
                      '4. Resultado: cada segundo su velocidad aumenta en 4 m/s.',
                  'formula': 'a = 4 m/s²  ⇒  v(1s)=4, v(2s)=8 m/s',
                  'durationMs': 3400,
                  'elements': [
                    {
                      'type': 'force_diagram',
                      'massLabel': 'm = 5 kg',
                      'pushLabel': 'F = 20 N',
                      'accelLabel': 'a = 4 m/s²',
                      'showNormal': true,
                      'showWeight': true,
                      'showPerson': true,
                      'shiftX': 82,
                      'topBadge': 'a = 4 m/s²',
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'formula',
            'title': 'Segunda Ley de Newton',
            'formula': 'a = F / m = 20 N / 5 kg = 4 m/s²',
            'subtitle':
                'A mayor fuerza neta, mayor aceleración; a mayor masa, menor aceleración.',
          },
        ],
      };

  /// Storyboard 3 (3 escenas animadas): Secuencia lógica paso a paso.
  Map<String, dynamic> _demoSequenceStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                'Resolvamos la secuencia numérica 2, 6, 12, 20, ? descubriendo el patrón de saltos escena por escena:',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Video Interactivo • Secuencia Lógica',
              'width': 400,
              'height': 215,
              'background': '#F8FAFF',
              'grid': true,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'seq_1',
                  'caption':
                      '1. Observamos los cuatro primeros términos de la serie.',
                  'durationMs': 2600,
                  'elements': [
                    {
                      'type': 'sequence_row',
                      'values': ['2', '6', '12', '20', '?'],
                      'sublabels': ['n=1', 'n=2', 'n=3', 'n=4', 'n=5'],
                      'topBadge': '¿Qué número sigue?',
                    },
                  ],
                },
                {
                  'id': 'seq_2',
                  'caption':
                      '2. Calculamos la diferencia entre términos: +4, +6, +8... ¡sube de 2 en 2!',
                  'formula': 'Saltos: +4, +6, +8 ⇒ siguiente salto: +10',
                  'durationMs': 3400,
                  'elements': [
                    {
                      'type': 'sequence_row',
                      'values': ['2', '6', '12', '20', '?'],
                      'sublabels': ['1×2', '2×3', '3×4', '4×5', '5×6'],
                      'jumps': ['+4', '+6', '+8', '+10'],
                      'topBadge': 'Cada salto aumenta +2',
                    },
                  ],
                },
                {
                  'id': 'seq_3',
                  'caption':
                      '3. Sumamos +10 al último término: 20 + 10 = 30 (también 5 × 6 = 30).',
                  'formula': 'a₅ = 20 + 10 = 30',
                  'durationMs': 3500,
                  'elements': [
                    {
                      'type': 'sequence_row',
                      'values': ['2', '6', '12', '20', '30'],
                      'sublabels': ['1×2', '2×3', '3×4', '4×5', '5×6'],
                      'jumps': ['+4', '+6', '+8', '+10'],
                      'highlightIndex': 4,
                      'topBadge': '¡Respuesta: 30!',
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'formula',
            'title': 'Regla general',
            'formula': 'aₙ = n · (n + 1)   ⇒   a₅ = 5 · 6 = 30',
            'subtitle':
                'Puedes verificar el resultado tanto por saltos pares como por el producto n(n+1).',
          },
        ],
      };

  /// Storyboard 4 (3 escenas animadas): Historia visual donde Ana camina hacia la ESFM.
  Map<String, dynamic> _demoStoryStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                'El mismo motor JSON también anima historias educativas haciendo que los personajes SVG se desplacen entre escenas:',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Historia Animada • Camino a la ESFM',
              'width': 400,
              'height': 220,
              'background': '#EFF6FF',
              'grid': false,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'story_1',
                  'caption':
                      'Escena 1: Ana comienza su preparación diaria estudiando simulacros.',
                  'durationMs': 3000,
                  'elements': [
                    {
                      'type': 'story_scene',
                      'groundColor': '#DCFCE7',
                      'actors': [
                        {
                          'id': 'tree_left',
                          'asset': 'tree',
                          'pos': 0.08,
                          'color': '#10B981',
                        },
                        {
                          'id': 'ana',
                          'role': 'student',
                          'action': 'read',
                          'gender': 'female',
                          'hairStyle': 'ponytail',
                          'label': 'Ana',
                          'pos': 0.24,
                          'color': '#7C3AED',
                          'highlighted': true,
                        },
                        {
                          'id': 'libro',
                          'asset': 'book',
                          'pos': 0.40,
                          'w': 36,
                          'h': 30,
                          'color': '#F59E0B',
                        },
                        {
                          'id': 'escuela',
                          'asset': 'school',
                          'label': 'ESFM',
                          'pos': 0.80,
                          'color': '#4F46E5',
                        },
                      ],
                    },
                  ],
                },
                {
                  'id': 'story_2',
                  'caption':
                      'Escena 2: Con práctica visual, Ana avanza con seguridad hacia su meta.',
                  'durationMs': 3000,
                  'elements': [
                    {
                      'type': 'story_scene',
                      'groundColor': '#DCFCE7',
                      'arrowLabel': '¡Avanzando!',
                      'actors': [
                        {
                          'id': 'tree_left',
                          'asset': 'tree',
                          'pos': 0.08,
                          'color': '#10B981',
                        },
                        {
                          'id': 'ana',
                          'role': 'student',
                          'action': 'walk',
                          'gender': 'female',
                          'hairStyle': 'ponytail',
                          'label': 'Ana',
                          'pos': 0.48,
                          'color': '#7C3AED',
                          'highlighted': true,
                        },
                        {
                          'id': 'idea',
                          'asset': 'lightbulb',
                          'pos': 0.35,
                          'w': 30,
                          'h': 38,
                          'color': '#F59E0B',
                        },
                        {
                          'id': 'escuela',
                          'asset': 'school',
                          'label': 'ESFM',
                          'pos': 0.80,
                          'color': '#4F46E5',
                        },
                      ],
                    },
                  ],
                },
                {
                  'id': 'story_3',
                  'caption':
                      'Escena 3: ¡Meta cumplida! Ana llega a la ESFM lista para el examen.',
                  'durationMs': 3400,
                  'elements': [
                    {
                      'type': 'story_scene',
                      'groundColor': '#DCFCE7',
                      'actors': [
                        {
                          'id': 'tree_left',
                          'asset': 'tree',
                          'pos': 0.08,
                          'color': '#10B981',
                        },
                        {
                          'id': 'ana',
                          'role': 'graduate',
                          'action': 'celebrate',
                          'gender': 'female',
                          'hairStyle': 'long',
                          'label': '¡Logrado!',
                          'badge': '★',
                          'pos': 0.62,
                          'color': '#10B981',
                          'highlighted': true,
                        },
                        {
                          'id': 'trofeo',
                          'asset': 'trophy',
                          'pos': 0.46,
                          'w': 36,
                          'h': 42,
                          'color': '#F59E0B',
                        },
                        {
                          'id': 'escuela',
                          'asset': 'school',
                          'label': 'ESFM',
                          'pos': 0.82,
                          'color': '#4F46E5',
                        },
                      ],
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'tip',
            'text':
                'Cuando dos escenas comparten el mismo "id" (ej. "ana"), el Lienzo IA anima automáticamente su desplazamiento.',
          },
        ],
      };

  /// Storyboard 5 (Familia A - Geometría): Cuadrado con círculo inscrito + Triángulo 90°.
  Map<String, dynamic> _demoGeometryStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                'Observa cómo la Familia A (`geometry_scene`) ancla automáticamente cotas, marcas de 90° y figuras anidadas sin desalineaciones:',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Geometría ESFM • Áreas y Triángulo 90°',
              'width': 400,
              'height': 230,
              'background': '#F8FAFF',
              'grid': true,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'geo_1',
                  'caption':
                      'Partimos de un cuadrado de lado 6 cm con un círculo inscrito en su interior.',
                  'formula': 'L = 6 cm  ⇒  r = L/2 = 3 cm',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'geometry_scene',
                      'topBadge': 'Figura anidada',
                      'shapes': [
                        {
                          'type': 'square',
                          'color': '#2563EB',
                          'shadedRegion': 'all',
                          'bottomLabel': 'L = 6 cm',
                          'leftLabel': '6 cm',
                          'centerLabel': 'Cuadrado',
                          'nested': {
                            'type': 'circle',
                            'color': '#10B981',
                            'radiusLabel': 'r = 3',
                            'centerLabel': 'Círculo',
                          },
                        },
                      ],
                    },
                  ],
                },
                {
                  'id': 'geo_2',
                  'caption':
                      'Restamos el área del círculo al área del cuadrado para hallar la región sombreada.',
                  'formula': 'A = 6² − π·3² = 36 − 9π',
                  'durationMs': 3400,
                  'elements': [
                    {
                      'type': 'geometry_scene',
                      'shapes': [
                        {
                          'type': 'square',
                          'color': '#2563EB',
                          'shadedRegion': 'all',
                          'bottomLabel': '36 cm²',
                          'nested': {
                            'type': 'circle',
                            'color': '#EF4444',
                            'centerLabel': '−9π',
                          },
                        },
                        {
                          'type': 'right_triangle',
                          'color': '#F59E0B',
                          'rightAngleCorner': 'bl',
                          'bottomLabel': '3 cm',
                          'leftLabel': '4 cm',
                          'hypotenuseLabel': '5 cm',
                        },
                      ],
                    },
                  ],
                },
                {
                  'id': 'geo_3',
                  'caption':
                      'Con π ≈ 3,14 obtenemos 36 − 28,26 = 7,74 cm² como área sombreada exacta.',
                  'formula': 'A ≈ 7,74 cm²',
                  'durationMs': 3500,
                  'elements': [
                    {
                      'type': 'geometry_scene',
                      'shapes': [
                        {
                          'type': 'square',
                          'color': '#2563EB',
                          'shadedRegion': 'all',
                          'bottomLabel': 'L = 6 cm',
                          'nested': {
                            'type': 'circle',
                            'color': '#10B981',
                            'centerLabel': 'r = 3',
                          },
                        },
                      ],
                      'resultBadge': 'A = 36 − 9π ≈ 7,74 cm²',
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'formula',
            'title': 'Área sombreada por diferencia',
            'formula': 'A_sombreada = L² − π·(L/2)² = 36 − 9π ≈ 7,74 cm²',
            'subtitle': 'Cuando el círculo es tangente a los 4 lados, su radio siempre es la mitad del lado.',
          },
          {
            'type': 'tip',
            'text': 'Truco de examen: factoriza L²(1 − π/4) ≈ 0,215 × L² para calcular áreas cuadrado-círculo en 3 segundos.',
          },
        ],
      };

  /// Storyboard 6 (Familia C - Lógica y Conjuntos): Diagrama de Venn ESFM.
  Map<String, dynamic> _demoVennStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                'En un aula de 40 postulantes, 23 estudian Matemática, 20 estudian Física y 5 ninguna de las dos. ¿Cuántos estudian ambas?',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Conjuntos ESFM • Diagrama de Venn',
              'width': 400,
              'height': 230,
              'background': '#F8FAFF',
              'grid': false,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'venn_1',
                  'caption':
                      'Ubicamos el universo de 40 postulantes y los 5 que no estudian ninguna materia afuera.',
                  'formula': 'M ∪ F = 40 − 5 = 35',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'logic_set_scene',
                      'mode': 'venn_diagram',
                      'universe': 'U = 40',
                      'outsideValue': '5',
                      'sets': [
                        {'label': 'Mate (23)', 'onlyValue': '23−x', 'color': '#2563EB'},
                        {'label': 'Física (20)', 'onlyValue': '20−x', 'color': '#10B981'},
                      ],
                      'intersections': {'ab': 'x'},
                    },
                  ],
                },
                {
                  'id': 'venn_2',
                  'caption':
                      'Sumamos ambos conjuntos y restamos la unión: 23 + 20 − 35 nos da 8 en la intersección.',
                  'formula': 'x = 23 + 20 − 35 = 8',
                  'durationMs': 3500,
                  'elements': [
                    {
                      'type': 'logic_set_scene',
                      'mode': 'venn_diagram',
                      'universe': 'U = 40',
                      'outsideValue': '5',
                      'sets': [
                        {'label': 'Mate (23)', 'onlyValue': '15', 'color': '#2563EB'},
                        {'label': 'Física (20)', 'onlyValue': '12', 'color': '#10B981'},
                      ],
                      'intersections': {'ab': '8'},
                      'resultBadge': 'Ambas materias = 8',
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'formula',
            'title': 'Principio de Inclusión-Exclusión',
            'formula': 'n(M ∩ F) = n(M) + n(F) − n(M ∪ F) = 23 + 20 − 35 = 8',
            'subtitle': 'Verificación rápida: 15 + 8 + 12 + 5 = 40.',
          },
          {
            'type': 'tip',
            'text': 'Truco de examen: suma los dos grupos y réstale los que sí participan (Total − Ninguno); el excedente siempre es la intersección.',
          },
        ],
      };

  /// Storyboard 7 (Familia D - Cinemática): Dos móviles al encuentro.
  Map<String, dynamic> _demoKinematicsStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                'Dos móviles separados 120 km parten al encuentro a 40 km/h y 20 km/h. ¿En cuánto tiempo se encuentran?',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Cinemática MRU • Tiempo de Encuentro',
              'width': 400,
              'height': 230,
              'background': '#F8FAFF',
              'grid': true,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'kin_1',
                  'caption':
                      'Ambos vehículos parten simultáneamente en sentidos opuestos separados por 120 kilómetros.',
                  'formula': 'd = 120 km',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'track_timeline_scene',
                      'mode': 'track',
                      'min': 0,
                      'max': 120,
                      'unit': 'km',
                      'nodes': [
                        {
                          'id': 'car_a',
                          'label': 'A',
                          'pos': 0.08,
                          'direction': 'right',
                          'velocityLabel': '40 km/h',
                          'asset': 'car',
                          'color': '#2563EB',
                        },
                        {
                          'id': 'car_b',
                          'label': 'B',
                          'pos': 0.92,
                          'direction': 'left',
                          'velocityLabel': '20 km/h',
                          'asset': 'car',
                          'color': '#EF4444',
                        },
                      ],
                      'segments': [
                        {'from': 0.08, 'to': 0.92, 'label': '120 km', 'position': 'bottom'},
                      ],
                    },
                  ],
                },
                {
                  'id': 'kin_2',
                  'caption':
                      'Como van al encuentro, sus velocidades se suman: juntos acortan 60 km cada hora y se cruzan en 2 horas.',
                  'formula': 't = 120 / (40 + 20) = 2 h',
                  'durationMs': 3600,
                  'elements': [
                    {
                      'type': 'track_timeline_scene',
                      'mode': 'track',
                      'min': 0,
                      'max': 120,
                      'unit': 'km',
                      'nodes': [
                        {
                          'id': 'car_a',
                          'label': 'A',
                          'pos': 0.62,
                          'direction': 'right',
                          'velocityLabel': '80 km',
                          'asset': 'car',
                          'color': '#2563EB',
                        },
                        {
                          'id': 'car_b',
                          'label': 'B',
                          'pos': 0.72,
                          'direction': 'left',
                          'velocityLabel': '40 km',
                          'asset': 'car',
                          'color': '#EF4444',
                        },
                      ],
                      'meetPos': 0.67,
                      'meetLabel': 'Encuentro: t = 2 h',
                      'resultBadge': 'Tiempo = 2 horas',
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'formula',
            'title': 'Tiempo de encuentro (MRU)',
            'formula': 't_e = d / (v₁ + v₂) = 120 / (40 + 20) = 2 h',
            'subtitle': 'En sentidos contrarios las velocidades se suman; en el mismo sentido (alcance) se restan.',
          },
          {
            'type': 'tip',
            'text': 'Truco de examen: Encuentro → Suma velocidades en el denominador; Alcance → Resta velocidades.',
          },
        ],
      };

  /// Storyboard 8 (Familia E - Mapas Conceptuales): Pedagogía y Ley 070.
  Map<String, dynamic> _demoPedagogyStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                'La Ley 070 Avelino Siñani - Elizardo Pérez estructura el Modelo Educativo Sociocomunitario Productivo en pilares y 4 momentos metodológicos:',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Pedagogía ESFM • Ley 070 MESCP',
              'width': 400,
              'height': 230,
              'background': '#F8FAFF',
              'grid': false,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'ped_1',
                  'caption':
                      'La Ley 070 establece una educación descolonizadora, intracultural, intercultural y productiva.',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'conceptual_scene',
                      'mode': 'hierarchy_map',
                      'characters': [
                        {
                          'role': 'teacher',
                          'gender': 'female',
                          'hairStyle': 'ponytail',
                          'action': 'explain',
                          'label': 'Maestra',
                          'color': '#7C3AED',
                        },
                      ],
                      'root': {
                        'title': 'Ley 070 (MESCP)',
                        'color': '#4F46E5',
                        'asset': 'school',
                      },
                      'children': [
                        {
                          'title': 'Descolonizadora',
                          'subtitle': 'Identidad propia',
                          'color': '#2563EB',
                          'asset': 'star',
                        },
                        {
                          'title': 'Intracultural',
                          'subtitle': 'Saberes locales',
                          'color': '#10B981',
                          'asset': 'globe',
                        },
                        {
                          'title': 'Productiva',
                          'subtitle': 'Vínculo social',
                          'color': '#F59E0B',
                          'asset': 'tree',
                        },
                      ],
                    },
                  ],
                },
                {
                  'id': 'ped_2',
                  'caption':
                      'En el aula se aplican los cuatro momentos metodológicos: Práctica, Teoría, Valoración y Producción.',
                  'formula': 'P → T → V → P',
                  'durationMs': 3600,
                  'elements': [
                    {
                      'type': 'conceptual_scene',
                      'mode': 'process_steps',
                      'characters': [
                        {
                          'role': 'teacher',
                          'gender': 'female',
                          'hairStyle': 'ponytail',
                          'action': 'point',
                          'label': 'Maestra',
                          'color': '#7C3AED',
                        },
                        {
                          'role': 'student',
                          'action': 'celebrate',
                          'label': 'Estudiante',
                          'color': '#10B981',
                        },
                      ],
                      'steps': [
                        {'title': 'Práctica', 'subtitle': 'Experiencia real', 'color': '#2563EB', 'asset': 'tree'},
                        {'title': 'Teoría', 'subtitle': 'Análisis crítico', 'color': '#4F46E5', 'asset': 'book'},
                        {'title': 'Valoración', 'subtitle': 'Ética y bien común', 'color': '#F59E0B', 'asset': 'lightbulb'},
                        {'title': 'Producción', 'subtitle': 'Tangible/intangible', 'color': '#10B981', 'asset': 'trophy', 'highlighted': true},
                      ],
                      'resultBadge': '4 Momentos MESCP',
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'steps',
            'title': 'Secuencia metodológica oficial',
            'items': [
              'Práctica: parte de la experiencia y el contacto directo con la realidad.',
              'Teoría: resignifica conceptos desde el diálogo crítico.',
              'Valoración: reflexiona sobre el impacto ético y comunitario.',
              'Producción: integra saberes en un producto tangible o intangible.',
            ],
          },
          {
            'type': 'tip',
            'text': 'Truco de examen: recuerda las siglas P-T-V-P (Práctica, Teoría, Valoración, Producción); el MESCP siempre empieza por la Práctica, nunca por la Teoría aislada.',
          },
        ],
      };

  /// Storyboard 9 (Demo en Vivo • 5 escenas): Química y Dilución con medidas exactas.
  Map<String, dynamic> _demoChemistryLab5ScenesStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                'Demo en vivo (5 escenas): En el laboratorio tenemos 100 mL de una solución al 40% de concentración y agregamos 100 mL de agua pura. ¿Cuál es la nueva concentración?',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Química ESFM • Dilución en 5 Escenas',
              'width': 400,
              'height': 230,
              'background': '#F8FAFF',
              'grid': true,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'chem_1',
                  'caption':
                      '1. En el laboratorio, la Dra. Carla prepara 100 mililitros de solución al 40 por ciento.',
                  'formula': 'V₁ = 100 mL • C₁ = 40%',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'free_grid_scene',
                      'topBadge': 'Laboratorio • Estado inicial',
                      'items': [
                        {
                          'type': 'character',
                          'gx': 1.0,
                          'gy': 2.5,
                          'gw': 2.2,
                          'gh': 4.4,
                          'role': 'scientist',
                          'gender': 'female',
                          'hairStyle': 'bun',
                          'action': 'explain',
                          'label': 'Dra. Carla',
                          'color': '#7C3AED',
                        },
                        {
                          'type': 'svg',
                          'gx': 4.2,
                          'gy': 2.6,
                          'gw': 2.2,
                          'gh': 3.4,
                          'asset': 'flask',
                          'label': '100 mL (40%)',
                          'color': '#2563EB',
                          'highlighted': true,
                        },
                        {
                          'type': 'svg',
                          'gx': 7.0,
                          'gy': 2.4,
                          'gw': 2.0,
                          'gh': 2.6,
                          'asset': 'molecule',
                          'label': 'Soluto = 40 mL',
                          'color': '#10B981',
                        },
                        {
                          'type': 'svg',
                          'gx': 9.4,
                          'gy': 2.6,
                          'gw': 1.6,
                          'gh': 3.2,
                          'asset': 'thermometer',
                          'label': '25 °C',
                          'color': '#EF4444',
                        },
                      ],
                    },
                  ],
                },
                {
                  'id': 'chem_2',
                  'caption':
                      '2. Visualizamos la fracción inicial: 4 de cada 10 partes son soluto puro.',
                  'formula': '40% = 4/10 = 40 mL de soluto',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'quantitative_scene',
                      'mode': 'fraction_grid',
                      'topBadge': 'Concentración inicial',
                      'gridRows': 2,
                      'gridCols': 5,
                      'filled': 4,
                      'color': '#2563EB',
                      'fractionLabel': '4/10 = 40% (40 mL soluto)',
                    },
                  ],
                },
                {
                  'id': 'chem_3',
                  'caption':
                      '3. Agregamos 100 mililitros de agua: el volumen total se duplica a 200 mililitros.',
                  'formula': 'V₂ = 100 + 100 = 200 mL',
                  'durationMs': 3400,
                  'elements': [
                    {
                      'type': 'quantitative_scene',
                      'mode': 'comparison_bars',
                      'topBadge': 'Adición de agua (+100 mL)',
                      'bars': [
                        {'label': 'Inicial', 'value': 100, 'valueLabel': '100 mL', 'color': '#2563EB'},
                        {'label': 'Agua', 'value': 100, 'valueLabel': '+100 mL', 'color': '#06B6D4'},
                        {'label': 'Final V₂', 'value': 200, 'valueLabel': '200 mL', 'color': '#10B981', 'highlighted': true},
                      ],
                      'transfers': [
                        {'from': 1, 'to': 2, 'label': '+100 mL agua', 'color': '#0284C7'},
                      ],
                    },
                  ],
                },
                {
                  'id': 'chem_4',
                  'caption':
                      '4. Aplicamos la ley de dilución: la cantidad de soluto se conserva constante.',
                  'formula': 'C₁·V₁ = C₂·V₂ ⇒ 40·100 = C₂·200',
                  'durationMs': 3400,
                  'elements': [
                    {
                      'type': 'quantitative_scene',
                      'mode': 'equation_balance',
                      'topBadge': 'Conservación del soluto',
                      'leftLabel': '40% × 100 mL',
                      'rightLabel': 'C₂ × 200 mL',
                      'operator': '=',
                      'tilt': 'balanced',
                      'operationLabel': 'C₂ = 4000 ÷ 200 = 20%',
                    },
                  ],
                },
                {
                  'id': 'chem_5',
                  'caption':
                      '5. ¡Exacto! Al duplicar el volumen, la concentración se reduce a la mitad: 20 por ciento.',
                  'formula': 'C₂ = 20%',
                  'durationMs': 3600,
                  'elements': [
                    {
                      'type': 'free_grid_scene',
                      'resultBadge': 'Nueva concentración = 20%',
                      'items': [
                        {
                          'type': 'character',
                          'gx': 1.2,
                          'gy': 2.0,
                          'gw': 2.2,
                          'gh': 4.2,
                          'role': 'scientist',
                          'gender': 'female',
                          'hairStyle': 'bun',
                          'action': 'celebrate',
                          'label': 'Dra. Carla',
                          'color': '#7C3AED',
                        },
                        {
                          'type': 'svg',
                          'gx': 4.6,
                          'gy': 1.8,
                          'gw': 2.4,
                          'gh': 3.6,
                          'asset': 'flask',
                          'label': '200 mL (20%)',
                          'color': '#10B981',
                          'highlighted': true,
                        },
                        {
                          'type': 'svg',
                          'gx': 7.4,
                          'gy': 2.2,
                          'gw': 1.8,
                          'gh': 2.6,
                          'asset': 'trophy',
                          'label': '¡Logrado!',
                          'color': '#F59E0B',
                        },
                        {
                          'type': 'character',
                          'gx': 9.4,
                          'gy': 2.0,
                          'gw': 2.2,
                          'gh': 4.2,
                          'role': 'student',
                          'action': 'celebrate',
                          'label': 'Estudiante',
                          'color': '#2563EB',
                          'flipX': true,
                        },
                      ],
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'formula',
            'title': 'Ecuación de Dilución',
            'formula': 'C₁ · V₁ = C₂ · V₂  ⇒  C₂ = (40% · 100 mL) ÷ 200 mL = 20%',
            'subtitle': 'Al agregar solo solvente, el soluto puro no cambia.',
          },
          {
            'type': 'tip',
            'text': 'Truco de examen: si duplicas el volumen agregando agua, la concentración SIEMPRE se divide entre 2 (40% ÷ 2 = 20%) sin hacer cuentas largas.',
          },
        ],
      };

  /// Storyboard 10 (Demo en Vivo • 5 escenas): Historia de Bolivia ilustrada.
  Map<String, dynamic> _demoBoliviaHistory5ScenesStoryboard() => {
        'blocks': [
          {
            'type': 'text',
            'text':
                'Demo en vivo (5 escenas): Recorrido visual por los hitos clave de la Historia de Bolivia que más se preguntan en el examen ESFM.',
          },
          {
            'type': 'canvas',
            'scene': {
              'title': 'Historia de Bolivia • 5 Escenas Vivas',
              'width': 400,
              'height': 230,
              'background': '#F8FAFF',
              'grid': false,
              'autoPlay': true,
              'frames': [
                {
                  'id': 'hist_1',
                  'caption':
                      '1. Comenzamos en 1809 con los gritos libertarios de Chuquisaca y La Paz.',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'track_timeline_scene',
                      'mode': 'timeline',
                      'characters': [
                        {
                          'role': 'teacher',
                          'gender': 'female',
                          'hairStyle': 'long',
                          'action': 'explain',
                          'label': 'Maestra',
                          'color': '#7C3AED',
                        },
                      ],
                      'events': [
                        {'year': '1809', 'title': 'Grito Libertario', 'subtitle': 'Chuquisaca y La Paz', 'asset': 'flag', 'color': '#EF4444', 'highlighted': true},
                        {'year': '1825', 'title': 'Independencia', 'subtitle': '6 de agosto', 'asset': 'scroll', 'color': '#F59E0B'},
                        {'year': '1952', 'title': 'Revolución', 'subtitle': 'Voto universal', 'asset': 'scales', 'color': '#10B981'},
                      ],
                    },
                  ],
                },
                {
                  'id': 'hist_2',
                  'caption':
                      '2. El 6 de agosto de 1825 se firma el Acta de Independencia y nace Bolivia.',
                  'formula': '6 de agosto de 1825',
                  'durationMs': 3200,
                  'elements': [
                    {
                      'type': 'track_timeline_scene',
                      'mode': 'timeline',
                      'characters': [
                        {
                          'role': 'teacher',
                          'gender': 'female',
                          'hairStyle': 'long',
                          'action': 'point',
                          'label': 'Maestra',
                          'color': '#7C3AED',
                        },
                      ],
                      'events': [
                        {'year': '1809', 'title': 'Grito Libertario', 'subtitle': 'Inicio lucha', 'asset': 'flag', 'color': '#94A3B8'},
                        {'year': '1825', 'title': 'Independencia', 'subtitle': 'Acta de Sucre', 'asset': 'scroll', 'color': '#2563EB', 'highlighted': true},
                        {'year': '1952', 'title': 'Revolución', 'subtitle': 'Reformas', 'asset': 'scales', 'color': '#94A3B8'},
                      ],
                    },
                  ],
                },
                {
                  'id': 'hist_3',
                  'caption':
                      '3. En 1952 la Revolución Nacional logra voto universal, reforma agraria y código educativo.',
                  'durationMs': 3400,
                  'elements': [
                    {
                      'type': 'conceptual_scene',
                      'mode': 'hierarchy_map',
                      'characters': [
                        {
                          'role': 'student',
                          'action': 'idea',
                          'label': 'Estudiante',
                          'color': '#2563EB',
                        },
                      ],
                      'root': {'title': 'Revolución de 1952', 'color': '#10B981', 'asset': 'star'},
                      'children': [
                        {'title': 'Voto Universal', 'subtitle': 'Derecho pleno', 'asset': 'scales', 'color': '#2563EB'},
                        {'title': 'Reforma Agraria', 'subtitle': 'Tierra al agro', 'asset': 'mountain', 'color': '#F59E0B'},
                        {'title': 'Educación', 'subtitle': 'Código 1955', 'asset': 'book', 'color': '#7C3AED'},
                      ],
                    },
                  ],
                },
                {
                  'id': 'hist_4',
                  'caption':
                      '4. En 2009 se promulga la Nueva Constitución Política del Estado Plurinacional.',
                  'formula': 'CPE • 7 de febrero de 2009',
                  'durationMs': 3400,
                  'elements': [
                    {
                      'type': 'conceptual_scene',
                      'mode': 'comparison_cards',
                      'dividerLabel': '→',
                      'characters': [
                        {
                          'role': 'teacher',
                          'gender': 'female',
                          'hairStyle': 'long',
                          'action': 'explain',
                          'label': 'Maestra',
                          'color': '#7C3AED',
                        },
                      ],
                      'cards': [
                        {
                          'title': 'República (1825)',
                          'asset': 'scroll',
                          'color': '#64748B',
                          'points': ['Estado unitario', 'Centralizado'],
                        },
                        {
                          'title': 'Plurinacional (2009)',
                          'asset': 'globe',
                          'color': '#10B981',
                          'highlighted': true,
                          'points': ['36 naciones', 'Autonomías'],
                        },
                      ],
                    },
                  ],
                },
                {
                  'id': 'hist_5',
                  'caption':
                      '5. Así conectas las cuatro fechas clave para responder cualquier pregunta cronológica en segundos.',
                  'durationMs': 3600,
                  'elements': [
                    {
                      'type': 'track_timeline_scene',
                      'mode': 'timeline',
                      'characters': [
                        {
                          'role': 'teacher',
                          'gender': 'female',
                          'hairStyle': 'long',
                          'action': 'celebrate',
                          'label': 'Maestra',
                          'color': '#7C3AED',
                        },
                        {
                          'role': 'student',
                          'action': 'celebrate',
                          'label': 'Estudiante',
                          'color': '#10B981',
                        },
                      ],
                      'events': [
                        {'year': '1809', 'title': 'Grito', 'asset': 'flag', 'color': '#EF4444'},
                        {'year': '1825', 'title': 'Bolivia', 'asset': 'scroll', 'color': '#F59E0B'},
                        {'year': '1952', 'title': 'Revolución', 'asset': 'scales', 'color': '#2563EB'},
                        {'year': '2009', 'title': 'CPE', 'asset': 'globe', 'color': '#10B981', 'highlighted': true},
                      ],
                      'resultBadge': '1809 → 1825 → 1952 → 2009',
                    },
                  ],
                },
              ],
            },
          },
          {
            'type': 'steps',
            'title': 'Hitos imprescindibles ESFM',
            'items': [
              '1809: Primer grito libertario en Chuquisaca (25 de mayo) y La Paz (16 de julio).',
              '1825: Firma del Acta de Independencia de Bolivia (6 de agosto).',
              '1952: Revolución Nacional (voto universal, reforma agraria y código educativo).',
              '2009: Promulgación de la Nueva Constitución Política del Estado Plurinacional.',
            ],
          },
          {
            'type': 'tip',
            'text': 'Truco de examen: memoriza la escalera 1809 – 1825 – 1952 – 2009; más del 70% de las preguntas de historia boliviana giran en torno a estos 4 hitos.',
          },
        ],
      };
}
