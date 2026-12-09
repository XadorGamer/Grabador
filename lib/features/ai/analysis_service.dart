import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import 'analysis_model.dart';
import 'analyzer.dart';
import 'providers.dart';

class AnalysisProgress {
  const AnalysisProgress(this.fraction, this.stage, {this.error});
  final double fraction;
  final String stage;
  final String? error;
}

final analysisProvider =
    NotifierProvider<AnalysisService, Map<String, AnalysisProgress>>(
        AnalysisService.new);

Future<List<TSeg>> loadTSegs(MeetingRepository repo, String meetingId) async {
  final segs = await repo.segments(meetingId);
  final speakers = {
    for (final s in await repo.speakers(meetingId)) s.speakerIndex: s.name
  };
  return segs
      .map((s) => TSeg(
          s.startMs,
          s.endMs,
          s.content,
          s.speaker == null
              ? ''
              : (speakers[s.speaker!] ?? 'Interlocutor ${s.speaker! + 1}')))
      .toList();
}

class AnalysisService extends Notifier<Map<String, AnalysisProgress>> {
  @override
  Map<String, AnalysisProgress> build() => const {};

  bool isRunning(String id) => state.containsKey(id);

  /// Analiza la reunión con el proveedor configurado. Con [forceExtractive]
  /// se usa el análisis local por reglas.
  Future<MeetingAnalysis> analyze(String meetingId,
      {bool forceExtractive = false}) async {
    final repo = ref.read(meetingRepoProvider);
    final settings = ref.read(settingsProvider);
    final meeting = (await repo.get(meetingId))!;
    final segs = await loadTSegs(repo, meetingId);
    final marked = (await repo.markers(meetingId)).map((m) => m.positionMs).toSet();
    final lang = settings.localeCode ??
        (meeting.language == 'en' ? 'en' : 'es');
    _set(meetingId, const AnalysisProgress(0, 'start'));
    try {
      MeetingAnalysis a;
      String provider = 'extractive', model = 'reglas';
      final client = forceExtractive
          ? null
          : await buildLlmClient(settings, ref.read(secretStoreProvider));
      if (client == null) {
        a = extractiveAnalysis(segs, markedMs: marked, language: lang);
        if (meeting.objective.isNotEmpty) a.objective = meeting.objective;
        a.title = meeting.title;
      } else {
        provider = client.info.id;
        model = client.model;
        a = await llmAnalysis(client, segs,
            ctx: MeetingContext(
              title: meeting.title,
              objective: meeting.objective,
              participants: Participant.listFrom(meeting.participants)
                  .map((p) => p.role.isEmpty ? p.name : '${p.name} (${p.role})')
                  .toList(),
              mode: meeting.mode,
              customInstructions: meeting.customInstructions,
              date: meeting.startedAt,
            ),
            markedMs: marked,
            language: lang,
            onProgress: (f, s) => _set(meetingId, AnalysisProgress(f, s)));
      }
      await repo.saveAnalysis(meetingId, meeting.mode, provider, model, a.encode());
      await repo.update(meetingId,
          const MeetingsCompanion(status: Value(MeetingStatus.analyzed)));
      await _suggestTasks(meetingId, meeting.projectId, a);
      _remove(meetingId);
      return a;
    } catch (e) {
      _set(meetingId, AnalysisProgress(0, 'error', error: e.toString()));
      Future<void>.delayed(const Duration(seconds: 8), () => _remove(meetingId));
      rethrow;
    }
  }

  /// Las tareas detectadas quedan como sugerencias pendientes de aprobación.
  Future<void> _suggestTasks(
      String meetingId, String? projectId, MeetingAnalysis a) async {
    final tasks = ref.read(taskRepoProvider);
    // Reemplazar sugerencias anteriores no aprobadas de esta reunión.
    final existing = await tasks.all(meetingId: meetingId);
    for (final t in existing.where((t) => !t.approved)) {
      await tasks.discardSuggestion(t.id);
    }
    final approvedTitles =
        existing.where((t) => t.approved).map((t) => t.title.toLowerCase()).toSet();
    for (final it in [...a.tasks, ...a.commitments]) {
      if (approvedTitles.contains(it.text.toLowerCase())) continue;
      await tasks.create(TasksCompanion.insert(
        id: '',
        title: it.text,
        assignee: Value(_clean(it.owner)),
        dueText: Value(_clean(it.due)),
        priority: Value(switch (it.priority.toLowerCase()) {
          'alta' || 'high' => 2,
          'baja' || 'low' => 0,
          'urgente' || 'urgent' => 3,
          _ => 1,
        }),
        meetingId: Value(meetingId),
        projectId: Value(projectId),
        sourceMs: Value(it.timestampMs),
        sourceQuote: Value(it.quote),
        approved: const Value(false),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
    }
  }

  static String _clean(String s) {
    final t = s.trim();
    final l = t.toLowerCase();
    if (l == 'no especificado' || l == 'not specified' || l == 'n/a') return '';
    return t;
  }

  void _set(String id, AnalysisProgress p) => state = {...state, id: p};
  void _remove(String id) => state = {...state}..remove(id);
}
