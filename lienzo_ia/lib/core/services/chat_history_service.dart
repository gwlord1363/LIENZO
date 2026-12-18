import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../canvas_engine/models/ai_response_model.dart';

/// Conversación guardada localmente (estilo chat de IA con historial persistente).
class ChatSession {
  final String id;
  final String title;
  final String specialtyName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<AiRichMessage> messages;

  const ChatSession({
    required this.id,
    required this.title,
    required this.specialtyName,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
  });

  ChatSession copyWith({
    String? title,
    String? specialtyName,
    DateTime? updatedAt,
    List<AiRichMessage>? messages,
  }) {
    return ChatSession(
      id: id,
      title: title ?? this.title,
      specialtyName: specialtyName ?? this.specialtyName,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
    );
  }

  /// Extrae un título limpio del primer mensaje del usuario.
  static String deriveTitle(List<AiRichMessage> messages) {
    for (final m in messages) {
      if (m.isUser) {
        final clean = (m.plainText ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
        if (clean.isNotEmpty) {
          return clean.length <= 44 ? clean : '${clean.substring(0, 43)}…';
        }
      }
    }
    return 'Nueva conversación';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'specialtyName': specialtyName,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map((m) => m.toStorageJson()).toList(),
      };

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'] is List
        ? (json['messages'] as List).whereType<Map<String, dynamic>>()
        : const <Map<String, dynamic>>[];
    return ChatSession(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Conversación').toString(),
      specialtyName: (json['specialtyName'] ?? 'general').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.now(),
      messages: rawMessages.map(AiRichMessage.fromStorageJson).toList(),
    );
  }
}

/// Servicio ligero de persistencia de conversaciones en `SharedPreferences`.
/// Mantiene hasta [maxSavedSessions] chats y hasta [maxMessagesPerSession]
/// mensajes por chat para que el almacenamiento sea liviano en gama baja.
class ChatHistoryService {
  ChatHistoryService._();

  static final ChatHistoryService instance = ChatHistoryService._();

  static const String _storageKey = 'lienzo_ia_saved_chats_v1';
  static const int maxSavedSessions = 25;
  static const int maxMessagesPerSession = 40;

  List<ChatSession> _cache = [];
  bool _loaded = false;

  List<ChatSession> get sessions => List.unmodifiable(_cache);

  /// Devuelve el último chat guardado para una materia específica (si existe).
  ChatSession? latestSessionForSpecialty(String specialtyName) {
    for (final s in _cache) {
      if (s.specialtyName == specialtyName) return s;
    }
    return null;
  }

  /// Filtra conversaciones por materia (`null` devuelve todas).
  List<ChatSession> sessionsForSpecialty(String? specialtyName) {
    if (specialtyName == null || specialtyName.isEmpty) return sessions;
    return List.unmodifiable(
      _cache.where((s) => s.specialtyName == specialtyName),
    );
  }

  Future<List<ChatSession>> loadSessions({bool forceRefresh = false}) async {
    if (_loaded && !forceRefresh) return sessions;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _cache = decoded
              .whereType<Map<String, dynamic>>()
              .map(ChatSession.fromJson)
              .where((s) => s.id.isNotEmpty)
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        }
      }
    } catch (_) {
      _cache = [];
    }
    _loaded = true;
    return sessions;
  }

  Future<void> saveSession(ChatSession session) async {
    await loadSessions();
    final trimmedMessages = session.messages.length > maxMessagesPerSession
        ? session.messages.sublist(session.messages.length - maxMessagesPerSession)
        : List<AiRichMessage>.from(session.messages);

    final normalized = session.copyWith(
      title: session.title.trim().isEmpty
          ? ChatSession.deriveTitle(trimmedMessages)
          : session.title.trim(),
      updatedAt: DateTime.now(),
      messages: trimmedMessages,
    );

    _cache.removeWhere((s) => s.id == normalized.id);
    _cache.insert(0, normalized);
    if (_cache.length > maxSavedSessions) {
      _cache = _cache.sublist(0, maxSavedSessions);
    }
    await _persist();
  }

  Future<void> deleteSession(String id) async {
    await loadSessions();
    _cache.removeWhere((s) => s.id == id);
    await _persist();
  }

  Future<void> clearAll() async {
    _cache = [];
    _loaded = true;
    await _persist();
  }

  /// Útil para reiniciar caché en tests automatizados.
  void resetCacheForTest() {
    _cache = [];
    _loaded = false;
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_cache.map((s) => s.toJson()).toList());
      await prefs.setString(_storageKey, encoded);
    } catch (_) {
      // Ignora silenciosamente si el almacenamiento no está disponible.
    }
  }
}
