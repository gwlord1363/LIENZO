import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../auth/user_model.dart';
import '../leaderboard/ranking_service.dart';
import 'tutor_diagnosis_engine.dart';

/// Resultado de una operación de sincronización VIP en la nube.
class VipCloudSyncStatus {
  final bool synced;
  final String message;
  final DateTime? lastSyncAt;

  const VipCloudSyncStatus({
    required this.synced,
    required this.message,
    this.lastSyncAt,
  });
}

/// Servicio opcional con conexión para usuarios del Plan Tutor Premium (100 Bs).
/// - Respalda estadísticas y diagnóstico en Cloud Firestore solo si `plan == tutor_vip`.
/// - Consulta el Ranking Nacional ESFM filtrado por especialidad dinámica.
/// - Tolerancia 100% offline: nunca bloquea ni lanza excepciones sin red.
class VipCloudSyncService {
  static const String _lastSyncKey = 'tutor_vip_last_cloud_sync_v1';
  static const Duration _syncThrottle = Duration(minutes: 15);
  static const Duration _rankingCacheTtl = Duration(minutes: 15);
  static final Map<String, DateTime> _specialtyRankingFetchedAt = {};
  static final Map<String, List<RankingEntry>> _specialtyRankingCache = {};

  /// Recupera la fecha del último respaldo exitoso en la nube
  static Future<DateTime?> getLastSyncDate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_lastSyncKey);
      return raw != null ? DateTime.tryParse(raw) : null;
    } catch (_) {
      return null;
    }
  }

  /// Respalda el diagnóstico y progreso del postulante en Firestore.
  /// Solo se ejecuta si `user.isTutorVip == true` y Firebase está disponible.
  static Future<VipCloudSyncStatus> backupDiagnosticsToFirestore({
    required UserModel? user,
    required TutorDiagnosisReport report,
    String? specialtyId,
    String? specialtyName,
    bool force = false,
    FirebaseFirestore? firestoreOverride,
  }) async {
    if (user == null || !user.isTutorVip) {
      return const VipCloudSyncStatus(
        synced: false,
        message: 'Respaldo en la nube disponible únicamente para Plan Tutor Premium.',
      );
    }

    if (firestoreOverride == null && Firebase.apps.isEmpty) {
      return const VipCloudSyncStatus(
        synced: false,
        message: 'Modo offline activo. Tu diagnóstico está seguro en este dispositivo.',
      );
    }

    // Throttle de 15 min para evitar doble escritura inmediata tras terminar un examen
    if (!force && firestoreOverride == null) {
      final lastSync = await getLastSyncDate();
      if (lastSync != null &&
          DateTime.now().difference(lastSync) < _syncThrottle) {
        return VipCloudSyncStatus(
          synced: true,
          message: 'Diagnóstico sincronizado recientemente.',
          lastSyncAt: lastSync,
        );
      }
    }

    try {
      final db = firestoreOverride ?? FirebaseFirestore.instance;
      final now = DateTime.now();

      final payload = {
        'specialty_id': specialtyId,
        'specialty_name': specialtyName,
        'tutor_vip_diagnostics': {
          'overall_accuracy': report.overallAccuracy,
          'total_exams': report.totalExamsAnalyzed,
          'pending_errors': report.pendingErrorsCount,
          'weakest_area': report.weakestArea?.areaName,
          'weakest_area_accuracy': report.weakestArea?.accuracyPercentage,
          'daily_question_goal': report.dailyPlan.dailyQuestionGoal,
          'target_exam_date': report.dailyPlan.targetExamDate.toIso8601String(),
          'updated_at': now.toIso8601String(),
        },
      };

      // Solo actualizamos campos no restringidos por firestore.rules (sin tocar tier/balance)
      await db.collection('users').doc(user.id).set(
            payload,
            SetOptions(merge: true),
          );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastSyncKey, now.toIso8601String());

      return VipCloudSyncStatus(
        synced: true,
        message: 'Estadísticas y diagnóstico respaldados en la nube.',
        lastSyncAt: now,
      );
    } catch (e) {
      debugPrint('VipCloudSyncService backup offline/omitido: $e');
      return const VipCloudSyncStatus(
        synced: false,
        message: 'Sin conexión estable. El respaldo se reintentará cuando vuelvas a tener red.',
      );
    }
  }

  /// Consulta el Ranking Nacional ESFM filtrado por especialidad dinámica.
  /// Activo solo si `user.isTutorVip == true`; degrada a ranking híbrido offline si no hay red.
  static Future<RankingResult> fetchSpecialtyRanking({
    required UserModel? user,
    required String specialtyId,
    required String specialtyName,
    FirebaseFirestore? firestoreOverride,
  }) async {
    final userId = user?.id ?? 'guest_user';

    if (user == null || !user.isTutorVip) {
      return RankingService.consolidate(
        realUsers: const [],
        seedUsers: _buildSpecialtySeeds(specialtyName),
        currentUserId: userId,
        currentUser: user,
      );
    }

    final seeds = _buildSpecialtySeeds(specialtyName);

    if (firestoreOverride == null && Firebase.apps.isEmpty) {
      return RankingService.consolidate(
        realUsers: const [],
        seedUsers: seeds,
        currentUserId: userId,
        currentUser: user,
      );
    }

    final cacheKey = specialtyId.trim().isEmpty ? 'general' : specialtyId.trim();
    final cachedAt = _specialtyRankingFetchedAt[cacheKey];
    if (firestoreOverride == null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < _rankingCacheTtl) {
      return RankingService.consolidate(
        realUsers: _specialtyRankingCache[cacheKey] ?? const [],
        seedUsers: seeds,
        currentUserId: userId,
        currentUser: user,
      );
    }

    try {
      final db = firestoreOverride ?? FirebaseFirestore.instance;
      // Lee el documento agregado `/leaderboards/specialty_{id}` (1 lectura, sin PERMISSION_DENIED)
      final doc = await db
          .collection('leaderboards')
          .doc('specialty_$cacheKey')
          .get();

      final List<RankingEntry> realUsers = [];
      if (doc.exists && doc.data() != null) {
        final rawEntries = doc.data()!['entries'];
        if (rawEntries is List) {
          for (final item in rawEntries) {
            if (item is Map) {
              final map = Map<String, dynamic>.from(item);
              final entryId = map['id']?.toString() ?? map['uid']?.toString() ?? '';
              realUsers.add(
                RankingEntry.fromMap(
                  map,
                  isCurrentUser: entryId == userId,
                ),
              );
            }
          }
        }
      }

      if (firestoreOverride == null) {
        _specialtyRankingCache[cacheKey] = realUsers;
        _specialtyRankingFetchedAt[cacheKey] = DateTime.now();
      }

      return RankingService.consolidate(
        realUsers: realUsers,
        seedUsers: seeds,
        currentUserId: userId,
        currentUser: user,
      );
    } catch (e) {
      debugPrint('VipCloudSyncService specialty ranking fallback offline: $e');
      return RankingService.consolidate(
        realUsers: _specialtyRankingCache[cacheKey] ?? const [],
        seedUsers: seeds,
        currentUserId: userId,
        currentUser: user,
      );
    }
  }

  static List<RankingEntry> _buildSpecialtySeeds(String specialtyName) {
    final hash = specialtyName.codeUnits.fold<int>(0, (a, b) => a + b);
    final shift = (hash % 4) * 0.5;
    return [
      RankingEntry(
        id: 'esp_seed_1_$hash',
        name: 'Lucía Quispe C.',
        averageScore: (96.0 - shift).clamp(88.0, 99.0),
        points: 1410 - (hash % 50),
        streak: 15,
        avatar: 'assets/avaters/Avatar 1.jpg',
        isSeed: true,
      ),
      RankingEntry(
        id: 'esp_seed_2_$hash',
        name: 'Diego Mamani P.',
        averageScore: (93.5 - shift).clamp(85.0, 98.0),
        points: 1340 - (hash % 40),
        streak: 11,
        avatar: 'assets/avaters/Avatar 2.jpg',
        isSeed: true,
      ),
      RankingEntry(
        id: 'esp_seed_3_$hash',
        name: 'Camila Flores R.',
        averageScore: (90.0 - shift).clamp(82.0, 96.0),
        points: 1260 - (hash % 30),
        streak: 9,
        avatar: 'assets/avaters/Avatar 3.jpg',
        isSeed: true,
      ),
      RankingEntry(
        id: 'esp_seed_4_$hash',
        name: 'Andrés Condori V.',
        averageScore: (86.5 - shift).clamp(78.0, 94.0),
        points: 1180 - (hash % 25),
        streak: 7,
        avatar: 'assets/avaters/Avatar 4.jpg',
        isSeed: true,
      ),
    ];
  }
}
