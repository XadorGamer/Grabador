# Notelia AI

Asistente de reuniones y notas **local primero**: graba, transcribe sin
conexión con Whisper, analiza la reunión (decisiones, acuerdos, tareas,
pendientes…) sin inventar información y genera documentos profesionales en
PDF, Word, Markdown, TXT, CSV y subtítulos SRT/VTT.

- **Plataformas:** Android (APK/AAB) y Windows 10/11 (instalador). El código
  es Flutter y está preparado para web, iOS, macOS y Linux.
- **Costo recurrente:** cero. La transcripción y el análisis básico funcionan
  en el dispositivo. Los proveedores de IA en la nube son opcionales y siempre
  piden confirmación antes de enviar datos.
- **Idiomas:** español e inglés (detección automática y selección manual).

## Funciones (estado actual)

| Área | Estado |
|---|---|
| Grabación (pausa, marcadores, notas rápidas, autoguardado, recuperación tras cierre) | ✅ |
| Grabación con pantalla apagada en Android (servicio en primer plano + notificación) | ✅ (pendiente de prueba en dispositivo real) |
| Transcripción local Whisper (tiny → large-v3) con VAD, progreso, cancelar/reanudar | ✅ verificada |
| Gestor de modelos (tamaño, RAM, recomendación automática, descarga reanudable) | ✅ |
| Interlocutores: etiquetas, nombres, colores, filtro, corrección manual | ✅ (diarización automática: fase 3) |
| Análisis: local por reglas o con LLM (Ollama, llama.cpp, Gemini, OpenAI, Claude) con citas verificadas | ✅ |
| Documentos: 10 tipos, vista previa, PDF/DOCX/MD/TXT, CSV de tareas, SRT/VTT, plantillas, versiones | ✅ verificado |
| Notas Markdown con IA y dictado local | ✅ |
| Tareas: lista, kanban, calendario, sugerencias IA con aprobación | ✅ (recordatorios con notificación: fase 4) |
| Asistente (preguntas sobre reuniones con fuentes citadas, BM25 local + LLM) | ✅ |
| Biblioteca, proyectos, favoritos, papelera, búsqueda global | ✅ |
| Importar audio/vídeo/PDF/DOCX/TXT/MD | ✅ (Windows: requiere `ffmpeg.exe` para audio comprimido) |
| Copias de seguridad / restauración (.zip) | ✅ |
| Estadísticas | ✅ |
| Audio del sistema en Windows (WASAPI loopback), PIN/biometría, cifrado, sincronización Supabase | Ver [ROADMAP.md](ROADMAP.md) |

## Compilar

Requisitos: Flutter 3.50+ (Dart 3.14+). Android: SDK 37, NDK 28, Java 17+.
Windows: Visual Studio 2022 con "Desarrollo para el escritorio con C++".

```bash
flutter pub get
flutter test

# Android
flutter build apk --release --split-per-abi   # APK por arquitectura
flutter build appbundle --release             # AAB para Play Store

# Windows (en Windows)
flutter build windows --release
iscc installer\notelia.iss                    # instalador en dist\
```

La firma de publicación de Android se lee de `android/key.properties`
(no se versiona; ver [TESTING.md](TESTING.md)). Sin ese archivo se usa la
clave de depuración, válida solo para pruebas.

El workflow [`.github/workflows/build.yml`](.github/workflows/build.yml)
compila Android (APK + AAB) y el instalador de Windows en cada push y los
deja como artefactos descargables.

### Linux (desarrollo)

Necesita `gstreamer1.0-plugins-base`/`-good` (reproducción), un servicio
Secret Service (p. ej. gnome-keyring) para guardar claves de API, y
`ffmpeg`/`pdftotext` para importar. Sin GStreamer o sin llavero, los plugins
nativos terminan el proceso; ver [TASKS.md](TASKS.md).

## Primeros pasos en la app

1. **Ajustes → Modelos**: descarga el modelo recomendado (Whisper Base en la
   mayoría de equipos; ~160 MB).
2. **Nueva reunión → Grabar ahora**. Al detener, se transcribe
   automáticamente.
3. En la reunión: **Análisis → Analizar** y luego **Generar documento**.

## Documentación

- [ARCHITECTURE.md](ARCHITECTURE.md) — capas, decisiones técnicas y licencias
- [ROADMAP.md](ROADMAP.md) — fases 0–7
- [TASKS.md](TASKS.md) — pendientes concretos y problemas conocidos
- [TESTING.md](TESTING.md) — pruebas automáticas y manuales
- [PRIVACY.md](PRIVACY.md) — qué datos se guardan y cuándo salen del equipo
- [CHANGELOG.md](CHANGELOG.md)
- [CLAUDE.md](CLAUDE.md) — guía para agentes de desarrollo
