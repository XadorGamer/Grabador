# Hoja de ruta

| Fase | Contenido | Estado |
|---|---|---|
| 0 | Análisis de viabilidad, arquitectura, configuración del proyecto, documentación | ✅ |
| 1 | Núcleo: grabación robusta, transcripción local, gestor de modelos, biblioteca, reproductor | ✅ (falta prueba en dispositivo Android real) |
| 2 | Análisis (extractivo + LLM con citas verificadas), documentos profesionales, tareas sugeridas | ✅ |
| 3 | Diarización automática (sherpa-onnx speaker diarization), audio del sistema en Windows (WASAPI loopback mezclado con micrófono) | Pendiente |
| 4 | Notificaciones de recordatorios, exportación a calendario (.ics), plantillas avanzadas de documentos, edición directa del contenido del documento | Pendiente |
| 5 | Asistente en vivo durante la reunión (opcional), modelos LLM en el dispositivo Android (llama.cpp), búsqueda semántica con embeddings locales | Pendiente |
| 6 | Seguridad: PIN/biometría, cifrado de la base (SQLCipher) y del audio, bloqueo automático | Pendiente |
| 7 | Sincronización opcional con Supabase (cifrado extremo a extremo), web/iOS, publicación en tiendas | Pendiente (requiere autorización: publicación y servicios externos) |

Detalle de tareas concretas: [TASKS.md](TASKS.md).
