# Changelog

## [0.1.0] — 2026-12-09

Primera versión funcional (fases 0–2).

### Añadido
- Grabación con pausa, marcadores, notas rápidas, forma de onda real,
  selección de micrófono y calidad, autoguardado y recuperación tras cierres.
- Servicio en primer plano de Android (micrófono, notificación persistente,
  wakelock con límite) para grabar con la pantalla apagada.
- Transcripción local con Whisper (sherpa-onnx) + Silero VAD en segundo
  plano, por bloques, con progreso, cancelación y reanudación.
- Gestor de modelos tiny → large-v3 con tamaño, RAM y recomendación.
- Edición de la transcripción, interlocutores con nombre y color, búsqueda,
  reproducción desde un segmento, velocidad 0,5×–2×.
- Análisis local por reglas o con LLM (Ollama, servidor compatible OpenAI,
  Gemini, OpenAI, Anthropic) con citas verificadas, versiones y modos
  especializados.
- 10 tipos de documento con vista previa y exportación PDF/DOCX/MD/TXT,
  CSV de tareas, SRT/VTT, plantillas y versiones en la biblioteca.
- Notas Markdown con barra de formato, acciones de IA y dictado local.
- Tareas con lista, kanban, calendario y sugerencias que requieren aprobación.
- Asistente de preguntas sobre reuniones y notas con fuentes citadas.
- Biblioteca con proyectos, favoritos y papelera; importación de audio,
  vídeo y documentos; copias de seguridad; estadísticas; español e inglés.
- CI: compilación de APK/AAB e instalador de Windows (Inno Setup).
