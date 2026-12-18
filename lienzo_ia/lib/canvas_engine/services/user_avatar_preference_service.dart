import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Servicio de preferencia local de avatar del usuario (`userAvatarGender`).
///
/// Guarda en `SharedPreferences` la elección del usuario (`'male'`, `'female'`
/// o `'robot'`) y resuelve automáticamente el género/avatar de los personajes
/// protagonistas ("Tú", "Estudiante", "Postulante") en el Lienzo IA.
class UserAvatarPreferenceService {
  UserAvatarPreferenceService._();

  static final UserAvatarPreferenceService instance =
      UserAvatarPreferenceService._();

  static const String _prefKey = 'userAvatarGender';
  static const List<String> validAvatars = ['female', 'male', 'robot'];

  static const List<Color> femalePalette = [
    Color(0xFF7C3AED), // Morado
    Color(0xFFF43F5E), // Coral
    Color(0xFF10B981), // Verde esmeralda
    Color(0xFF2563EB), // Azul
  ];

  static const List<Color> malePalette = [
    Color(0xFF2563EB), // Azul
    Color(0xFF0D9488), // Verde petróleo
    Color(0xFF4F46E5), // Índigo
    Color(0xFFD97706), // Ámbar
  ];

  final ValueNotifier<String> avatarNotifier = ValueNotifier<String>('male');
  bool _loaded = false;

  String get userAvatarGender => avatarNotifier.value;

  /// Carga la preferencia guardada en `SharedPreferences` (seguro en tests).
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved != null && validAvatars.contains(saved)) {
        avatarNotifier.value = saved;
      }
    } catch (_) {
      // Fallback seguro en entornos sin plugin nativo (unit tests).
    }
  }

  /// Actualiza y persiste la preferencia `userAvatarGender` (`'male'`, `'female'` o `'robot'`).
  Future<void> setAvatarGender(String value) async {
    final normalized = value.trim().toLowerCase();
    if (!validAvatars.contains(normalized)) return;
    avatarNotifier.value = normalized;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, normalized);
    } catch (_) {
      // Ignora en tests sin binding de SharedPreferences.
    }
  }

  /// Indica si el personaje representa al usuario/protagonista del simulacro.
  bool isUserProtagonist({
    String? label,
    String? role,
    String? id,
  }) {
    final cleanLabel = _normalize(label);
    final cleanId = _normalize(id);

    const protagonistKeywords = {
      'tu',
      'yo',
      'estudiante',
      'postulante',
      'alumno',
      'alumna',
      'protagonista',
      'usuario',
      'aspirante',
    };

    if (protagonistKeywords.contains(cleanLabel) ||
        protagonistKeywords.contains(cleanId)) {
      return true;
    }

    for (final kw in const ['tu ', 'estudiante ', 'postulante ']) {
      if (cleanLabel.startsWith(kw)) return true;
    }

    return false;
  }

  /// Resuelve el género final (`'female'`, `'male'`, `'neutral'` o `'robot'`)
  /// respetando:
  /// 1. Preferencia del usuario si el nodo es el protagonista ("Tú", "Estudiante", "Postulante").
  /// 2. Género explícito enviado en el JSON (`gender`).
  /// 3. Inferencia inteligente a partir del nombre/rol en español.
  /// 4. Alternancia balanceada si es un personaje genérico sin género definido.
  String resolveGender({
    String? explicitGender,
    String? label,
    String? role,
    String? id,
    int fallbackIndex = 0,
  }) {
    if (isUserProtagonist(label: label, role: role, id: id)) {
      return userAvatarGender;
    }

    final explicit = explicitGender?.trim().toLowerCase();
    if (explicit == 'female' ||
        explicit == 'male' ||
        explicit == 'neutral' ||
        explicit == 'robot') {
      return explicit!;
    }

    final inferred = inferGenderFromNameOrRole(label: label, role: role);
    if (inferred != null) return inferred;

    // Alterna femenino/masculino para escenas genéricas sin género explícito
    return fallbackIndex.isEven ? 'female' : 'male';
  }

  /// Infiere género a partir de nombres propios o roles en español.
  static String? inferGenderFromNameOrRole({String? label, String? role}) {
    final text = _normalize(label);
    if (text.isEmpty) return null;

    final tokens = text.split(RegExp(r'[^a-z]+')).where((t) => t.isNotEmpty);

    const femaleWords = {
      'ana',
      'maria',
      'sofia',
      'carla',
      'elena',
      'lucia',
      'laura',
      'paula',
      'valeria',
      'camila',
      'rosa',
      'carmen',
      'andrea',
      'daniela',
      'gabriela',
      'natalia',
      'claudia',
      'patricia',
      'marta',
      'sara',
      'sol',
      'luz',
      'maestra',
      'profesora',
      'profa',
      'doctora',
      'directora',
      'madre',
      'mama',
      'nina',
      'chica',
      'mujer',
      'ella',
      'hermana',
      'alumna',
      'vendedora',
      'cientifica',
      'ingeniera',
    };

    const maleWords = {
      'juan',
      'beto',
      'luis',
      'carlos',
      'diego',
      'pedro',
      'jose',
      'miguel',
      'pablo',
      'mateo',
      'jorge',
      'mario',
      'raul',
      'felix',
      'roberto',
      'oscar',
      'hugo',
      'david',
      'andres',
      'lucas',
      'maestro',
      'profesor',
      'profe',
      'doctor',
      'director',
      'padre',
      'papa',
      'nino',
      'chico',
      'hombre',
      'el',
      'hermano',
      'alumno',
      'vendedor',
      'cientifico',
      'ingeniero',
    };

    for (final token in tokens) {
      if (femaleWords.contains(token)) return 'female';
      if (maleWords.contains(token)) return 'male';
    }
    return null;
  }

  static Color variedColorForGender(String gender, int index) {
    if (gender == 'female') {
      return femalePalette[index % femalePalette.length];
    }
    if (gender == 'robot') {
      return const Color(0xFF0EA5E9);
    }
    return malePalette[index % malePalette.length];
  }

  static String _normalize(String? input) {
    if (input == null) return '';
    return input
        .toLowerCase()
        .trim()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');
  }
}
