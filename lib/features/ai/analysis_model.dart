import 'dart:convert';

/// Elemento con referencia a la transcripción original.
class RefItem {
  RefItem({
    required this.text,
    this.timestampMs,
    this.quote = '',
    this.verified = false,
    this.owner = '',
    this.due = '',
    this.priority = '',
  });

  String text;
  int? timestampMs;
  String quote;

  /// true si la cita se encontró en la transcripción.
  bool verified;

  /// Solo para tareas/compromisos.
  String owner;
  String due;
  String priority;

  Map<String, dynamic> toJson() => {
        'text': text,
        if (timestampMs != null) 'timestampMs': timestampMs,
        if (quote.isNotEmpty) 'quote': quote,
        'verified': verified,
        if (owner.isNotEmpty) 'owner': owner,
        if (due.isNotEmpty) 'due': due,
        if (priority.isNotEmpty) 'priority': priority,
      };

  factory RefItem.fromJson(dynamic j) {
    if (j is String) return RefItem(text: j);
    final m = j as Map<String, dynamic>;
    return RefItem(
      text: (m['text'] ?? m['title'] ?? '').toString(),
      timestampMs: (m['timestampMs'] as num?)?.toInt(),
      quote: (m['quote'] ?? '').toString(),
      verified: m['verified'] == true,
      owner: (m['owner'] ?? m['assignee'] ?? '').toString(),
      due: (m['due'] ?? '').toString(),
      priority: (m['priority'] ?? '').toString(),
    );
  }
}

class Topic {
  Topic({required this.title, this.summary = '', this.timestampMs});
  String title;
  String summary;
  int? timestampMs;
  Map<String, dynamic> toJson() => {
        'title': title,
        'summary': summary,
        if (timestampMs != null) 'timestampMs': timestampMs,
      };
  factory Topic.fromJson(dynamic j) {
    final m = j as Map<String, dynamic>;
    return Topic(
        title: (m['title'] ?? '').toString(),
        summary: (m['summary'] ?? '').toString(),
        timestampMs: (m['timestampMs'] as num?)?.toInt());
  }
}

/// Sección adicional según el modo (glosario, tarjetas, ideas...).
class ExtraSection {
  ExtraSection(this.title, this.items);
  String title;
  List<RefItem> items;
  Map<String, dynamic> toJson() =>
      {'title': title, 'items': items.map((e) => e.toJson()).toList()};
  factory ExtraSection.fromJson(dynamic j) => ExtraSection(
      (j['title'] ?? '').toString(),
      ((j['items'] as List?) ?? []).map(RefItem.fromJson).toList());
}

/// Resultado estructurado del análisis de una reunión. Es la fuente única de
/// datos para la vista, los documentos PDF/DOCX/MD y las tareas.
class MeetingAnalysis {
  MeetingAnalysis({
    this.title = '',
    this.objective = '',
    this.executiveSummary = '',
    this.detailedSummary = '',
    List<Topic>? topics,
    List<RefItem>? keyPoints,
    List<RefItem>? decisions,
    List<RefItem>? agreements,
    List<RefItem>? proposals,
    List<RefItem>? problems,
    List<RefItem>? solutions,
    List<RefItem>? commitments,
    List<RefItem>? tasks,
    List<RefItem>? openQuestions,
    List<RefItem>? nextSteps,
    List<RefItem>? dates,
    List<ExtraSection>? extras,
    this.conclusions = '',
    this.generator = 'extractive',
    this.language = 'es',
  })  : topics = topics ?? [],
        keyPoints = keyPoints ?? [],
        decisions = decisions ?? [],
        agreements = agreements ?? [],
        proposals = proposals ?? [],
        problems = problems ?? [],
        solutions = solutions ?? [],
        commitments = commitments ?? [],
        tasks = tasks ?? [],
        openQuestions = openQuestions ?? [],
        nextSteps = nextSteps ?? [],
        dates = dates ?? [],
        extras = extras ?? [];

  String title;
  String objective;
  String executiveSummary;
  String detailedSummary;
  List<Topic> topics;
  List<RefItem> keyPoints;
  List<RefItem> decisions;
  List<RefItem> agreements;
  List<RefItem> proposals;
  List<RefItem> problems;
  List<RefItem> solutions;
  List<RefItem> commitments;
  List<RefItem> tasks;
  List<RefItem> openQuestions;
  List<RefItem> nextSteps;
  List<RefItem> dates;
  List<ExtraSection> extras;
  String conclusions;

  /// "extractive" (reglas locales) o `llm:proveedor/modelo`.
  String generator;
  String language;

  static const listKeys = [
    'keyPoints',
    'decisions',
    'agreements',
    'proposals',
    'problems',
    'solutions',
    'commitments',
    'tasks',
    'openQuestions',
    'nextSteps',
    'dates',
  ];

  List<RefItem> list(String key) => switch (key) {
        'keyPoints' => keyPoints,
        'decisions' => decisions,
        'agreements' => agreements,
        'proposals' => proposals,
        'problems' => problems,
        'solutions' => solutions,
        'commitments' => commitments,
        'tasks' => tasks,
        'openQuestions' => openQuestions,
        'nextSteps' => nextSteps,
        'dates' => dates,
        _ => [],
      };

  Map<String, dynamic> toJson() => {
        'title': title,
        'objective': objective,
        'executiveSummary': executiveSummary,
        'detailedSummary': detailedSummary,
        'topics': topics.map((e) => e.toJson()).toList(),
        for (final k in listKeys) k: list(k).map((e) => e.toJson()).toList(),
        'extras': extras.map((e) => e.toJson()).toList(),
        'conclusions': conclusions,
        'generator': generator,
        'language': language,
      };

  String encode() => jsonEncode(toJson());

  factory MeetingAnalysis.fromJson(Map<String, dynamic> j) {
    List<RefItem> l(String k) =>
        ((j[k] as List?) ?? []).map(RefItem.fromJson).toList();
    return MeetingAnalysis(
      title: (j['title'] ?? '').toString(),
      objective: (j['objective'] ?? '').toString(),
      executiveSummary: (j['executiveSummary'] ?? '').toString(),
      detailedSummary: (j['detailedSummary'] ?? '').toString(),
      topics: ((j['topics'] as List?) ?? []).map(Topic.fromJson).toList(),
      keyPoints: l('keyPoints'),
      decisions: l('decisions'),
      agreements: l('agreements'),
      proposals: l('proposals'),
      problems: l('problems'),
      solutions: l('solutions'),
      commitments: l('commitments'),
      tasks: l('tasks'),
      openQuestions: l('openQuestions'),
      nextSteps: l('nextSteps'),
      dates: l('dates'),
      extras:
          ((j['extras'] as List?) ?? []).map(ExtraSection.fromJson).toList(),
      conclusions: (j['conclusions'] ?? '').toString(),
      generator: (j['generator'] ?? 'extractive').toString(),
      language: (j['language'] ?? 'es').toString(),
    );
  }

  static MeetingAnalysis decode(String s) =>
      MeetingAnalysis.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
