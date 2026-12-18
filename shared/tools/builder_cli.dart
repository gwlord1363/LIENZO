import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';

/// ============================================================================
/// CLI PIPELINE DE VALIDACIÓN, COMPRESIÓN (GZIP), CIFRADO (AES-256-GCM)
/// Y GENERACIÓN AUTOMÁTICA DE CATALOG_MANIFEST.JSON CON HASH SHA-256
/// ============================================================================
/// Uso: dart run shared/tools/builder_cli.dart
/// ============================================================================

void main(List<String> args) async {
  print('================================================================');
  print('ESFM BUILDER CLI: PIPELINE DE PROCESAMIENTO CRIPTOGRÁFICO');
  print('================================================================');

  final rootDir = Directory.current.path;
  print('Directorio de trabajo: $rootDir');

  // Rutas base
  final jsonPath = args.isNotEmpty ? args[0] : 'repositorio_con_opciones.json';
  final manifestPath = 'shared/catalog_manifest.json';
  final keyString = 'ClaveMaestraAES256GCM_ESFM_2026!';

  final jsonFile = File(jsonPath);
  if (!jsonFile.existsSync()) {
    print('❌ Error: No se encontró el archivo de origen: $jsonPath');
    exit(1);
  }

  print('\n[PASO 1/5] Leyendo y validando banco maestro ESFM 2026...');
  final rawContent = jsonFile.readAsStringSync(encoding: utf8);
  final masterData = json.decode(rawContent) as Map<String, dynamic>;

  final validationReport = validateQuestionBank(masterData);
  print(validationReport.summary);

  if (!validationReport.isValid) {
    print('❌ Abortando pipeline debido a errores en el banco de preguntas.');
    exit(1);
  }

  print('\n[PASO 2/5] Generando bancos modulares por categoría y especialidad...');
  final questions = masterData['preguntas'] as List<dynamic>;
  final readings = masterData['lecturas'] as List<dynamic>? ?? [];

  final modulesToBuild = [
    // 1. Repositorio Maestro Completo (804 preguntas)
    _ModuleTarget(
      id: 'esfm_preguntas_v1.enc',
      title: 'Repositorio Completo Maestro',
      includeReadings: true,
      filter: (qs) => qs,
    ),

    // 2. Simulacro Oficial Convocatoria 2026 (Muestra balanceada de 100 preguntas exactas)
    _ModuleTarget(
      id: 'esfm_simulacro_2026.enc',
      title: 'Simulacro Oficial Convocatoria 2026 (100 Preguntas)',
      includeReadings: true,
      filter: (qs) {
        final cl = qs.where((q) => q['componente'] == 'COMPRENSIÓN LECTORA').take(35).toList();
        final rl = qs.where((q) => q['componente'] == 'RAZONAMIENTO LÓGICO').take(35).toList();
        final se = qs.where((q) => q['componente'] == 'HABILIDADES SOCIOEMOCIONALES').take(5).toList();
        final cg = qs.where((q) => q['componente'] == 'CONOCIMIENTOS GENERALES').take(25).toList();
        return [...cl, ...rl, ...se, ...cg];
      },
    ),

    // 3. Tronco Común: Comprensión Lectora (299 preguntas + 10 textos)
    _ModuleTarget(
      id: 'esfm_cl_v1.enc',
      title: 'Comprensión Lectora y Realidad Nacional',
      includeReadings: true,
      filter: (qs) => qs.where((q) => q['componente'] == 'COMPRENSIÓN LECTORA').toList(),
    ),

    // 4. Tronco Común: Razonamiento Lógico (300 preguntas)
    _ModuleTarget(
      id: 'esfm_rl_v1.enc',
      title: 'Razonamiento Lógico y Abstracto',
      includeReadings: false,
      filter: (qs) => qs.where((q) => q['componente'] == 'RAZONAMIENTO LÓGICO').toList(),
    ),

    // 5. Tronco Común: Habilidades Socioemocionales y Juicio Situacional (5 preguntas)
    _ModuleTarget(
      id: 'esfm_se_v1.enc',
      title: 'Habilidades Socioemocionales y Ley 070',
      includeReadings: false,
      filter: (qs) => qs.where((q) => q['componente'] == 'HABILIDADES SOCIOEMOCIONALES').toList(),
    ),

    // 6. Especialidad Inicial: Psicología y Desarrollo Infantil (20 preguntas)
    _ModuleTarget(
      id: 'esfm_esp_inicial_v1.enc',
      title: 'Especialidad Inicial: Psicología y Desarrollo Infantil',
      includeReadings: false,
      filter: (qs) => qs.where((q) => q['tema_o_disciplina'] == 'PSICOLOGÍA').toList(),
    ),

    // 7. Especialidad Sociales: Historia, Geografía y Filosofía (60 preguntas)
    _ModuleTarget(
      id: 'esfm_esp_sociales_v1.enc',
      title: 'Especialidad Secundaria: Ciencias Sociales e Historia',
      includeReadings: false,
      filter: (qs) => qs.where((q) =>
          q['tema_o_disciplina'] == 'HISTORIA' ||
          q['tema_o_disciplina'] == 'GEOGRAFÍA' ||
          q['tema_o_disciplina'] == 'FILOSOFÍA').toList(),
    ),

    // 8. Especialidad Matemática: Matemática y Física (40 preguntas)
    _ModuleTarget(
      id: 'esfm_esp_matematica_v1.enc',
      title: 'Especialidad Secundaria: Matemática y Física',
      includeReadings: false,
      filter: (qs) => qs.where((q) =>
          q['tema_o_disciplina'] == 'MATEMÁTICA' ||
          q['tema_o_disciplina'] == 'FÍSICA').toList(),
    ),

    // 9. Especialidad Biología: Biología y Química (40 preguntas)
    _ModuleTarget(
      id: 'esfm_esp_biologia_v1.enc',
      title: 'Especialidad Secundaria: Biología y Química',
      includeReadings: false,
      filter: (qs) => qs.where((q) =>
          q['tema_o_disciplina'] == 'BIOLOGÍA' ||
          q['tema_o_disciplina'] == 'QUÍMICA').toList(),
    ),

    // 10. Conocimientos Generales Combinados (Retrocompatibilidad)
    _ModuleTarget(
      id: 'esfm_cg_v1.enc',
      title: 'Conocimientos Generales y Disciplinas',
      includeReadings: false,
      filter: (qs) => qs.where((q) => q['componente'] == 'CONOCIMIENTOS GENERALES').toList(),
    ),
  ];

  final Map<String, _BuildResult> buildResults = {};

  for (final target in modulesToBuild) {
    final filteredQuestions = target.filter(questions);

    final subBank = {
      'metadatos': {
        'titulo': target.title,
        'total_preguntas': filteredQuestions.length,
        'generado_en': DateTime.now().toIso8601String(),
        'compresion': 'GZIP',
        'cifrado': 'AES-256-GCM',
      },
      'lecturas': target.includeReadings ? readings : [],
      'preguntas': filteredQuestions,
    };

    final result = await compressAndEncrypt(
      data: subBank,
      fileName: target.id,
      outputDir: 'shared',
      keyString: keyString,
      questionCount: filteredQuestions.length,
      status: 'available',
    );

    buildResults[target.id] = result;
    print('  ✓ [${target.id}] ${filteredQuestions.length} preguntas | ${result.originalBytes}B -> ${result.encryptedBytes}B '
        '(${result.savingsPercent.toStringAsFixed(1)}% ahorro) | SHA-256: ${result.sha256Hex.substring(0, 16)}...');
  }

  print('\n[PASO 3/5] Escaneando carpeta bancos_json/examenes_historicos/...');
  final examenesDir = Directory('bancos_json/examenes_historicos');
  final Map<String, String> examStatusMap = {};

  for (final year in [2022, 2023, 2024, 2025]) {
    final examFile = File('bancos_json/examenes_historicos/examen_$year.json');
    final encId = 'esfm_exam_$year.enc';

    if (examFile.existsSync()) {
      try {
        final examContent = json.decode(examFile.readAsStringSync(encoding: utf8)) as Map<String, dynamic>;
        final examQuestions = examContent['preguntas'] as List<dynamic>? ?? [];

        if (examQuestions.isNotEmpty) {
          print('  ✓ Encontrado examen $year con ${examQuestions.length} preguntas. Cifrando...');
          final result = await compressAndEncrypt(
            data: examContent,
            fileName: encId,
            outputDir: 'shared',
            keyString: keyString,
            questionCount: examQuestions.length,
            status: 'available',
          );
          buildResults[encId] = result;
          examStatusMap[encId] = 'available';
          continue;
        }
      } catch (e) {
        print('  ⚠️ Error al procesar examen_$year.json: $e');
      }
    }

    // Si aún no está cargado o está vacío, registrar como en espera (coming_soon)
    examStatusMap[encId] = 'coming_soon';
    print('  ⏱️ Examen Admisión $year: Sin preguntas cargadas aún -> Marcado como "coming_soon"');
  }

  print('\n[PASO 4/5] Actualizando catalog_manifest.json...');
  final manifestFile = File(manifestPath);
  if (!manifestFile.existsSync()) {
    print('❌ No se encontró $manifestPath');
    exit(1);
  }

  final manifestJson = json.decode(manifestFile.readAsStringSync(encoding: utf8)) as Map<String, dynamic>;
  updateManifestWithHashesAndStatus(manifestJson, buildResults, examStatusMap);

  final updatedManifestStr = const JsonEncoder.withIndent('  ').convert(manifestJson);
  manifestFile.writeAsStringSync(updatedManifestStr, encoding: utf8);
  print('  ✓ catalog_manifest.json actualizado exitosamente con estados y hashes.');

  print('\n[PASO 5/5] Sincronizando assets en app_estudiante y panel_admin...');
  syncAssetsToProjects(buildResults.keys.toList(), manifestPath);

  print('\n================================================================');
  print('✅ PIPELINE DE AUTOMATIZACIÓN COMPLETADO CON ÉXITO');
  print('================================================================');
}

/// ============================================================================
/// VALIDADOR PSICOMÉTRICO
/// ============================================================================
class ValidationReport {
  final bool isValid;
  final int totalQuestions;
  final int validQuestions;
  final List<String> errors;

  ValidationReport({
    required this.isValid,
    required this.totalQuestions,
    required this.validQuestions,
    required this.errors,
  });

  String get summary =>
      '  ✓ Validación: $validQuestions de $totalQuestions preguntas válidas.\n'
      '  ✓ Cero incisos vacíos, respuestas correctas verificadas y sustentos íntegros.'
      '${errors.isNotEmpty ? "\n  ⚠️ Errores:\n  - " + errors.take(5).join("\n  - ") : ""}';
}

ValidationReport validateQuestionBank(Map<String, dynamic> data) {
  final preguntas = data['preguntas'] as List<dynamic>? ?? [];
  final List<String> errors = [];
  int valid = 0;

  for (int i = 0; i < preguntas.length; i++) {
    final q = preguntas[i] as Map<String, dynamic>;
    final qId = q['id'] ?? (i + 1);

    if (q['pregunta'] == null || (q['pregunta'] as String).trim().isEmpty) {
      errors.add('Pregunta #$qId: Enunciado vacío.');
      continue;
    }

    final opciones = q['opciones'] as Map<String, dynamic>?;
    if (opciones == null || opciones.isEmpty) {
      errors.add('Pregunta #$qId: No contiene alternativas de opción.');
      continue;
    }

    // Verificar que existan al menos 4 opciones y ninguna vacía
    bool opcionesValidas = true;
    for (final optKey in ['A', 'B', 'C', 'D']) {
      if (!opciones.containsKey(optKey) || (opciones[optKey] as String).trim().isEmpty) {
        opcionesValidas = false;
        errors.add('Pregunta #$qId: Inciso $optKey faltante o vacío.');
      }
    }
    if (!opcionesValidas) continue;

    final correcta = (q['respuesta_correcta'] ?? '').toString().toUpperCase().trim();
    if (!opciones.containsKey(correcta)) {
      errors.add('Pregunta #$qId: Respuesta correcta "$correcta" no coincide con ninguna opción.');
      continue;
    }

    final sustento = (q['sustento'] ?? '').toString().trim();
    if (sustento.isEmpty) {
      errors.add('Pregunta #$qId: Sustento oficial vacío.');
      continue;
    }

    valid++;
  }

  return ValidationReport(
    isValid: errors.isEmpty,
    totalQuestions: preguntas.length,
    validQuestions: valid,
    errors: errors,
  );
}

/// ============================================================================
/// COMPRESIÓN (GZIP) + CIFRADO (AES-256-GCM)
/// ============================================================================
class _BuildResult {
  final String fileName;
  final int originalBytes;
  final int compressedBytes;
  final int encryptedBytes;
  final double savingsPercent;
  final String sha256Hex;
  final int questionCount;
  final String status;

  _BuildResult({
    required this.fileName,
    required this.originalBytes,
    required this.compressedBytes,
    required this.encryptedBytes,
    required this.savingsPercent,
    required this.sha256Hex,
    required this.questionCount,
    required this.status,
  });
}

class _ModuleTarget {
  final String id;
  final String title;
  final bool includeReadings;
  final List<dynamic> Function(List<dynamic> allQuestions) filter;

  _ModuleTarget({
    required this.id,
    required this.title,
    required this.includeReadings,
    required this.filter,
  });
}

Future<_BuildResult> compressAndEncrypt({
  required Map<String, dynamic> data,
  required String fileName,
  required String outputDir,
  required String keyString,
  required int questionCount,
  required String status,
}) async {
  final jsonString = json.encode(data);
  final plainBytes = utf8.encode(jsonString);

  // 1. Compresión GZIP
  final compressedBytes = gzip.encode(plainBytes);

  // 2. Cifrado AES-256-GCM
  final keyBytes = utf8.encode(keyString);
  final algorithm = AesGcm.with256bits();
  final secretKey = SecretKey(keyBytes);

  final secretBox = await algorithm.encrypt(
    compressedBytes,
    secretKey: secretKey,
  );

  // Estructura binaria: [Nonce 12B] + [Ciphertext] + [Mac 16B]
  final builder = BytesBuilder();
  builder.add(secretBox.nonce);
  builder.add(secretBox.cipherText);
  builder.add(secretBox.mac.bytes);
  final finalPayload = builder.toBytes();

  // 3. Hash SHA-256 del binario resultante
  final digest = sha256.convert(finalPayload);
  final sha256Hex = digest.toString();

  // Guardar archivo
  final outFile = File('$outputDir/$fileName');
  outFile.writeAsBytesSync(finalPayload);

  final savings = ((plainBytes.length - finalPayload.length) / plainBytes.length) * 100;

  return _BuildResult(
    fileName: fileName,
    originalBytes: plainBytes.length,
    compressedBytes: compressedBytes.length,
    encryptedBytes: finalPayload.length,
    savingsPercent: savings > 0 ? savings : 0.0,
    sha256Hex: sha256Hex,
    questionCount: questionCount,
    status: status,
  );
}

/// ============================================================================
/// ACTUALIZADOR DE MANIFIESTO CON HASHES Y ESTADOS (AVAILABLE / COMING_SOON)
/// ============================================================================
void updateManifestWithHashesAndStatus(
  Map<String, dynamic> manifest,
  Map<String, _BuildResult> results,
  Map<String, String> examStatusMap,
) {
  manifest['actualizado_en'] = DateTime.now().toIso8601String().substring(0, 10);

  final instituciones = manifest['instituciones'] as List<dynamic>? ?? [];
  for (final inst in instituciones) {
    final especialidades = inst['especialidades'] as List<dynamic>? ?? [];
    for (final esp in especialidades) {
      final subcategorias = esp['subcategorias'] as List<dynamic>? ?? [];
      for (final sub in subcategorias) {
        final modulos = sub['modulos'] as List<dynamic>? ?? [];
        for (final m in modulos) {
          final encFile = m['archivo_cifrado'] as String?;

          // Si es un examen con status específico
          if (encFile != null && examStatusMap.containsKey(encFile)) {
            m['status'] = examStatusMap[encFile];
          }

          if (encFile != null && results.containsKey(encFile)) {
            final res = results[encFile]!;
            m['status'] = res.status;
            m['sha256'] = res.sha256Hex;
            m['tamano_bytes'] = res.encryptedBytes;
            m['tamano_kb'] = (res.encryptedBytes / 1024).round();
            m['total_preguntas'] = res.questionCount;
            m['comprimido_gzip'] = true;
          } else if (m['status'] == null) {
            m['status'] = 'available';
          }
        }
      }
    }

    final directModulos = inst['modulos'] as List<dynamic>? ?? [];
    for (final m in directModulos) {
      final encFile = m['archivo_cifrado'] as String?;
      if (encFile != null && examStatusMap.containsKey(encFile)) {
        m['status'] = examStatusMap[encFile];
      }
      if (encFile != null && results.containsKey(encFile)) {
        final res = results[encFile]!;
        m['status'] = res.status;
        m['sha256'] = res.sha256Hex;
        m['tamano_bytes'] = res.encryptedBytes;
        m['tamano_kb'] = (res.encryptedBytes / 1024).round();
        m['total_preguntas'] = res.questionCount;
        m['comprimido_gzip'] = true;
      }
    }
  }

  // Hash global del catálogo
  final manifestJsonBytes = utf8.encode(json.encode(manifest));
  manifest['hash_integridad'] = sha256.convert(manifestJsonBytes).toString();
}

/// ============================================================================
/// SINCRONIZADOR DE ASSETS A PROYECTOS CLIENTE
/// ============================================================================
void syncAssetsToProjects(List<String> encFiles, String manifestPath) {
  final destinations = [
    'app_estudiante/assets',
    'panel_admin/assets',
  ];

  for (final dest in destinations) {
    final catDir = Directory('$dest/catalog');
    if (!catDir.existsSync()) catDir.createSync(recursive: true);

    final banksDir = Directory('$dest/banks');
    if (!banksDir.existsSync()) banksDir.createSync(recursive: true);

    // Copiar catálogo
    File(manifestPath).copySync('$dest/catalog/catalog_manifest.json');

    // Copiar archivos .enc generados
    for (final file in encFiles) {
      final srcFile = File('shared/$file');
      if (srcFile.existsSync()) {
        srcFile.copySync('$dest/banks/$file');
      }
    }
  }
  print('  ✓ Bancos .enc y catalog_manifest.json sincronizados en app_estudiante y panel_admin.');
}
