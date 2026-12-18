  # Módulo `lienzo_ia` — Guía de Integración en `D:\ESFM`

Este paquete contiene todo el **Tutor IA + Motor de Lienzo Interactivo** listo para integrarse como un paquete local de Flutter dentro de tu proyecto principal (`D:\ESFM\app_estudiante`), igual que tu carpeta `D:\ESFM\shared`.

---

## 1. Ubicación recomendada

Descomprime `lienzo_ia_module.zip` dentro de la raíz de tu proyecto `D:\ESFM\` de modo que quede así:

```text
D:\ESFM\
├── app_estudiante\
├── panel_admin\
├── shared\
├── lienzo_ia\          <-- Carpeta descomprimida aquí
│   ├── pubspec.yaml
│   ├── lib\lienzo_ia.dart
│   └── ...
└── functions\
```

---

## 2. Declarar el módulo en `app_estudiante/pubspec.yaml`

Agrega `lienzo_ia` en la sección `dependencies:` de `D:\ESFM\app_estudiante\pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  # ... tus dependencias actuales ...
  lienzo_ia:
    path: ../lienzo_ia
```

Luego ejecuta en la terminal dentro de `D:\ESFM\app_estudiante`:

```powershell
cd d:\ESFM\app_estudiante
flutter pub get
```

> **Nota sobre dependencias:** `lienzo_ia` ya declara internamente `dio`, `flutter_svg`, `flutter_tts`, `lucide_icons_flutter`, `shared_preferences`, `uuid`, `flutter_dotenv` y `material_ui`. No necesitas duplicarlas en `app_estudiante`, pero si ya usas alguna con una versión anterior (por ejemplo `dio` o `shared_preferences`), actualiza la versión en `app_estudiante/pubspec.yaml` o ajústala en `lienzo_ia/pubspec.yaml` para evitar conflictos.

---

## 3. Cómo abrir el Tutor IA + Lienzo en tu app

Importa el módulo con una sola línea:

```dart
import 'package:lienzo_ia/lienzo_ia.dart';
```

### Opción A: Abrir como pantalla completa (desde un botón o menú)

```dart
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => const ChatTutorScreen(
      title: 'Tutor ESFM IA',
      // En producción, pon `false` para que el estudiante no vea ni cambie la API Key
      allowApiConfigDialog: false,
      initialConfig: AiConfig(
        provider: AiProvider.gemini,
        apiKey: String.fromEnvironment('GEMINI_API_KEY'),
        model: AiConfig.defaultGeminiModel,
      ),
    ),
  ),
);
```

- Cuando navegas con `Navigator.push`, `ChatTutorScreen` detecta automáticamente `Navigator.canPop(context)` y muestra una flecha **Volver** a la izquierda (moviendo el botón de historial de chats a la barra de acciones).
- Si lo usas como pestaña fija dentro de un `BottomNavigationBar`, pasa `showBackButton: false`.

### Opción B: Abrir desde una pregunta de simulacro ("Explicar en Lienzo")

Ideal para el botón de **Justificación / Explicar con IA** al terminar un simulacro:

```dart
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => ChatTutorScreen(
      title: 'Explicación Visual',
      initialSpecialty: EsfmSpecialty.matematica, // o fisica, quimica, lenguaje, pedagogia, general...
      initialPrompt: 'Explica paso a paso esta pregunta del examen ESFM: $enunciadoPregunta',
      autoSendInitialPrompt: true,
      startWithCanvasMode: true, // Abre directo generando el lienzo interactivo
      allowApiConfigDialog: false,
      initialConfig: const AiConfig(
        provider: AiProvider.gemini,
        apiKey: String.fromEnvironment('GEMINI_API_KEY'),
      ),
    ),
  ),
);
```

### Opción C: Embeber solo el widget del Lienzo (`AiCanvasWidget`)

Si ya tienes un JSON de escena generado por tu backend o `AiChatService`:

```dart
final message = AiRichMessage.fromAiJson(jsonString, id: 'pregunta-42');
// Mostrar mensaje completo (texto + lienzo + fórmulas):
AiRichMessageView(message: message);

// O mostrar únicamente el lienzo:
if (message.hasCanvas) {
  AiCanvasWidget(scene: message.blocks.firstWhere((b) => b.scene != null).scene!);
}
```

---

## 4. Cómo pasar la API Key de Gemini en Web y Android

Tienes 3 opciones:

1. **Con `--dart-define` al compilar (Recomendado para APK y Web):**
   ```powershell
   # Web
   cd d:\ESFM\app_estudiante
   flutter build web --release --build-name=1.0.0 --build-number=2 --dart-define=GEMINI_API_KEY=TU_CLAVE_AQUI

   # Android APK
   flutter build apk --release --dart-define=GEMINI_API_KEY=TU_CLAVE_AQUI
   ```
   Y en Dart la lees con `const String.fromEnvironment('GEMINI_API_KEY')` y la pasas en `initialConfig`.

2. **Con archivo `.env` (`flutter_dotenv`):**
   Copia `.env.example` como `.env` en `app_estudiante/`, decláralo en `assets:` de `app_estudiante/pubspec.yaml`, y cárgalo en `main()`:
   ```dart
   await dotenv.load(fileName: '.env');
   ```
   Si no pasas `initialConfig`, `ChatTutorScreen` leerá automáticamente `GEMINI_API_KEY` desde `.env` (o funcionará en **Modo Demo** si no hay clave).

3. **Firebase Remote Config / Firestore / Cloud Functions:**
   Si prefieres obtener la configuración desde Firebase al iniciar sesión el estudiante, simplemente construye `AiConfig(provider: AiProvider.gemini, apiKey: claveObtenida)` y pásalo a `ChatTutorScreen(initialConfig: ...)`.

---

## 5. Checklist rápido de plataformas

- **Android (`android/app/src/main/AndroidManifest.xml`):** asegúrate de tener permiso de internet (normalmente ya lo tienes por Firebase):
  ```xml
  <uses-permission android:name="android.permission.INTERNET" />
  ```
- **Flutter Web:** los efectos de sonido (Web Audio API) y narración TTS (`flutter_tts`) ya tienen soporte web condicional integrado; no necesitas agregar ningún script extra en `web/index.html`.
- **Tests del módulo:** puedes verificar el módulo de forma independiente en cualquier momento con:
  ```powershell
  cd d:\ESFM\lienzo_ia
  flutter test
  ```
