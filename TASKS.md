# Tareas

## Verificación pendiente (requiere hardware)

- [ ] Android real: grabar 1 h con la pantalla apagada; comprobar la
      notificación persistente, que no se corte el audio y el consumo de batería.
- [ ] Android real: importar MP3/M4A/OGG/MP4 (MediaCodec) y transcribir.
- [ ] Android real: guardar documentos con el selector del sistema y compartir.
- [ ] Windows real: instalador, selección de micrófono, grabación larga,
      Credential Manager para claves de API, impresión.
- [ ] Medir tiempos de transcripción por modelo en un móvil de gama media.

## Fase 3

- [ ] Diarización con `OfflineSpeakerDiarization` de sherpa-onnx
      (segmentación pyannote + embeddings 3D-Speaker); asignar
      "Interlocutor N" automáticamente sin identificar personas reales.
- [ ] Windows: captura del audio del sistema (WASAPI loopback) mezclada con
      el micrófono, mediante un plugin nativo propio.
- [ ] Windows: decodificador de importación con Media Foundation para no
      depender de `ffmpeg.exe`.

## Fase 4+

- [ ] Recordatorios de tareas con notificaciones locales; exportar .ics.
- [ ] Editor del contenido del documento antes de exportar (hoy se edita el
      análisis, del que se genera el documento).
- [ ] Asistente en vivo (transcripción en streaming durante la grabación).
- [ ] PIN/biometría y cifrado de base y audio.
- [ ] Sincronización opcional con Supabase.

## Deuda técnica / problemas conocidos

- Flutter 3.50 marca `package:flutter/material.dart` como obsoleto en favor
  de `package:material_ui`. Funciona; migrar cuando el paquete sea estable
  (avisos `deprecated_member_use` en `flutter analyze`).
- Linux (solo desarrollo): `audioplayers` aborta el proceso sin los plugins
  de GStreamer, y `flutter_secure_storage` aborta sin un servicio de llavero.
  Ambos son errores nativos que Dart no puede capturar. Mitigado: el almacén
  seguro solo se consulta si el proveedor de IA usa clave.
- El APK universal pesa ~168 MB por las bibliotecas nativas de todas las
  arquitecturas: distribuir con `--split-per-abi` o AAB.
- Transcribir voces sintéticas (espeak) da resultados pobres; las pruebas de
  calidad deben hacerse con voz humana.
