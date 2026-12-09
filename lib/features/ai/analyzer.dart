import 'dart:math' as math;

import '../../core/format.dart';
import 'analysis_model.dart';
import 'providers.dart';

/// Segmento de transcripción usado como entrada del análisis.
class TSeg {
  TSeg(this.startMs, this.endMs, this.text, [this.speaker = '']);
  final int startMs;
  final int endMs;
  final String text;
  final String speaker;
}

String _ts(int ms) => formatMs(ms);

int? parseTimestamp(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  final s = v.toString().replaceAll(RegExp(r'[\[\]\s]'), '');
  final parts = s.split(':').map(int.tryParse).toList();
  if (parts.isEmpty || parts.any((e) => e == null)) return null;
  var sec = 0;
  for (final p in parts) {
    sec = sec * 60 + p!;
  }
  return sec * 1000;
}

String transcriptToText(List<TSeg> segs, {Set<int> markedMs = const {}}) {
  final sb = StringBuffer();
  for (final s in segs) {
    final mark = markedMs.any((m) => m >= s.startMs - 5000 && m <= s.endMs + 5000)
        ? ' ★'
        : '';
    final who = s.speaker.isEmpty ? '' : '${s.speaker}: ';
    sb.writeln('[${_ts(s.startMs)}]$mark $who${s.text}');
  }
  return sb.toString();
}

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Comprueba cada elemento contra la transcripción: si la cita aparece cerca
/// de la marca de tiempo indicada se marca como verificado y se corrige la
/// marca de tiempo al segmento real. Esto reduce el riesgo de información
/// inventada: los elementos no verificados se señalan para revisión manual.
void groundAnalysis(MeetingAnalysis a, List<TSeg> segs) {
  if (segs.isEmpty) return;
  final norms = segs.map((s) => _norm(s.text)).toList();

  int? findQuote(String quote, int? nearMs) {
    final q = _norm(quote);
    if (q.length < 6) return null;
    final qWords = q.split(' ');
    int? best;
    var bestScore = 0.0;
    for (var i = 0; i < segs.length; i++) {
      // Ventana de dos segmentos para citas que cruzan el límite.
      final hay = i + 1 < segs.length ? '${norms[i]} ${norms[i + 1]}' : norms[i];
      double score;
      if (hay.contains(q)) {
        score = 1.0;
      } else {
        final hayWords = hay.split(' ').toSet();
        final hit = qWords.where(hayWords.contains).length;
        score = hit / qWords.length;
      }
      if (nearMs != null) {
        final dist = (segs[i].startMs - nearMs).abs();
        if (dist > 90000) score -= 0.1;
      }
      if (score > bestScore) {
        bestScore = score;
        best = i;
      }
    }
    return bestScore >= 0.75 ? best : null;
  }

  void check(RefItem it) {
    final idx = findQuote(it.quote.isNotEmpty ? it.quote : it.text, it.timestampMs);
    if (idx != null) {
      it.verified = true;
      it.timestampMs = segs[idx].startMs;
      if (it.quote.isEmpty) it.quote = segs[idx].text;
    } else {
      it.verified = false;
      if (it.timestampMs != null) {
        // Ajustar a un segmento existente si la marca es válida.
        final near = segs.lastWhere((s) => s.startMs <= it.timestampMs!,
            orElse: () => segs.first);
        it.timestampMs = near.startMs;
      }
    }
  }

  for (final k in MeetingAnalysis.listKeys) {
    a.list(k).forEach(check);
  }
  for (final e in a.extras) {
    e.items.where((i) => i.quote.isNotEmpty).forEach(check);
  }
}

// ---------------------------------------------------------------------------
// Analizador extractivo (sin modelo de lenguaje, totalmente local).
// Solo copia frases literales de la transcripción: nunca redacta contenido.
// ---------------------------------------------------------------------------

class _Rule {
  _Rule(this.key, String pattern)
      : re = RegExp(pattern, caseSensitive: false, unicode: true);
  final String key;
  final RegExp re;
}

final _rules = [
  _Rule('decisions',
      r'\b(decidimos|hemos decidido|se decidió|se decide|queda aprobad[oa]|se aprueba|aprobamos|we decided|we have decided|decision is|approved|we will go with)\b'),
  _Rule('agreements',
      r'\b(acordamos|estamos de acuerdo|quedamos en|se acordó|acuerdo|we agreed|agreed|we are aligned|deal)\b'),
  _Rule('tasks',
      r'\b(se encarga|me encargo|te encargas|va a (enviar|preparar|revisar|hacer|llamar|mandar)|vas a|tienes que|tiene que|hay que|debe(mos|n)? (enviar|preparar|revisar|entregar)|pendiente|will (send|prepare|review|do|call|follow up)|action item|needs to|has to|to do)\b'),
  _Rule('proposals',
      r'\b(propongo|propuesta|sugiero|podríamos|qué tal si|deberíamos|i propose|i suggest|we could|how about|proposal)\b'),
  _Rule('problems',
      r'\b(problema|riesgo|retraso|bloqueo|error|falla|no funciona|issue|problem|risk|delay|blocker|bug)\b'),
  _Rule('nextSteps',
      r'\b(próximo paso|siguiente paso|la próxima semana|próxima reunión|a continuación|next step|next week|next meeting|follow[- ]up)\b'),
];

final _dateRe = RegExp(
    r'\b(lunes|martes|miércoles|jueves|viernes|sábado|domingo|mañana|pasado mañana|la próxima semana|el próximo mes|fin de mes|\d{1,2} de (enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|setiembre|octubre|noviembre|diciembre)|(primero|uno|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuno|veintidós|veintitrés|veinticuatro|veinticinco|veintiséis|veintisiete|veintiocho|veintinueve|treinta|treinta y uno) de (enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)|\d{1,2}/\d{1,2}(/\d{2,4})?|monday|tuesday|wednesday|thursday|friday|saturday|sunday|tomorrow|next week|next month|end of (the )?month|(january|february|march|april|may|june|july|august|september|october|november|december) \d{1,2})\b',
    caseSensitive: false,
    unicode: true);

final _ownerRe = RegExp(
    r'\b([A-ZÁÉÍÓÚÑ][a-záéíóúñ]+)\s+(se encarga|va a|will|tiene que|has to|needs to)',
    unicode: true);

List<String> _sentences(String text) => text
    .split(RegExp(r'(?<=[\.\?\!¿¡])\s+'))
    .map((s) => s.trim())
    .where((s) => s.length > 3)
    .toList();

MeetingAnalysis extractiveAnalysis(List<TSeg> segs,
    {Set<int> markedMs = const {}, String language = 'es'}) {
  final a = MeetingAnalysis(generator: 'extractive', language: language);
  final seen = <String>{};
  for (final s in segs) {
    for (final sent in _sentences(s.text)) {
      final key = _norm(sent);
      if (seen.contains(key)) continue;
      var used = false;
      for (final r in _rules) {
        if (r.re.hasMatch(sent)) {
          final it = RefItem(
              text: sent, quote: sent, timestampMs: s.startMs, verified: true);
          if (r.key == 'tasks') {
            it.owner = _ownerRe.firstMatch(sent)?.group(1) ?? '';
            it.due = _dateRe.firstMatch(sent)?.group(0) ?? '';
          }
          a.list(r.key).add(it);
          used = true;
          break;
        }
      }
      if (sent.trim().endsWith('?') && sent.length > 12) {
        a.openQuestions.add(RefItem(
            text: sent, quote: sent, timestampMs: s.startMs, verified: true));
        used = true;
      }
      final d = _dateRe.firstMatch(sent);
      if (d != null) {
        a.dates.add(RefItem(
            text: d.group(0)!,
            quote: sent,
            timestampMs: s.startMs,
            verified: true));
      }
      if (used) seen.add(key);
    }
    // Momentos marcados manualmente -> puntos importantes.
    if (markedMs.any((m) => m >= s.startMs - 5000 && m <= s.endMs + 5000)) {
      a.keyPoints.add(RefItem(
          text: s.text, quote: s.text, timestampMs: s.startMs, verified: true));
    }
  }
  // Resumen extractivo: frases más representativas por frecuencia de
  // palabras (sin redactar texto nuevo).
  a.executiveSummary = _extractiveSummary(segs, 4);
  return a;
}

const _stop = {
  'de', 'la', 'que', 'el', 'en', 'y', 'a', 'los', 'del', 'se', 'las', 'por',
  'un', 'para', 'con', 'no', 'una', 'su', 'al', 'lo', 'como', 'más', 'pero',
  'sus', 'le', 'ya', 'o', 'este', 'sí', 'porque', 'esta', 'entre', 'cuando',
  'muy', 'sin', 'sobre', 'también', 'me', 'hasta', 'hay', 'donde', 'quien',
  'desde', 'todo', 'nos', 'durante', 'todos', 'uno', 'les', 'ni', 'contra',
  'otros', 'ese', 'eso', 'ante', 'ellos', 'e', 'esto', 'mí', 'antes', 'algunos',
  'qué', 'unos', 'yo', 'otro', 'otras', 'otra', 'él', 'tanto', 'esa', 'estos',
  'mucho', 'quienes', 'nada', 'muchos', 'cual', 'poco', 'ella', 'estar', 'es',
  'son', 'fue', 'ser', 'va', 'vamos', 'bueno', 'pues', 'entonces', 'ok',
  'the', 'and', 'to', 'of', 'in', 'is', 'it', 'that', 'we', 'i', 'you',
  'for', 'on', 'this', 'be', 'with', 'so', 'are', 'have', 'will', 'just',
};

String _extractiveSummary(List<TSeg> segs, int n) {
  final sents = <(String, int)>[];
  for (final s in segs) {
    for (final x in _sentences(s.text)) {
      if (x.split(' ').length >= 6) sents.add((x, s.startMs));
    }
  }
  if (sents.isEmpty) return '';
  final freq = <String, int>{};
  for (final (s, _) in sents) {
    for (final w in _norm(s).split(' ')) {
      if (w.length > 3 && !_stop.contains(w)) freq[w] = (freq[w] ?? 0) + 1;
    }
  }
  final scored = <(double, int)>[];
  for (var i = 0; i < sents.length; i++) {
    final words = _norm(sents[i].$1).split(' ');
    final score = words.fold<int>(0, (a, w) => a + (freq[w] ?? 0)) /
        math.max(6, words.length);
    scored.add((score, i));
  }
  scored.sort((a, b) => b.$1.compareTo(a.$1));
  final pick = scored.take(n).map((e) => e.$2).toList()..sort();
  return pick.map((i) => sents[i].$1).join(' ');
}

// ---------------------------------------------------------------------------
// Analizador con modelo de lenguaje (local u opcionalmente en la nube).
// ---------------------------------------------------------------------------

class MeetingContext {
  MeetingContext({
    this.title = '',
    this.objective = '',
    this.participants = const [],
    this.mode = 'business',
    this.customInstructions = '',
    this.date,
  });
  final String title;
  final String objective;
  final List<String> participants;
  final String mode;
  final String customInstructions;
  final DateTime? date;
}

const modeGuidance = {
  'business':
      'Business meeting: focus on decisions, agreements, responsibilities, deadlines and an action plan.',
  'project':
      'Project meeting: focus on requirements, problems, proposals, pending features and development tasks.',
  'academic':
      'Academic class: build organized study notes. In "extras" include sections "Conceptos clave", "Definiciones", "Glosario", "Preguntas de estudio" and "Tarjetas de memorización" (each item text as "Pregunta — Respuesta").',
  'conference':
      'Conference/talk: structured report with main topics, highlights and conclusions.',
  'interview':
      'Interview: organize questions, answers and notable statements. In "extras" include a section "Preguntas y respuestas".',
  'brainstorm':
      'Brainstorming: classify ideas, identify relations between them and propose next steps. In "extras" include a section per idea category.',
  'personal':
      'Personal voice notes: turn the dictated thoughts into clear, organized notes.',
  'custom': 'Follow the custom instructions.',
};

const _itemSchema =
    '{"text": string, "t": "mm:ss" (timestamp of the transcript line it comes from), "quote": string (exact short quote copied from that line)}';

String _systemPrompt(String lang) => '''
You are Notelia, an assistant that analyzes meeting transcripts.
STRICT RULES:
- Use ONLY information present in the transcript. Never invent names, dates, numbers, owners or decisions.
- If an owner, date or participant is not clearly stated, write "${lang == 'en' ? 'Not specified' : 'No especificado'}".
- Distinguish proposals (suggested, not yet approved) from decisions (explicitly approved or confirmed).
- Every item must reference the transcript line it comes from with "t" (the [mm:ss] timestamp) and a short exact "quote".
- Lines marked with ★ were marked as important by the user: give them extra attention.
- Write all text in ${lang == 'en' ? 'English' : 'Spanish'}.
- Answer with a single valid JSON object and nothing else.''';

String _chunkPrompt(MeetingContext ctx, String transcript, int part, int parts) =>
    '''
Meeting: ${ctx.title}
${ctx.objective.isNotEmpty ? 'Stated objective: ${ctx.objective}\n' : ''}${ctx.participants.isNotEmpty ? 'Participants: ${ctx.participants.join(', ')}\n' : ''}Mode: ${modeGuidance[ctx.mode] ?? modeGuidance['business']}
${ctx.customInstructions.isNotEmpty ? 'Custom instructions: ${ctx.customInstructions}\n' : ''}
This is part $part of $parts of the transcript. Extract the following lists from THIS part.
Return JSON with these keys (use [] when nothing applies):
{
 "keyPoints": [ITEM], "decisions": [ITEM], "agreements": [ITEM], "proposals": [ITEM],
 "problems": [ITEM], "solutions": [ITEM], "commitments": [ITEM + "owner", "due"],
 "tasks": [ITEM + "owner": string, "due": string, "priority": "alta|media|baja"],
 "openQuestions": [ITEM], "nextSteps": [ITEM], "dates": [ITEM],
 "topics": [{"title": string, "summary": string, "t": "mm:ss"}],
 "extras": [{"title": string, "items": [ITEM]}],
 "partSummary": string
}
ITEM = $_itemSchema

TRANSCRIPT:
$transcript''';

String _reducePrompt(MeetingContext ctx, String material) => '''
Meeting: ${ctx.title}
${ctx.objective.isNotEmpty ? 'Stated objective: ${ctx.objective}\n' : ''}Mode: ${modeGuidance[ctx.mode] ?? modeGuidance['business']}
${ctx.customInstructions.isNotEmpty ? 'Custom instructions: ${ctx.customInstructions}\n' : ''}
Below are the partial summaries and extracted items of the whole meeting.
Using ONLY this material, return JSON:
{
 "title": string (short suggested title),
 "objective": string (purpose of the meeting; "No especificado" if unclear),
 "executiveSummary": string (3-5 sentences),
 "detailedSummary": string (several paragraphs, separated by \\n\\n),
 "conclusions": string
}

MATERIAL:
$material''';

List<String> _chunkTranscript(List<TSeg> segs, Set<int> marked, int maxChars) {
  final chunks = <String>[];
  var cur = <TSeg>[];
  var len = 0;
  for (final s in segs) {
    final l = s.text.length + 16 + s.speaker.length;
    if (len + l > maxChars && cur.isNotEmpty) {
      chunks.add(transcriptToText(cur, markedMs: marked));
      cur = [];
      len = 0;
    }
    cur.add(s);
    len += l;
  }
  if (cur.isNotEmpty) chunks.add(transcriptToText(cur, markedMs: marked));
  return chunks;
}

RefItem _itemFrom(dynamic j) {
  final it = RefItem.fromJson(j);
  if (j is Map) it.timestampMs = parseTimestamp(j['t'] ?? j['timestamp']);
  return it;
}

Future<MeetingAnalysis> llmAnalysis(
  LlmClient client,
  List<TSeg> segs, {
  required MeetingContext ctx,
  Set<int> markedMs = const {},
  String language = 'es',
  int maxChunkChars = 18000,
  void Function(double fraction, String stage)? onProgress,
}) async {
  final chunks = _chunkTranscript(segs, markedMs, maxChunkChars);
  final a = MeetingAnalysis(
      generator: 'llm:${client.info.id}/${client.model}', language: language);
  final partSummaries = <String>[];
  final sys = _systemPrompt(language);
  for (var i = 0; i < chunks.length; i++) {
    onProgress?.call(i / (chunks.length + 1), 'part');
    final raw = await client.complete(
        system: sys,
        user: _chunkPrompt(ctx, chunks[i], i + 1, chunks.length),
        json: true);
    final j = parseJsonObject(raw);
    for (final k in MeetingAnalysis.listKeys) {
      final l = j[k];
      if (l is List) a.list(k).addAll(l.map(_itemFrom));
    }
    for (final t in (j['topics'] as List?) ?? const []) {
      if (t is Map) {
        a.topics.add(Topic(
            title: (t['title'] ?? '').toString(),
            summary: (t['summary'] ?? '').toString(),
            timestampMs: parseTimestamp(t['t'])));
      }
    }
    for (final e in (j['extras'] as List?) ?? const []) {
      if (e is! Map) continue;
      final title = (e['title'] ?? '').toString();
      final items = ((e['items'] as List?) ?? []).map(_itemFrom).toList();
      final existing = a.extras.where((x) => x.title == title).firstOrNull;
      if (existing != null) {
        existing.items.addAll(items);
      } else {
        a.extras.add(ExtraSection(title, items));
      }
    }
    final ps = (j['partSummary'] ?? '').toString();
    if (ps.isNotEmpty) partSummaries.add(ps);
  }
  // Fusión final: títulos y resúmenes a partir del material extraído.
  onProgress?.call(chunks.length / (chunks.length + 1), 'reduce');
  final material = StringBuffer()
    ..writeln('PART SUMMARIES:')
    ..writeln(partSummaries.join('\n'))
    ..writeln('\nTOPICS: ${a.topics.map((t) => t.title).join('; ')}')
    ..writeln('DECISIONS: ${a.decisions.map((e) => e.text).join('; ')}')
    ..writeln('AGREEMENTS: ${a.agreements.map((e) => e.text).join('; ')}')
    ..writeln('TASKS: ${a.tasks.map((e) => '${e.text} (${e.owner}, ${e.due})').join('; ')}')
    ..writeln('OPEN QUESTIONS: ${a.openQuestions.map((e) => e.text).join('; ')}');
  if (chunks.length == 1) {
    material.writeln('\nFULL TRANSCRIPT:\n${chunks.first}');
  }
  final raw = await client.complete(
      system: sys, user: _reducePrompt(ctx, material.toString()), json: true);
  final j = parseJsonObject(raw);
  a.title = (j['title'] ?? '').toString();
  a.objective = (j['objective'] ?? '').toString();
  a.executiveSummary = (j['executiveSummary'] ?? '').toString();
  a.detailedSummary = (j['detailedSummary'] ?? '').toString();
  a.conclusions = (j['conclusions'] ?? '').toString();
  if (ctx.objective.trim().isNotEmpty) a.objective = ctx.objective.trim();
  groundAnalysis(a, segs);
  _dedupe(a);
  onProgress?.call(1, 'done');
  return a;
}

void _dedupe(MeetingAnalysis a) {
  for (final k in MeetingAnalysis.listKeys) {
    final seen = <String>{};
    a.list(k).retainWhere((e) => e.text.trim().isNotEmpty && seen.add(_norm(e.text)));
  }
}
