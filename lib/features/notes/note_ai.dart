import '../ai/providers.dart';

/// Acciones de IA sobre notas. Todas piden no inventar información.
enum NoteAiAction { improve, fixSpelling, summarize, expand, translate, organize, toTasks }

String _systemPrompt(String lang) => lang == 'en'
    ? 'You are a careful writing assistant inside a notes app. Work only with '
        'the text provided. Never invent facts, names, dates or figures. If '
        'something is unclear, keep it as is. Reply with the resulting text '
        'only, in Markdown, without preambles or explanations.'
    : 'Eres un asistente de redacción cuidadoso dentro de una app de notas. '
        'Trabaja solo con el texto proporcionado. Nunca inventes hechos, '
        'nombres, fechas ni cifras. Si algo no está claro, consérvalo tal cual. '
        'Responde únicamente con el texto resultante, en Markdown, sin '
        'preámbulos ni explicaciones.';

String _instruction(NoteAiAction a, String lang) {
  final en = lang == 'en';
  return switch (a) {
    NoteAiAction.improve => en
        ? 'Improve the clarity and style of this text while keeping its meaning and language.'
        : 'Mejora la claridad y el estilo de este texto conservando su significado y su idioma.',
    NoteAiAction.fixSpelling => en
        ? 'Fix only spelling, grammar and punctuation. Do not change the wording otherwise.'
        : 'Corrige solo ortografía, gramática y puntuación. No cambies la redacción en lo demás.',
    NoteAiAction.summarize => en
        ? 'Summarize this text in a short paragraph followed by key bullet points.'
        : 'Resume este texto en un párrafo breve seguido de viñetas con los puntos clave.',
    NoteAiAction.expand => en
        ? 'Develop these notes into fuller prose, only elaborating what is already stated. Do not add new facts.'
        : 'Desarrolla estas notas en una redacción más completa, ampliando solo lo que ya se dice. No añadas datos nuevos.',
    NoteAiAction.translate => en
        ? 'Translate this text into Spanish if it is in English, or into English otherwise.'
        : 'Traduce este texto al inglés si está en español, o al español en caso contrario.',
    NoteAiAction.organize => en
        ? 'Reorganize this text with clear headings and bullet lists, without losing any content.'
        : 'Reorganiza este texto con títulos claros y listas, sin perder ningún contenido.',
    NoteAiAction.toTasks => en
        ? 'Extract only the explicit action items as a Markdown checklist ("- [ ] task"). '
            'Include owner and due date only if stated. If there are none, reply "No tasks found."'
        : 'Extrae solo las acciones explícitas como lista de casillas Markdown ("- [ ] tarea"). '
            'Incluye responsable y fecha solo si se mencionan. Si no hay, responde "No se encontraron tareas."',
  };
}

Future<String> runNoteAi(
    LlmClient client, NoteAiAction action, String text, String lang) async {
  final out = await client.complete(
    system: _systemPrompt(lang),
    user: '${_instruction(action, lang)}\n\n---\n$text\n---',
    maxTokens: 4000,
  );
  return out.trim();
}
