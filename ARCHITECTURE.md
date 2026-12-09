# Arquitectura

## Capas

```
lib/
  core/        rutas de datos, formato, ids, tema (sin dependencias de UI de negocio)
  data/        Drift (SQLite), repositorios, ajustes, almacén seguro, copias
  features/
    recording/      captura PCM → WAV incremental, servicio Android, recuperación
    transcription/  motor sherpa-onnx en isolate, catálogo y gestor de modelos
    ai/             proveedores LLM, análisis extractivo/LLM, verificación de citas
    documents/      modelo de documento → PDF / DOCX / MD / TXT / SRT / VTT / CSV
    meetings/ notes/ tasks/ library/ assistant/ stats/ settings/ home/ shell/  (UI)
  l10n/        ARB es/en (≈370 claves) → AppLocalizations generado
  widgets/     componentes compartidos
```

Estado con **Riverpod 3** (Notifier/StreamProvider). Navegación con
**GoRouter** (`StatefulShellRoute`: barra inferior en móvil, barra lateral
en pantallas ≥ 840 px con vistas de varios paneles).

### Flujo principal

1. **Grabación** — `record` entrega PCM16 mono en streaming; Dart escribe el
   WAV y reescribe la cabecera cada ~5 s, de modo que un cierre inesperado
   deja un archivo válido. La reunión se guarda en la base cada 10 s. Al
   abrir la app, `recoverInterruptedRecordings` repara cabeceras y marca la
   reunión como recuperada. En Android, `RecordingService.kt` (servicio en
   primer plano tipo *microphone* + wakelock parcial con límite) mantiene la
   grabación con la pantalla apagada.
2. **Transcripción** — `TranscriptionRun` lanza un isolate: lee el WAV en
   bloques de 10 s (memoria constante para grabaciones de horas), remuestrea
   a 16 kHz, segmenta con Silero VAD y decodifica cada segmento con Whisper.
   Cada segmento se guarda al instante junto con el punto de reanudación;
   cancelar o cerrar la app permite continuar después. Filtros contra
   alucinaciones típicas de Whisper (bucles de repetición, frases de relleno).
3. **Análisis** — `MeetingAnalysis` es la única fuente para la vista, los
   documentos y las tareas. Dos generadores:
   - *Extractivo* (sin modelo, siempre disponible): reglas ES/EN que solo
     copian frases literales.
   - *LLM*: map-reduce por bloques de ~18 k caracteres con instrucciones de
     no inventar, separar propuestas de decisiones y usar "No especificado".
   En ambos, `groundAnalysis` comprueba cada cita contra la transcripción
   (similitud ≥ 0,75) y corrige la marca de tiempo; lo no verificado se
   señala en la UI y en los documentos. Los análisis se versionan.
4. **Documentos** — `buildDocument` convierte fuente + opciones en bloques
   neutrales que renderizan `pdf_renderer` (paquete `pdf`, fuentes Noto
   incluidas, cabeceras de tabla repetidas, numeración "Página X de Y"),
   `docx_renderer` (OOXML escrito a mano: estilos, numeración, cabecera/pie,
   tablas con cabecera repetida) y los renderizadores de texto. Exportación
   100 % sin conexión.

### Datos

SQLite vía **Drift** (`notelia.sqlite` en la carpeta de soporte de la app,
modo WAL, índices). Los archivos grandes (audio, documentos, modelos,
importaciones) viven en disco; la base guarda rutas relativas. Esquema
versión 1 con `MigrationStrategy`; las migraciones nunca borran datos.
Copias de seguridad: `VACUUM INTO` + zip de las carpetas de datos;
la restauración se aplica al reiniciar y conserva los datos anteriores en
`backups/before_restore_*`.

Claves de API: `flutter_secure_storage` (Android Keystore, Windows
Credential Manager, libsecret en Linux). Nunca en la base ni en ajustes.

## Decisiones técnicas

### sherpa-onnx en lugar de compilar whisper.cpp

La especificación sugería whisper.cpp. Se eligió **sherpa-onnx** (paquete
`sherpa_onnx` 2.0.4, Apache-2.0, k2-fsa) porque:

- Publica binarios precompilados para Android (arm64, armv7, x86_64),
  Windows, Linux, macOS, iOS y web → sin cadena de compilación C++ propia ni
  bindings FFI que mantener.
- Incluye en un mismo paquete Whisper (ONNX int8), **Silero VAD** y
  **diarización de interlocutores** (necesaria en la fase 3).
- Los modelos Whisper exportados a ONNX int8 conservan la calidad de los
  originales (MIT) con menor tamaño.

Se verificó con audio real: Whisper Base transcribe ~17 s de audio en ~3 s
en una CPU x64 de 4 núcleos (ver TESTING.md).

### Otras elecciones

| Necesidad | Elección | Licencia | Motivo |
|---|---|---|---|
| Estado | flutter_riverpod 3 | MIT | Pedido en la especificación |
| Navegación | go_router 18 | BSD-3 | Shell con ramas, deep links |
| Base de datos | drift 2.35 | MIT | Tipado, migraciones, streams reactivos |
| Captura de audio | record 7 | BSD-3 | Streaming PCM y lista de micrófonos en Android/Windows |
| Reproducción | audioplayers 6 | MIT | Velocidad variable en todas las plataformas |
| PDF / impresión | pdf 3 + printing 5 | Apache-2.0 | Generación nativa en Dart, vista previa e impresión |
| DOCX | escritor propio + archive | MIT | No existe un paquete Dart mantenido para DOCX con tablas y cabeceras |
| Archivos | file_picker 13, share_plus 13 | MIT / BSD-3 | Selector del sistema (SAF en Android), compartir |
| Gráficos | fl_chart | MIT | Estadísticas |
| Fuentes | Noto Sans/Serif | OFL | Acentos y ñ en PDF |
| Decodificación (Android) | MediaCodec (Kotlin propio) | — | Sin dependencias, cualquier formato del sistema |
| Decodificación (escritorio) | ffmpeg externo | LGPL/GPL (no se distribuye) | Ver TASKS.md: Media Foundation pendiente |
| LLM | HTTP directo | — | Ollama, OpenAI-compatible (llama.cpp/LM Studio), Gemini, OpenAI, Anthropic |

API de Anthropic: `POST /v1/messages` con `anthropic-version` y modelo por
defecto `claude-opus-5-5`; requiere una **clave de API de la consola de
Anthropic** (la suscripción de Claude Code no da acceso a la API).

## Riesgos conocidos

- **Rendimiento en móviles modestos:** Whisper Small/Medium puede ser lento;
  el recomendador elige según RAM y prioriza velocidad en móvil.
- **Calidad del análisis extractivo:** sin LLM solo se extraen frases
  literales; los resúmenes redactados requieren un modelo.
- **Tamaño del APK universal (~168 MB):** se distribuye por ABI (`--split-per-abi`)
  o AAB.
- **Políticas de Android 14+** sobre servicios en primer plano: el servicio
  declara `foregroundServiceType="microphone"` y solo se inicia con la app en
  primer plano (al pulsar grabar).
