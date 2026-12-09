# Privacidad

Notelia AI está diseñada para funcionar **sin enviar nada a internet**.

## Qué se guarda y dónde

Todo queda en la carpeta de datos de la aplicación del dispositivo:

| Dato | Ubicación |
|---|---|
| Grabaciones (WAV) | `audio/` |
| Transcripciones, análisis, notas, tareas, ajustes | `notelia.sqlite` |
| Documentos generados | `documents/` |
| Archivos importados y adjuntos | `imports/`, `attachments/` |
| Modelos de transcripción | `models/` |
| Copias de seguridad | `backups/` (y donde el usuario elija) |
| Claves de API | Almacén seguro del sistema (Android Keystore / Windows Credential Manager) |

No hay cuentas, telemetría, analítica ni anuncios.

## Cuándo sale información del equipo

Solo en estos casos, y siempre por acción del usuario:

1. **Descarga de modelos** (Hugging Face / GitHub): no se envía ningún dato
   personal.
2. **Proveedor de IA en la nube** (Gemini, OpenAI, Anthropic): antes de cada
   análisis, acción de IA en notas o conversación con el asistente se muestra
   un aviso con el proveedor y la posibilidad de costo, con la opción de usar
   el análisis local. Se envía el texto de la transcripción o nota, nunca el
   audio. Ollama y servidores compatibles con OpenAI en la red local se
   consideran locales.
3. **Compartir / guardar como**: el usuario elige la aplicación o carpeta de
   destino.

## Grabar a otras personas

Antes de la primera grabación se muestra un aviso: informa a los
participantes y obtén su consentimiento conforme a la ley aplicable. La
identificación de interlocutores es genérica ("Interlocutor 1, 2…"); la app
**no** intenta identificar a personas reales por su voz. Los nombres solo los
asigna el usuario.

## Borrado

- Papelera para reuniones y notas; "Eliminar definitivamente" borra también
  el audio.
- Ajustes → Privacidad → **Eliminar todos los datos** (requiere escribir una
  palabra de confirmación). Las copias de seguridad ya exportadas no se tocan.
- Desinstalar la app en Windows no borra la carpeta de datos.

## Desarrollo

El repositorio nunca contiene grabaciones, transcripciones, bases de datos,
modelos ni claves (`.gitignore`). Las pruebas usan audio sintético.
