# CLAUDE.md

Guía para agentes que trabajan en este repositorio (Notelia AI, Flutter).

## Comandos

```bash
export PATH=/opt/sdk/flutter/bin:$PATH      # en el contenedor de desarrollo
flutter pub get
flutter gen-l10n                             # tras editar lib/l10n/*.arb
dart run build_runner build -d               # tras cambiar lib/data/database.dart
flutter analyze && flutter test
flutter build apk --release | flutter build linux --debug
```

## Reglas del proyecto

- **No inventar información** en análisis ni documentos: lo que no consta es
  "No especificado"/"Not specified"; las propuestas no son decisiones.
- **Privacidad:** nunca versionar audio, transcripciones, bases, modelos ni
  claves. Toda llamada a un proveedor en la nube pasa por
  `askCloudConsent` (lib/features/meetings/analysis_view.dart).
- Claves de API solo en `SecretStore` (flutter_secure_storage).
- Textos de UI siempre en `lib/l10n/app_es.arb` (plantilla) y `app_en.arb`.
- Esquema de base: incrementar `schemaVersion` y añadir migración que no
  borre datos.
- `MeetingAnalysis` es la fuente única para vista, documentos y tareas.
- Trabajo pesado (transcripción, PDF largos) fuera del hilo de UI
  (isolates); las funciones enviadas a `Isolate.run` deben ser de nivel
  superior para no capturar objetos de la interfaz.
- Antes de pedir autorización al usuario: servicios de pago, cambios
  destructivos, envío de datos privados, publicación, permisos sensibles.

## Mapa rápido

- Rutas: `lib/app.dart` · Shell adaptable: `lib/features/shell/app_shell.dart`
- Grabación: `features/recording/` + `android/app/src/main/kotlin/.../RecordingService.kt`
- Transcripción: `features/transcription/engine.dart` (isolate) y `transcription_service.dart`
- IA: `features/ai/` · Documentos: `features/documents/`
- Datos de demostración para capturas: `test/seed_demo_test.dart`
  (en depuración, `NOTELIA_INITIAL_ROUTE=/ruta` abre la app en esa pantalla).
