import 'dart:math' as math;

/// Fragmento recuperable (ventana de transcripción, nota o resumen).
class Passage {
  Passage({
    required this.sourceId,
    required this.sourceTitle,
    required this.kind,
    required this.text,
    this.startMs,
  });
  final String sourceId;
  final String sourceTitle;

  /// 'transcript' | 'note' | 'summary'
  final String kind;
  final String text;
  final int? startMs;
  double score = 0;
}

const _stop = {
  // es
  'el', 'la', 'los', 'las', 'un', 'una', 'unos', 'unas', 'de', 'del', 'al',
  'y', 'o', 'u', 'e', 'en', 'que', 'qué', 'con', 'por', 'para', 'se', 'su',
  'sus', 'es', 'son', 'fue', 'lo', 'le', 'les', 'me', 'mi', 'nos', 'como',
  'cómo', 'más', 'pero', 'si', 'sí', 'no', 'ya', 'este', 'esta', 'esto',
  'ese', 'esa', 'eso', 'cual', 'cuál', 'cuales', 'quien', 'quién', 'donde',
  'dónde', 'cuando', 'cuándo', 'hay', 'ha', 'han', 'muy', 'sobre', 'entre',
  // en
  'the', 'a', 'an', 'of', 'to', 'and', 'or', 'in', 'on', 'for', 'with', 'is',
  'are', 'was', 'were', 'be', 'it', 'this', 'that', 'what', 'who', 'when',
  'where', 'how', 'which', 'did', 'do', 'does', 'we', 'they', 'i', 'you',
};

String _fold(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[áàä]'), 'a')
    .replaceAll(RegExp('[éèë]'), 'e')
    .replaceAll(RegExp('[íìï]'), 'i')
    .replaceAll(RegExp('[óòö]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u');

List<String> tokenize(String s) => _fold(s)
    .split(RegExp(r'[^a-z0-9ñ]+'))
    .where((t) => t.length > 1 && !_stop.contains(t))
    // Raíz muy simple para emparejar plurales y conjugaciones cercanas.
    .map((t) => t.length > 5 ? t.substring(0, t.length - 1) : t)
    .toList();

/// Ranking BM25 sobre los fragmentos. Todo se calcula en el dispositivo.
List<Passage> rankPassages(List<Passage> passages, String query, {int top = 8}) {
  final q = tokenize(query).toSet();
  if (q.isEmpty || passages.isEmpty) return [];
  final docs = [for (final p in passages) tokenize(p.text)];
  final avgLen = docs.fold<int>(0, (a, d) => a + d.length) / docs.length;
  final df = <String, int>{};
  for (final d in docs) {
    for (final t in d.toSet()) {
      if (q.contains(t)) df[t] = (df[t] ?? 0) + 1;
    }
  }
  const k1 = 1.4, b = 0.75;
  final n = docs.length;
  for (var i = 0; i < passages.length; i++) {
    final d = docs[i];
    final tf = <String, int>{};
    for (final t in d) {
      if (q.contains(t)) tf[t] = (tf[t] ?? 0) + 1;
    }
    var score = 0.0;
    tf.forEach((t, f) {
      final idf = math.log(1 + (n - df[t]! + 0.5) / (df[t]! + 0.5));
      score += idf * (f * (k1 + 1)) / (f + k1 * (1 - b + b * d.length / math.max(1, avgLen)));
    });
    // Los resúmenes y notas condensan información: ligera prioridad.
    if (passages[i].kind != 'transcript') score *= 1.15;
    passages[i].score = score;
  }
  final ranked = passages.where((p) => p.score > 0).toList()
    ..sort((a, b) => b.score.compareTo(a.score));
  return ranked.take(top).toList();
}

/// Agrupa segmentos consecutivos en ventanas de ~[maxChars] caracteres.
List<Passage> windowSegments(
  String meetingId,
  String title,
  List<({int startMs, String speaker, String text})> segs, {
  int maxChars = 700,
}) {
  final out = <Passage>[];
  var buf = StringBuffer();
  int? start;
  for (final s in segs) {
    start ??= s.startMs;
    buf.write(s.speaker.isEmpty ? '' : '${s.speaker}: ');
    buf.writeln(s.text);
    if (buf.length >= maxChars) {
      out.add(Passage(
          sourceId: meetingId,
          sourceTitle: title,
          kind: 'transcript',
          text: buf.toString().trim(),
          startMs: start));
      buf = StringBuffer();
      start = null;
    }
  }
  if (buf.isNotEmpty) {
    out.add(Passage(
        sourceId: meetingId,
        sourceTitle: title,
        kind: 'transcript',
        text: buf.toString().trim(),
        startMs: start));
  }
  return out;
}
