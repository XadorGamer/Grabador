import 'dart:typed_data';

import '../../core/format.dart';
import '../ai/analysis_model.dart';

/// Bloques de contenido independientes del formato. PDF, DOCX, Markdown y
/// TXT se generan a partir de la misma lista de bloques.
sealed class DocBlock {}

class HeadingBlock extends DocBlock {
  HeadingBlock(this.text, [this.level = 1]);
  final String text;
  final int level;
}

class ParagraphBlock extends DocBlock {
  ParagraphBlock(this.text, {this.italic = false, this.muted = false});
  final String text;
  final bool italic;
  final bool muted;
}

class BulletItem {
  BulletItem(this.text, {this.timestamp, this.note, this.flag = false});
  final String text;
  final String? timestamp;

  /// Texto secundario (p. ej. la cita original).
  final String? note;

  /// Requiere revisión manual (no verificado en la transcripción).
  final bool flag;
}

class BulletsBlock extends DocBlock {
  BulletsBlock(this.items, {this.numbered = false});
  final List<BulletItem> items;
  final bool numbered;
}

class TableBlock extends DocBlock {
  TableBlock(this.headers, this.rows, {this.columnFlex});
  final List<String> headers;
  final List<List<String>> rows;
  final List<double>? columnFlex;
}

class KeyValueBlock extends DocBlock {
  KeyValueBlock(this.rows);
  final List<(String, String)> rows;
}

class TranscriptLine {
  TranscriptLine(this.timestamp, this.speaker, this.text);
  final String timestamp;
  final String speaker;
  final String text;
}

class TranscriptBlock extends DocBlock {
  TranscriptBlock(this.lines, {this.showTimestamps = true});
  final List<TranscriptLine> lines;
  final bool showTimestamps;
}

class SignaturesBlock extends DocBlock {
  SignaturesBlock(this.roles);

  /// (rol, nombre o vacío). Nunca se generan firmas: solo líneas en blanco.
  final List<(String, String)> roles;
}

class PageBreakBlock extends DocBlock {}

class DocStyle {
  const DocStyle({
    this.color = 0xFF7C3AED,
    this.pageSize = 'a4',
    this.serif = false,
    this.pageNumbers = true,
    this.headerText = '',
    this.footerText = '',
  });
  final int color;
  final String pageSize;
  final bool serif;
  final bool pageNumbers;
  final String headerText;
  final String footerText;
}

class DocModel {
  DocModel({
    required this.title,
    this.subtitle = '',
    this.orgName = '',
    this.logo,
    required this.blocks,
    this.style = const DocStyle(),
    this.language = 'es',
    this.createdAt,
  });
  final String title;
  final String subtitle;
  final String orgName;
  final Uint8List? logo;
  final List<DocBlock> blocks;
  final DocStyle style;
  final String language;
  final DateTime? createdAt;
}

// ---------------------------------------------------------------------------
// Tipos de documento y secciones
// ---------------------------------------------------------------------------

enum DocType {
  minutes,
  executiveSummary,
  detailedReport,
  transcript,
  agreements,
  actionPlan,
  followUp,
  academicNotes,
  requirements,
  custom,
}

const allSections = [
  'meta',
  'participants',
  'objective',
  'executiveSummary',
  'detailedSummary',
  'topics',
  'keyPoints',
  'decisions',
  'agreements',
  'proposals',
  'problems',
  'solutions',
  'commitments',
  'actionPlan',
  'openQuestions',
  'nextSteps',
  'dates',
  'extras',
  'conclusions',
  'notes',
  'markers',
  'transcript',
  'signatures',
];

Set<String> defaultSections(DocType t) => switch (t) {
      DocType.minutes => {
          'meta', 'participants', 'objective', 'executiveSummary', 'topics',
          'keyPoints', 'decisions', 'agreements', 'commitments', 'actionPlan',
          'openQuestions', 'nextSteps', 'conclusions', 'signatures',
        },
      DocType.executiveSummary => {
          'meta', 'objective', 'executiveSummary', 'decisions', 'actionPlan',
          'nextSteps',
        },
      DocType.detailedReport => {
          'meta', 'participants', 'objective', 'executiveSummary',
          'detailedSummary', 'topics', 'keyPoints', 'decisions', 'agreements',
          'proposals', 'problems', 'solutions', 'commitments', 'actionPlan',
          'openQuestions', 'nextSteps', 'dates', 'extras', 'conclusions',
          'markers',
        },
      DocType.transcript => {'meta', 'participants', 'transcript'},
      DocType.agreements => {
          'meta', 'participants', 'decisions', 'agreements', 'commitments',
          'actionPlan', 'signatures',
        },
      DocType.actionPlan => {'meta', 'objective', 'actionPlan', 'nextSteps'},
      DocType.followUp => {
          'meta', 'executiveSummary', 'actionPlan', 'openQuestions',
          'nextSteps',
        },
      DocType.academicNotes => {
          'meta', 'executiveSummary', 'detailedSummary', 'topics', 'keyPoints',
          'extras', 'openQuestions', 'notes',
        },
      DocType.requirements => {
          'meta', 'participants', 'objective', 'topics', 'proposals',
          'problems', 'solutions', 'decisions', 'actionPlan', 'openQuestions',
        },
      DocType.custom => {
          'meta', 'executiveSummary', 'keyPoints', 'decisions', 'actionPlan',
        },
    };

/// Textos de los documentos en el idioma del documento.
class DocStrings {
  DocStrings(this.lang);
  final String lang;
  bool get en => lang == 'en';

  String type(DocType t) => switch (t) {
        DocType.minutes => en ? 'Meeting minutes' : 'Acta de reunión',
        DocType.executiveSummary => en ? 'Executive summary' : 'Resumen ejecutivo',
        DocType.detailedReport => en ? 'Detailed meeting report' : 'Informe detallado de reunión',
        DocType.transcript => en ? 'Full transcript' : 'Transcripción completa',
        DocType.agreements => en ? 'Agreements and commitments' : 'Acuerdos y compromisos',
        DocType.actionPlan => en ? 'Action plan' : 'Plan de acción',
        DocType.followUp => en ? 'Follow-up report' : 'Informe de seguimiento',
        DocType.academicNotes => en ? 'Study notes' : 'Apuntes académicos',
        DocType.requirements => en ? 'Project requirements' : 'Documento de requisitos',
        DocType.custom => en ? 'Custom document' : 'Documento personalizado',
      };

  String fileStem(DocType t) => switch (t) {
        DocType.minutes => en ? 'Meeting_Minutes' : 'Acta_Reunion',
        DocType.executiveSummary => en ? 'Executive_Summary' : 'Resumen_Ejecutivo',
        DocType.detailedReport => en ? 'Meeting_Report' : 'Informe_Reunion',
        DocType.transcript => en ? 'Transcript' : 'Transcripcion',
        DocType.agreements => en ? 'Agreements' : 'Acuerdos_Compromisos',
        DocType.actionPlan => en ? 'Action_Plan' : 'Plan_Accion',
        DocType.followUp => en ? 'Follow_Up' : 'Informe_Seguimiento',
        DocType.academicNotes => en ? 'Study_Notes' : 'Apuntes',
        DocType.requirements => en ? 'Requirements' : 'Requisitos',
        DocType.custom => 'Documento',
      };

  String section(String s) => switch (s) {
        'meta' => en ? 'Meeting details' : 'Datos de la reunión',
        'participants' => en ? 'Participants' : 'Participantes',
        'objective' => en ? 'Meeting objective' : 'Objetivo de la reunión',
        'executiveSummary' => en ? 'Executive summary' : 'Resumen ejecutivo',
        'detailedSummary' => en ? 'Detailed summary' : 'Resumen detallado',
        'topics' => en ? 'Topics discussed' : 'Temas tratados',
        'keyPoints' => en ? 'Key points' : 'Puntos importantes',
        'decisions' => en ? 'Decisions' : 'Decisiones tomadas',
        'agreements' => en ? 'Agreements' : 'Acuerdos alcanzados',
        'proposals' => en ? 'Proposals (not approved)' : 'Propuestas (no aprobadas)',
        'problems' => en ? 'Problems identified' : 'Problemas identificados',
        'solutions' => en ? 'Proposed solutions' : 'Soluciones planteadas',
        'commitments' => en ? 'Commitments' : 'Compromisos',
        'actionPlan' => en ? 'Action plan' : 'Plan de acción',
        'openQuestions' => en ? 'Pending issues and open questions' : 'Asuntos pendientes y preguntas sin responder',
        'nextSteps' => en ? 'Next steps' : 'Próximos pasos',
        'dates' => en ? 'Dates mentioned' : 'Fechas mencionadas',
        'extras' => en ? 'Additional content' : 'Contenido adicional',
        'conclusions' => en ? 'Conclusions' : 'Conclusiones',
        'notes' => en ? 'Manual notes' : 'Notas manuales',
        'markers' => en ? 'Marked moments' : 'Momentos marcados',
        'transcript' => en ? 'Annex: full transcript' : 'Anexo: transcripción completa',
        'signatures' => en ? 'Signatures' : 'Firmas',
        _ => s,
      };

  String get notSpecified => en ? 'Not specified' : 'No especificado';
  String get needsReview => en ? 'Review: not found verbatim in transcript' : 'Revisar: no se encontró literalmente en la transcripción';
  String get none => en ? 'None recorded.' : 'No se registraron elementos.';
  String get date => en ? 'Date' : 'Fecha';
  String get start => en ? 'Start time' : 'Hora de inicio';
  String get end => en ? 'End time' : 'Hora de finalización';
  String get duration => en ? 'Duration' : 'Duración';
  String get place => en ? 'Location / platform' : 'Lugar o plataforma';
  String get project => en ? 'Project' : 'Proyecto';
  String get minutesNo => en ? 'Minutes No.' : 'Acta N.º';
  String get meetingType => en ? 'Meeting type' : 'Tipo de reunión';
  String get name => en ? 'Name' : 'Nombre';
  String get role => en ? 'Role' : 'Cargo o función';
  String get page => en ? 'Page' : 'Página';
  String get of => en ? 'of' : 'de';
  String get generatedWith => en ? 'Generated with Notelia AI' : 'Generado con Notelia AI';
  String get aiDisclaimer => en
      ? 'Content generated automatically from the recording transcript. Items marked for review must be checked manually.'
      : 'Contenido generado automáticamente a partir de la transcripción de la grabación. Los elementos marcados para revisión deben comprobarse manualmente.';
  String get extractiveDisclaimer => en
      ? 'Local extractive analysis: items are literal sentences from the transcript.'
      : 'Análisis extractivo local: los elementos son frases literales de la transcripción.';
  List<String> get planHeaders => en
      ? ['No.', 'Activity', 'Owner', 'Due date', 'Priority', 'Status']
      : ['N.º', 'Actividad', 'Responsable', 'Fecha límite', 'Prioridad', 'Estado'];
  String priority(int p) => switch (p) {
        0 => en ? 'Low' : 'Baja',
        2 => en ? 'High' : 'Alta',
        3 => en ? 'Urgent' : 'Urgente',
        _ => en ? 'Medium' : 'Media',
      };
  String status(String s) => switch (s) {
        'in_progress' => en ? 'In progress' : 'En progreso',
        'done' => en ? 'Completed' : 'Completada',
        'cancelled' => en ? 'Cancelled' : 'Cancelada',
        _ => en ? 'Pending' : 'Pendiente',
      };
  String get chair => en ? 'Meeting chair' : 'Responsable de la reunión';
  String get secretary => en ? 'Secretary' : 'Secretario/a';
  String get participant => en ? 'Participant' : 'Participante';
}

// ---------------------------------------------------------------------------
// Construcción del documento a partir de los datos estructurados
// ---------------------------------------------------------------------------

class PlanRow {
  PlanRow(this.activity, this.owner, this.due, this.priority, this.status);
  final String activity;
  final String owner;
  final String due;
  final int priority;
  final String status;
}

class DocSource {
  DocSource({
    required this.meetingTitle,
    required this.startedAt,
    this.endedAt,
    this.durationMs = 0,
    this.location = '',
    this.projectName = '',
    this.meetingType = '',
    this.participants = const [],
    this.analysis,
    this.plan = const [],
    this.transcript = const [],
    this.markers = const [],
    this.notes = const [],
  });
  final String meetingTitle;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationMs;
  final String location;
  final String projectName;
  final String meetingType;
  final List<(String, String)> participants;
  final MeetingAnalysis? analysis;
  final List<PlanRow> plan;
  final List<TranscriptLine> transcript;
  final List<(int, String)> markers;
  final List<String> notes;
}

class DocOptions {
  DocOptions({
    required this.type,
    String? title,
    Set<String>? sections,
    this.language = 'es',
    this.orgName = '',
    this.logo,
    this.minutesNumber = '',
    this.includeTimestamps = true,
    this.includeQuotes = false,
    this.style = const DocStyle(),
  })  : title = title ?? '',
        sections = sections ?? defaultSections(type);
  DocType type;
  String title;
  Set<String> sections;
  String language;
  String orgName;
  Uint8List? logo;
  String minutesNumber;
  bool includeTimestamps;
  bool includeQuotes;
  DocStyle style;
}

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

DocModel buildDocument(DocSource src, DocOptions o) {
  final s = DocStrings(o.language);
  final a = src.analysis;
  final blocks = <DocBlock>[];
  bool on(String k) => o.sections.contains(k);
  String ns(String v) => v.trim().isEmpty ? s.notSpecified : v.trim();

  void items(String key, List<RefItem> list) {
    if (!on(key)) return;
    blocks.add(HeadingBlock(s.section(key)));
    if (list.isEmpty) {
      blocks.add(ParagraphBlock(s.none, muted: true));
      return;
    }
    blocks.add(BulletsBlock([
      for (final it in list)
        BulletItem(
          [
            it.text,
            if (it.owner.isNotEmpty) '(${it.owner})',
          ].join(' '),
          timestamp: o.includeTimestamps && it.timestampMs != null
              ? formatMs(it.timestampMs!)
              : null,
          note: o.includeQuotes && it.quote.isNotEmpty && it.quote != it.text
              ? '“${it.quote}”'
              : null,
          flag: !it.verified,
        )
    ]));
  }

  void text(String key, String value) {
    if (!on(key)) return;
    blocks.add(HeadingBlock(s.section(key)));
    if (value.trim().isEmpty) {
      blocks.add(ParagraphBlock(s.notSpecified, muted: true));
    } else {
      for (final p in value.split(RegExp(r'\n\s*\n'))) {
        if (p.trim().isNotEmpty) blocks.add(ParagraphBlock(p.trim()));
      }
    }
  }

  if (on('meta')) {
    blocks.add(KeyValueBlock([
      if (o.minutesNumber.isNotEmpty) (s.minutesNo, o.minutesNumber),
      (s.date, isoDate(src.startedAt)),
      (s.start, _hm(src.startedAt)),
      (s.end, src.endedAt == null ? s.notSpecified : _hm(src.endedAt!)),
      (s.duration, formatMs(src.durationMs)),
      (s.place, ns(src.location)),
      if (src.projectName.isNotEmpty) (s.project, src.projectName),
      if (src.meetingType.isNotEmpty) (s.meetingType, src.meetingType),
    ]));
  }

  if (on('participants')) {
    blocks.add(HeadingBlock(s.section('participants')));
    if (src.participants.isEmpty) {
      blocks.add(ParagraphBlock(s.notSpecified, muted: true));
    } else if (src.participants.any((p) => p.$2.isNotEmpty)) {
      blocks.add(TableBlock([s.name, s.role],
          [for (final p in src.participants) [p.$1, p.$2]],
          columnFlex: [1, 1]));
    } else {
      blocks.add(BulletsBlock(
          [for (final p in src.participants) BulletItem(p.$1)]));
    }
  }

  if (a != null) {
    text('objective', a.objective);
    text('executiveSummary', a.executiveSummary);
    text('detailedSummary', a.detailedSummary);
    if (on('topics')) {
      blocks.add(HeadingBlock(s.section('topics')));
      if (a.topics.isEmpty) {
        blocks.add(ParagraphBlock(s.none, muted: true));
      }
      for (var i = 0; i < a.topics.length; i++) {
        final t = a.topics[i];
        final ts = o.includeTimestamps && t.timestampMs != null
            ? ' [${formatMs(t.timestampMs!)}]'
            : '';
        blocks.add(HeadingBlock('${i + 1}. ${t.title}$ts', 2));
        if (t.summary.isNotEmpty) blocks.add(ParagraphBlock(t.summary));
      }
    }
    items('keyPoints', a.keyPoints);
    items('decisions', a.decisions);
    items('agreements', a.agreements);
    items('proposals', a.proposals);
    items('problems', a.problems);
    items('solutions', a.solutions);
    items('commitments', a.commitments);
  }

  if (on('actionPlan')) {
    blocks.add(HeadingBlock(s.section('actionPlan')));
    final rows = src.plan.isNotEmpty
        ? src.plan
        : (a?.tasks ?? [])
            .map((t) => PlanRow(t.text, t.owner, t.due,
                switch (t.priority.toLowerCase()) {
                  'alta' || 'high' => 2,
                  'baja' || 'low' => 0,
                  _ => 1
                },
                'pending'))
            .toList();
    if (rows.isEmpty) {
      blocks.add(ParagraphBlock(s.none, muted: true));
    } else {
      blocks.add(TableBlock(s.planHeaders, [
        for (var i = 0; i < rows.length; i++)
          [
            '${i + 1}',
            rows[i].activity,
            ns(rows[i].owner),
            ns(rows[i].due),
            s.priority(rows[i].priority),
            s.status(rows[i].status),
          ]
      ], columnFlex: [0.5, 3.2, 1.4, 1.3, 1, 1.1]));
    }
  }

  if (a != null) {
    items('openQuestions', a.openQuestions);
    items('nextSteps', a.nextSteps);
    items('dates', a.dates);
    if (on('extras')) {
      for (final e in a.extras) {
        blocks.add(HeadingBlock(e.title));
        blocks.add(BulletsBlock([
          for (final it in e.items)
            BulletItem(it.text,
                timestamp: o.includeTimestamps && it.timestampMs != null
                    ? formatMs(it.timestampMs!)
                    : null)
        ]));
      }
    }
    text('conclusions', a.conclusions);
  }

  if (on('notes') && src.notes.isNotEmpty) {
    blocks.add(HeadingBlock(s.section('notes')));
    for (final n in src.notes) {
      blocks.add(ParagraphBlock(n));
    }
  }
  if (on('markers') && src.markers.isNotEmpty) {
    blocks.add(HeadingBlock(s.section('markers')));
    blocks.add(BulletsBlock([
      for (final m in src.markers)
        BulletItem(m.$2.isEmpty ? '—' : m.$2, timestamp: formatMs(m.$1))
    ]));
  }
  if (on('signatures')) {
    blocks.add(HeadingBlock(s.section('signatures')));
    blocks.add(SignaturesBlock([
      (s.chair, ''),
      (s.secretary, ''),
      for (final p in src.participants.take(6)) (s.participant, p.$1),
    ]));
  }
  if (on('transcript') && src.transcript.isNotEmpty) {
    if (blocks.isNotEmpty) blocks.add(PageBreakBlock());
    blocks.add(HeadingBlock(s.section('transcript')));
    blocks.add(TranscriptBlock(src.transcript,
        showTimestamps: o.includeTimestamps));
  }

  if (a != null && blocks.isNotEmpty) {
    blocks.add(ParagraphBlock(
        a.generator == 'extractive' ? s.extractiveDisclaimer : s.aiDisclaimer,
        italic: true,
        muted: true));
  }

  return DocModel(
    title: o.title.isNotEmpty ? o.title : src.meetingTitle,
    subtitle: s.type(o.type),
    orgName: o.orgName,
    logo: o.logo,
    blocks: blocks,
    style: o.style,
    language: o.language,
    createdAt: DateTime.now(),
  );
}
