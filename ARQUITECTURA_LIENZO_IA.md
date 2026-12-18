# Arquitectura Completa del Módulo **Lienzo IA** (`lienzo_ia` + Integración ESFM)

Este documento describe la arquitectura exacta del ecosistema **Lienzo IA** tal como está implementado actualmente en el monorepo `d:\ESFM`, para que cualquier agente o desarrollador pueda entender, mantener o extender la gestión de **materias**, **IAs/modelos**, **tokens y cuotas**, **generación**, **herramientas de diseño vectorial** y **reproducción audiovisual**.

---

## 1. Mapa de Archivos del Ecosistema

El sistema se divide en 4 capas desacopladas:

### A. Paquete reutilizable `lienzo_ia/`
Es el núcleo visual, conversacional y de reproducción. Se importa en `app_estudiante` como dependencia local (`path: ../lienzo_ia`).
- `lib/lienzo_ia.dart`: Barrel file que exporta pantalla, widgets, modelos, catálogo y servicios.
- `lib/features/simulacros/presentation/chat_tutor_screen.dart`: Pantalla principal `ChatTutorScreen` (chat conversacional + activación de lienzo bajo demanda + selector de materia + historial).
- `lib/core/services/ai_chat_service.dart`: `AiChatService`, `AiConfig`, `AiProvider`, `AiProxyRequest`/`AiProxyResponse`, `EsfmSpecialty`, `ChatQuestionContext` y prompts compactos por materia.
- `lib/core/services/canvas_intent_detector.dart`: `CanvasIntentDetector` (decide automáticamente si el prompt del usuario pide explicación visual/dinámica o texto plano).
- `lib/core/services/chat_history_service.dart`: `ChatHistoryService` y `ChatSession` (persistencia local con `shared_preferences`).
- `lib/canvas_engine/models/ai_response_model.dart`: Modelos `AiRichMessage`, `RichBlock`, `CanvasScene`, `CanvasFrame`, `CanvasElement`, `AiTokenUsage`, `ChatActionShortcut`.
- `lib/canvas_engine/utils/easy_json_normalizer.dart`: `EasyJsonNormalizer` (limpia JSON imperfecto, traduce alias español/inglés, resuelve colores por nombre y expande atajos compactos).
- `lib/canvas_engine/utils/math_text_sanitizer.dart`: `MathTextSanitizer` (convierte LaTeX a Unicode limpio para evitar `\frac` o `$...$` en pantalla).
- `lib/canvas_engine/utils/collision_resolver.dart`: `CollisionResolver` (evita solapamientos de etiquetas flotantes).
- `lib/canvas_engine/layouts/universal_layout_engine.dart`: `UniversalLayoutEngine` (motor determinístico de familias auto-ancladas: `geometry_scene`, `quantitative_scene`, `logic_set_scene`, `track_timeline_scene`, `conceptual_scene`, `free_grid_scene`, `radial_mindmap`, `cycle_diagram`, `funnel_pyramid`, `chart_tool`).
- `lib/canvas_engine/library/reusable_chart_toolkit.dart`: `ReusableChartToolkit` (48 herramientas de invocación en 1 línea y soporte de edición incremental `edit` / `e` / `reuse`).
- `lib/canvas_engine/library/vector_tool_catalog.dart`: `VectorToolCatalog` (220+ herramientas temáticas con presets y `defaultColor`).
- `lib/canvas_engine/painters/canvas_scene_painter.dart`: `CanvasScenePainter` (fondos temáticos, micro-animaciones `fade+scale`, trazado progresivo `Path.computeMetrics()`, rebote elástico).
- `lib/canvas_engine/painters/chart_vector_painter.dart`: `ChartVectorPainter` y `MathExpressionEvaluator` (graficador de funciones `f(x)`, barras, líneas, pastel, dispersión, etc.).
- `lib/canvas_engine/painters/stem_tool_painter.dart`: `StemToolPainter` (25 motores vectoriales STEM en Dart puro).
- `lib/canvas_engine/painters/extended_vector_tool_painter.dart`: `ExtendedVectorToolPainter` (30 motores paramétricos avanzados).
- `lib/canvas_engine/registry/procedural_object_composer.dart` y `svg_asset_registry.dart`: Composición procedural y registro de SVGs/objetos.
- `lib/canvas_engine/widgets/ai_canvas_widget.dart`: `AiCanvasWidget` (reproductor interactivo Video ↔ Tarjetas, controles Play/Pausa, fullscreen `edgeToEdge`).
- `lib/canvas_engine/widgets/ai_rich_message_view.dart`: `AiRichMessageView` (renderiza texto, fórmulas, lienzo y botones de acceso directo).
- `lib/canvas_engine/widgets/animated_character_widget.dart`: `AnimatedCharacterWidget` (personaje/tutor animado en escena).
- `lib/canvas_engine/services/canvas_playback_settings.dart`: `CanvasPlaybackSettings` (voz, subtítulos CC, velocidad `0.75x–2.0x`).
- `lib/canvas_engine/services/canvas_narration_service.dart`: `CanvasNarrationService` (coordinador exclusivo TTS + delegado de Audio HD).
- `lib/canvas_engine/services/canvas_sfx_service.dart` (+ `_stub.dart` / `_web.dart`): `CanvasSfxService` (efectos `pop`, `whoosh`, `chime` vía Web Audio API / háptica).
- `lib/canvas_engine/services/user_avatar_preference_service.dart`: Preferencia de género/avatar del tutor (`male` / `female`).

### B. Integración en `app_estudiante/lib/features/tutor/`
Conecta `lienzo_ia` con Firebase Auth, Vertex AI (`geminiRouter`), planes de pago, dinámicas pre-generadas y voz HD:
- `esfm_tutor_canvas_screen.dart`: `EsfmTutorCanvasScreen` (envuelve `ChatTutorScreen`, inyecta `AiProxyTransport`, detecta materia desde `QuestionModel`, aplica cuotas y onboarding).
- `ai_plan_quota_policy.dart`: `AiPlanQuotaPolicy` (espejo en cliente de las políticas de presupuesto USD, ciclos y capacidades por plan).
- `official_dynamic_service.dart` y `official_dynamic_vault_service.dart`: Cliente HTTP y bóveda offline cifrada para las 804 dinámicas oficiales (`q2026_001`..`q2026_804`).
- `tutor_voice_service.dart` y `hd_audio_cache*.dart`: Reproducción y caché de voz HD (Cloud Storage + Chirp 3 HD).
- `kai_chat_shortcuts_service.dart`, `kai_player_context_builder.dart`, `tutor_ai_chat_sheet.dart`, `floating_tutor_button.dart`, `tutor_diagnosis_engine.dart`.

### C. Backend en `functions/`
- `functions/index.js`:
  - `geminiRouter`: Proxy seguro hacia Vertex AI (0 API keys en el cliente), con caché compartida (`ai_explanations_cache`), saludos gratuitos a $0 y control atómico de cuota.
  - `getOfficialDynamic`: Sirve las 804 tarjetas dinámicas pre-generadas desde Storage con reserva atómica de cuota reducida.
  - `synthesizeChirpTts`: Síntesis de voz HD bajo demanda con Chirp 3 (`chirp-3.0-generate-001`).
- `functions/ai_billing_helpers.js`: Cascadas de modelos, tarifas por 1M tokens, `PLAN_AI_POLICIES`, `resolveThinkingLevel()`, `computeVertexCostUsd()`.
- `functions/official_dynamic_helpers.js`: Validación y cálculo de peso (`weightFactor`) de dinámicas oficiales.

### D. Herramientas y Esquemas en `shared/tools/`
- `shared/tools/catalogo_herramientas_exacto.json`: Lista canónica (`schemaVersion: "2.0"`) de todas las herramientas válidas, primitivas y parámetros aceptados.
- `shared/tools/validate_lienzo_json.py`: Validador estricto de **15 compuertas** para lotes de tarjetas JSON (cero LaTeX, rangos `[0..100]`, límites de palabras para voz, etc.).
- `shared/tools/builder_cli.dart`: Herramienta CLI auxiliar.

---

## 2. Gestión de Materias (`EsfmSpecialty` y Contexto)

Las materias dentro del módulo `lienzo_ia` se representan con el enum `EsfmSpecialty` en `ai_chat_service.dart`:
1. `general` (*General ESFM*, tema `notebook`)
2. `matematica` (*Matemática y Lógica*, tema `notebook`)
3. `fisica` (*Física*, tema `blueprint`)
4. `quimica` (*Química*, tema `laboratory`)
5. `biologia` (*Biología y Geografía*, tema `nature`)
6. `historia` (*Historia y Pedagogía*, tema `nature`)
7. `lenguaje` (*Lenguaje y Literatura*, tema `notebook`)

**Cómo funciona:**
- Cada especialidad define `label`, `shortLabel`, `toolsSummary`, `defaultTheme`, `accentHex` y `quickPrompts` (sugerencias rápidas).
- **Detección automática desde simulacros:** `EsfmTutorCanvasScreen._matchSpecialtyText` inspecciona el componente, tema y enunciado de la `QuestionModel` activa y selecciona automáticamente la `EsfmSpecialty` correspondiente antes de abrir `ChatTutorScreen`.
- **Ahorro de tokens por materia:** `AiChatService` inyecta en `systemInstruction` únicamente las herramientas y reglas relevantes para la `EsfmSpecialty` seleccionada en lugar de enviar las 220+ herramientas en cada petición.
- **Contexto de pregunta (`ChatQuestionContext`):** Empaqueta `questionId`, `component`, `topic`, `statement`, `options`, `selectedOption`, `correctOption`, `rationale` y `revealAnswer` para que modelos ligeros entiendan exactamente qué pregunta está resolviendo el estudiante sin saturar el prompt del usuario.

---

## 3. Gestión de IAs y Modelos (`AiProvider`, `AiConfig`, `geminiRouter`)

El módulo soporta 4 modos en `AiProvider`:
- `demo`: Respuestas locales pre-construidas sin conexión ni gasto de tokens (`0 tokens • Modo Demo`).
- `gemini` / `openai`: Llamada directa usando API Key (`.env` o `--dart-define=GEMINI_API_KEY=...`, útil en desarrollo o módulo standalone).
- `proxy`: **Modo de producción en `app_estudiante`**. Usa `AiProxyTransport` inyectado por `EsfmTutorCanvasScreen` para enviar `AiProxyRequest` a la Cloud Function `geminiRouter`.

### Cascadas de Modelos en Producción (`functions/ai_billing_helpers.js`)
El cliente NO elige el modelo exacto por seguridad; envía `qualityTier` (`'basic'` o `'advanced'`) y `mode` (`'plain'` o `'canvas'`):
- `BASIC_MODEL_CASCADE`: `["gemini-3.1-flash-lite"]`
- `ADVANCED_MODEL_CASCADE`: `["gemini-3.8-flash", "gemini-3.5-flash-lite", "gemini-3.1-flash-lite"]`

### Control de Razonamiento (`resolveThinkingLevel`)
Para evitar que los *thinking tokens* disparen el costo:
- `qualityTier === "advanced"`: `'medium'` en modo `canvas`, `'low'` en modo `plain`.
- `qualityTier === "basic"`: `'low'` en modo `canvas`, `'minimal'` en modo `plain`.

---

## 4. Gestión de Tokens, Cuotas y Energía IA (%)

El sistema cobra y mide el consumo en **USD reales** calculados sobre `usageMetadata` de Vertex AI y los convierte en un porcentaje de la barra de **Energía IA (0% a 100%)** según el plan del usuario.

### Tarifas de Referencia (`MODEL_PRICING_PER_1M_USD`)
| Modelo | Input (/1M) | Cached Input (/1M) | Output + Thinking (/1M) |
| :--- | :---: | :---: | :---: |
| `gemini-3.1-flash-lite` | \$0.25 | \$0.025 | \$1.50 |
| `gemini-3.5-flash-lite` | \$0.30 | \$0.030 | \$2.50 |
| `gemini-3.8-flash` | \$1.50 | \$0.150 | \$7.50 |

*(Chirp 3 HD TTS: \$30.00 / 1M caracteres).*

### Políticas por Plan (`AiPlanQuotaPolicy` ↔ `PLAN_AI_POLICIES`)
| Plan | Ciclo de Reinicio | Presupuesto USD/Ciclo | Lienzo IA | Modelo Avanzado | Historial | Voz HD | Memoria (`maxHistoryTurns`) | Tarifa Dinámicas Oficiales (804) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **Gratuito (0 Bs)** (`free`) | Semanal (`168h` rolling) | \$0.015 | No (solo 3 demos/sem) | No | No | No (TTS sistema) | 1 intercambio (2 msgs) | 3 pruebas semanales RAM-only |
| **Básico (19 Bs)** (`mensual_20bs`) | Cada 3 días (`72h` rolling) | \$0.080 | Sí (Básico) | No | No | No (TTS sistema) | 3 intercambios (6 msgs) | Base `2.0%` (~50/ciclo) |
| **Completo (50 Bs)** (`vitalicio_50bs`) | Diario (`00:00 UTC-4`) | \$0.060 | Sí (Básico + Potente) | Sí | Sí | Sí (Storage + Chirp 3) | 3 intercambios (6 msgs) | Base `1.5%` (~66/día) |
| **Tutor VIP (100 Bs)** (`tutor_vip`) | Diario (`00:00 UTC-4`) | \$0.130 | Sí (Básico + Potente) | Sí | Sí | Sí (Storage + Chirp 3) | 3 intercambios (6 msgs) | Base `0.8%` (~125/día) |

### Optimizaciones de Costo ($0)
1. **Saludos locales (`isShortGreetingOrClosing`)**: En `geminiRouter` (modo `plain`), saludos o despedidas cortas responden localmente con `modelUsed: "local-greeting-0pct"` a costo `0`.
2. **Caché compartida (`ai_explanations_cache/{cacheKey}`)**: Si la misma explicación ya fue generada y guardada en Firestore, se devuelve al instante con `0%` de descuento de cuota.
3. **Reserva y reembolso atómico**: `geminiRouter` reserva el estimado (`estimatedReserveUsd`) antes de llamar a Vertex AI y ajusta/reembolsa la diferencia real tras recibir `usageMetadata` (o reembolsa el 100% si Vertex falla).

---

## 5. Flujo de Generación (Texto vs Lienzo vs Dinámicas Oficiales)

### A. Generación en Vivo con IA
1. **Detección de intención (`CanvasIntentDetector`)**:
   - Analiza el prompt normalizado buscando frases (`"tarjetas dinamicas"`, `"en lienzo"`, `"paso a paso visual"`, `"diagrama de venn"`, etc.) o palabras clave (`dinamica`, `lienzo`, `diagrama`, `graficar`, `storyboard`, etc.).
   - Si el usuario activa manualmente el botón de Lienzo o `CanvasIntentDetector.requestsVisualCanvas(prompt)` es `true` (y el plan lo permite), `mode` pasa a `'canvas'` y `expectJson = true`.
2. **Normalización y Reparación (`EasyJsonNormalizer`)**:
   - Limpia *markdown fences*, comas colgantes y comillas tipográficas.
   - Traduce alias en español/inglés (`escenas` -> `frames`, `texto` -> `caption`, `tema` -> `theme`, `transicion` -> `transition`).
   - Convierte nombres de colores (`"azul"`, `"rojo"`, `"gold"`) a `Color`.
   - Expande atajos de 1 línea para ahorrar 60–75% de tokens.
3. **Expansión Determinística (`UniversalLayoutEngine` + `ReusableChartToolkit`)**:
   - Convierte layouts semánticos y herramientas (`tool`) en listas de `CanvasElement` posicionados automáticamente, reservando franja inferior para personaje (`hasChar`) y `resultBadge` sin solapamientos.
4. **Sanitización y Anti-Colisión**:
   - `MathTextSanitizer` reemplaza comandos LaTeX (`\frac`, `\Rightarrow`, `\times`, `$...$`) por Unicode limpio.
   - `CollisionResolver` ajusta etiquetas flotantes en `CanvasScenePainter`.

### B. Dinámicas Oficiales Pre-generadas (`q2026_001` .. `q2026_804`)
Para las 804 preguntas oficiales del banco 2026, las escenas ya están pre-diseñadas en JSON:
- `OfficialDynamicService.fetchOfficialDynamic()` llama a `getOfficialDynamic` (Cloud Function).
- Se calcula el peso dinámico `weightFactor` según bytes del JSON y número de frames (`0.60*(bytes/2400) + 0.40*(frames/3)`).
- Los planes de pago pueden guardar la dinámica cifrada offline en `OfficialDynamicVaultService` (`persistencePolicy: 'encrypted_offline'`); el plan gratuito solo en RAM (`'ram_only'`).
- Todo JSON oficial debe pasar las **15 compuertas** de `shared/tools/validate_lienzo_json.py` (sin LaTeX, coordenadas `[0..100]`, límites de palabras para voz, herramientas válidas en `catalogo_herramientas_exacto.json`).

---

## 6. Forma del JSON y Herramientas de Diseño Vectorial

**Regla de Oro del Repositorio:** Cero iconos rasterizados o SVGs generados por IA; todo se dibuja con código Dart puro (`CustomPainter`) e iconografía `lucide_icons_flutter`.

### Formato Típico de Escena (`CanvasScene`)
Una respuesta visual contiene una lista de `frames` (escenas). Cada frame puede usar:
- **Metadatos del frame**: `id`, `caption` (`c` / `text`), `formula` (`eq`), `durationMs`, `theme` (`th`: `notebook`, `blueprint`, `laboratory`, `nature`, etc.), `transition` (`tr`), `voice`.
- **Personaje compacto (`ch`)**: `"Ana|teacher|f|explain|book|¡Observa la fórmula!"` (Nombre | Rol | Género `m`/`f` | Acción | Prop | Diálogo).
- **Herramienta de 1 línea (`tool` / `g`)**:
  - Ejemplo: `{"tool": "cartesian", "fn": "x^2-4", "points": [[-2,0],[2,0]]}`
  - O cualquiera de las **220+ herramientas** de `VectorToolCatalog` (ej. `ohm_law`, `dna_helix`, `normal_dist`, `bolivia_regions`, `punnett_square`, `bohr_atom`, `supply_demand`, `equation_steps`).
- **Edición incremental entre frames (`edit` / `e` / `reuse`)**:
  - El Frame 1 define la herramienta base; los Frames 2..N solo envían `"reuse": true` y `"edit": {...}` con los cambios (resaltar un punto, añadir un vector, cambiar la etiqueta), ahorrando cientos de tokens.
- **Primitivas de dibujo directo (`draw`)**:
  - Formas normalizadas en rango `[0, 100]` (`x`, `y`, `w`, `h`, `x2`, `y2`, `r` en `[3, 48]`), máximo 10 figuras por escena.

### Motores de Pintado (`painters/`)
1. **`ChartVectorPainter`**: Gráficas cartesianas (`MathExpressionEvaluator` soporta `+ - * / ^`, `sin`, `cos`, `tan`, `sqrt`, `ln`, `log`, `exp`, `pi`, `e`), barras, líneas, pastel, dona, radar, dispersión, recta numérica, velocímetro.
2. **`StemToolPainter` (25 motores)**: `matrix_math`, `equation_steps`, `unit_circle`, `box_plot`, `histogram`, `probability_tree`, `fraction_bars`, `abacus`, `clock_angle`, `free_body`, `circuit_diagram`, `wave_plot`, `optics_lens`, `projectile_motion`, `energy_bars`, `bohr_atom`, `molecule_view`, `ph_scale`, `lab_beaker`, `punnett_square`, `cell_diagram`, `flowchart_diagram`, `swot_matrix`, `memory_array`, `aspa_table`.
3. **`ExtendedVectorToolPainter` (30 motores)**: `polar_plot`, `vector_plane`, `set_operations`, `logic_gate`, `truth_table`, `periodic_tile`, `chemical_reaction`, `phase_diagram`, `simple_machine`, `solar_orbit`, `concentric_layers`, `dna_helix`, `bio_system`, `geo_compass_map`, `music_staff`, `syntax_tree`, `story_arc`, `grammar_cards`, `kanban_board`, `gantt_chart`, `graph_network`, `binary_tree`, `gaussian_curve`, `supply_demand`, `probability_visual`, `coordinate_transform`, `measurement_gauge`, `venn_three`, `ishikawa_fishbone`, `kpi_infographic`.
4. **`ReusableChartToolkit` + `VectorToolCatalog`**: Mapean más de 220 nombres semánticos (en inglés y español) a los motores anteriores con colores y parámetros por defecto.

---

## 7. Reproducción, Animación, Voz y SFX

El widget `AiCanvasWidget` está optimizado para dispositivos Android de gama baja y Flutter Web:

1. **Cero CPU/GPU en reposo**:
   - `_loopController` (60fps para ondas, partículas y personajes) **solo corre mientras `_isPlaying == true`**. Al pausar o terminar, se detiene por completo.
   - Usa `RepaintBoundary` para aislar el repintado del lienzo respecto al `ListView` del chat.
2. **Animaciones por escena (`CanvasScenePainter`)**:
   - Entrada de 450ms (`Curves.easeOutCubic`) con escalonamiento (`staggerStart`) y `fade + scale (0.92 -> 1.0)`.
   - Líneas, flechas y vectores se trazan progresivamente mediante `Path.computeMetrics()`.
   - La escena final aplica un rebote elástico de 700ms (`Curves.elasticOut`) en el badge de resultado.
3. **Controles y Vistas (`CanvasPlaybackSettings`)**:
   - Vista dual: **Reproductor tipo Video** ↔ **Tarjetas en ListView**.
   - Modo ampliado a ancho completo (`edgeToEdge`) en teléfonos.
   - Velocidad configurable (`0.75x` a `2.0x`), subtítulos CC activables y control de voz.
4. **Sistema de Voz Híbrido (`CanvasNarrationService` + `TutorVoiceService`)**:
   - **Coordinador exclusivo (`claimPlayback`)**: Garantiza que solo un reproductor hable a la vez en el chat.
   - **Audio HD (Planes Completo/VIP)**: Delegado inyectado que reproduce audio pre-generado desde Cloud Storage (`/audio_hd/`) o sintetiza bajo demanda con `synthesizeChirpTts` (Chirp 3 HD), respetando el género del avatar (`male`/`female`).
   - **Fallback gratuito a TTS nativo ($0)**: `flutter_tts` en español (`es-ES`) con protección Web (`markUserInteraction()` para evitar `SpeechSynthesisErrorEvent: not-allowed` y debounce de cancelación de 120ms).
5. **Efectos de Sonido (`CanvasSfxService`)**:
   - Sintetiza `pop` (elementos), `whoosh` (cambio de escena) y `chime` (escena final) en Web Audio API o háptica/sonidos del sistema sin archivos MP3 externos.

---

## 8. Guía Rápida para Otro Agente

- **¿Agregar una nueva materia?** Edita `EsfmSpecialty` en `lienzo_ia/lib/core/services/ai_chat_service.dart`, su prompt compacto y el mapeo en `EsfmTutorCanvasScreen._matchSpecialtyText` (`app_estudiante`).
- **¿Agregar una nueva herramienta de diseño?**
  1. Si usa un motor existente con nuevos defaults, agrégala en `VectorToolCatalog.catalog` (`vector_tool_catalog.dart`).
  2. Si requiere un motor nuevo, impleméntalo en `StemToolPainter` o `ExtendedVectorToolPainter` y regístralo en `ReusableChartToolkit`.
  3. Actualiza `shared/tools/catalogo_herramientas_exacto.json` para que `validate_lienzo_json.py` la acepte.
- **¿Modificar límites de tokens, modelos o precios?** Actualiza **ambos** archivos espejo para mantener sincronía cliente/servidor:
  - Backend: `functions/ai_billing_helpers.js` (`BASIC_MODEL_CASCADE`, `ADVANCED_MODEL_CASCADE`, `MODEL_PRICING_PER_1M_USD`, `PLAN_AI_POLICIES`).
  - Cliente: `app_estudiante/lib/features/tutor/ai_plan_quota_policy.dart` (`AiPlanQuotaPolicy`).
- **¿Validar un lote de escenas JSON?** Ejecuta:
  ```powershell
  python shared/tools/validate_lienzo_json.py <carpeta_o_archivo.json>
  ```
- **¿Correr pruebas del módulo?**
  ```powershell
  cd d:\ESFM\lienzo_ia
  flutter test
  ```
