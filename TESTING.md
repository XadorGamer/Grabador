# Pruebas

## Automáticas

```bash
flutter analyze
flutter test
```

| Prueba | Qué verifica |
|---|---|
| `test/documents_test.dart` | Los 10 tipos de documento en PDF, DOCX, MD y TXT; carta/serif/inglés; cada parte XML del DOCX es XML válido; SRT, VTT y CSV |
| `test/text_utils_test.dart` | Colapso de repeticiones y filtros de alucinaciones de Whisper |
| `test/engine_test.dart` | Transcripción real con Whisper + VAD (se omite sin modelos) |
| `test/seed_demo_test.dart` | Crea un conjunto de datos de demostración con el código real: transcripción, análisis, tareas, notas y documentos (se omite sin variables) |

### Transcripción real (Linux x64)

```bash
SO=$(ls -d ~/.pub-cache/hosted/pub.dev/sherpa_onnx_linux-*/linux/x64)
LD_LIBRARY_PATH=$SO NOTELIA_SHERPA_LIB=$SO \
NOTELIA_TEST_MODELS=/ruta/modelos \     # sherpa-onnx-whisper-base/ y silero_vad.onnx
NOTELIA_TEST_MODEL=whisper-base NOTELIA_TEST_LANG=es \
NOTELIA_TEST_WAV=/ruta/audio.wav flutter test test/engine_test.dart
```

Los modelos se obtienen de las versiones de sherpa-onnx en GitHub
(`asr-models/sherpa-onnx-whisper-base.tar.bz2`, `silero_vad.onnx`).

### Documentos

`NOTELIA_DOC_OUT=/tmp/docs flutter test test/documents_test.dart` guarda los
archivos generados para revisarlos (pdftotext, LibreOffice, Word).

## Resultados de esta versión (0.1.0)

Verificado en el contenedor de desarrollo (Linux x64, sin GPU):

- `flutter analyze`: sin errores ni advertencias (solo avisos de obsolescencia
  de `material.dart`, ver TASKS.md).
- `flutter test`: todas las pruebas pasan.
- Transcripción real: Whisper Base, ~17 s de audio en español en ~3 s;
  reunión sintética de 75 s transcrita, segmentada y analizada.
- Documentos: PDF revisado con pdftotext y como imagen (acentos, tablas con
  cabecera repetida, numeración); DOCX convertido con LibreOffice sin errores.
- App de escritorio (Linux, Xvfb): inicio, detalle de reunión con
  reproductor, transcripción y análisis, compositor de documentos con vista
  previa PDF, tareas, notas, ajustes y estadísticas renderizan con datos reales.
- Android: `flutter build apk --release` compila (incluye servicio en primer
  plano y decodificador MediaCodec).

**No verificado aún** (requiere hardware): grabación con micrófono real,
comportamiento con pantalla apagada en Android, instalador de Windows. Ver
la lista en TASKS.md.

## Manuales (checklist por versión)

1. Grabar 2 min, pausar, marcar, nota rápida, detener → transcripción automática.
2. Forzar cierre durante la grabación → al reabrir aparece "grabación recuperada".
3. Cancelar una transcripción a mitad → "Reanudar" continúa desde el punto guardado.
4. Analizar con el proveedor local y con uno en la nube (aparece el aviso).
5. Generar acta: PDF y Word, guardar en biblioteca, descargar, compartir, imprimir.
6. Aprobar/rechazar tareas sugeridas; kanban (arrastrar) y calendario.
7. Copia de seguridad → restaurar → reiniciar → datos presentes; los anteriores
   quedan en `backups/before_restore_*`.

## Firma de Android

Crear `android/key.properties` (no se versiona):

```
storeFile=/ruta/notelia-release.jks
storePassword=...
keyAlias=notelia
keyPassword=...
```
