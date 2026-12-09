import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import '../../widgets/markdown_view.dart';
import '../ai/analysis_model.dart';
import '../ai/analysis_service.dart';
import '../ai/providers.dart';
import '../meetings/analysis_view.dart';
import '../recording/start_meeting.dart';
import 'retrieval.dart';

class _Msg {
  _Msg(this.user, this.text, [this.sources = const []]);
  final bool user;
  final String text;

  /// (número de cita, fragmento)
  final List<(int, Passage)> sources;
}

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key, this.meetingId});
  final String? meetingId;
  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <_Msg>[];
  late String _scope = widget.meetingId != null ? 'meeting' : 'all';
  String? _projectId;
  bool _busy = false;
  bool _consented = false;

  Future<List<Passage>> _corpus(String untitled) async {
    final repo = ref.read(meetingRepoProvider);
    final db = ref.read(databaseProvider);
    List<Meeting> meetings;
    if (_scope == 'meeting' && widget.meetingId != null) {
      final m = await repo.get(widget.meetingId!);
      meetings = m == null ? [] : [m];
    } else {
      meetings = await repo.watchAll().first;
      if (_scope == 'project' && _projectId != null) {
        meetings = meetings.where((m) => m.projectId == _projectId).toList();
      }
    }
    final out = <Passage>[];
    for (final m in meetings) {
      final segs = await loadTSegs(repo, m.id);
      out.addAll(windowSegments(m.id, m.title,
          [for (final s in segs) (startMs: s.startMs, speaker: s.speaker, text: s.text)]));
      final a = await repo.latestAnalysis(m.id);
      if (a != null) {
        final an = MeetingAnalysis.decode(a.json);
        final parts = [
          an.executiveSummary,
          for (final k in MeetingAnalysis.listKeys)
            ...an.list(k).map((e) => e.owner.isEmpty ? e.text : '${e.text} (${e.owner}${e.due.isEmpty ? '' : ', ${e.due}'})'),
        ].where((t) => t.trim().isNotEmpty).join('\n');
        if (parts.isNotEmpty) {
          out.add(Passage(sourceId: m.id, sourceTitle: m.title, kind: 'summary', text: parts));
        }
      }
    }
    final meetingIds = meetings.map((m) => m.id).toSet();
    final notes = await (db.select(db.notes)..where((n) => n.deletedAt.isNull())).get();
    for (final n in notes) {
      final inScope = _scope == 'all' || (n.meetingId != null && meetingIds.contains(n.meetingId));
      if (!inScope || (n.title + n.body).trim().isEmpty) continue;
      out.add(Passage(
          sourceId: n.id,
          sourceTitle: n.title.isEmpty ? untitled : n.title,
          kind: 'note',
          text: '${n.title}\n${n.body}'));
    }
    return out;
  }

  Future<void> _send() async {
    final q = _input.text.trim();
    if (q.isEmpty || _busy) return;
    final l = context.l10n;
    final settings = ref.read(settingsProvider);
    final info = aiProviderById(settings.aiProvider);
    if (!info.local && !_consented) {
      final ok = await askCloudConsent(context, ref);
      if (ok == null) return;
      if (ok == false) {
        if (mounted) context.toast(l.assistantNoModel);
        return;
      }
      _consented = true;
    }
    setState(() {
      _msgs.add(_Msg(true, q));
      _busy = true;
      _input.clear();
    });
    _toBottom();
    try {
      final passages = rankPassages(await _corpus(l.untitledNote), q, top: 8);
      if (passages.isEmpty) {
        _msgs.add(_Msg(false, l.noResults));
        return;
      }
      final client = await buildLlmClient(settings, ref.read(secretStoreProvider));
      if (client == null) {
        // Sin modelo: se muestran los fragmentos más relevantes.
        _msgs.add(_Msg(false, l.assistantNoModel,
            [for (var i = 0; i < passages.length; i++) (i + 1, passages[i])]));
        return;
      }
      final lang = settings.localeCode ?? (mounted ? context.localeName : 'es');
      final ctx = StringBuffer();
      for (var i = 0; i < passages.length; i++) {
        final p = passages[i];
        ctx.writeln('[${i + 1}] ${p.sourceTitle}${p.startMs != null ? ' @ ${formatMs(p.startMs!)}' : ''} (${p.kind})');
        ctx.writeln(p.text);
        ctx.writeln();
      }
      final history = _msgs
          .where((m) => m != _msgs.last)
          .toList()
          .reversed
          .take(6)
          .toList()
          .reversed
          .map((m) => '${m.user ? 'Usuario' : 'Asistente'}: ${m.text}')
          .join('\n');
      final system = lang == 'en'
          ? 'You answer questions about the user\'s meetings and notes using ONLY the numbered '
              'sources provided. Cite sources inline as [n]. If the sources do not contain the '
              'answer, say so plainly; never invent names, dates, decisions or figures. '
              'Answer in English, concisely, in Markdown.'
          : 'Respondes preguntas sobre las reuniones y notas del usuario usando ÚNICAMENTE las '
              'fuentes numeradas proporcionadas. Cita las fuentes en línea como [n]. Si las fuentes '
              'no contienen la respuesta, dilo claramente; nunca inventes nombres, fechas, '
              'decisiones ni cifras. Responde en español, de forma concisa, en Markdown.';
      final answer = await client.complete(
        system: system,
        user: '${history.isEmpty ? '' : 'Conversación previa:\n$history\n\n'}'
            'Fuentes:\n$ctx\nPregunta: $q',
        maxTokens: 2000,
      );
      final cited = RegExp(r'\[(\d+)\]')
          .allMatches(answer)
          .map((m) => int.parse(m.group(1)!) - 1)
          .where((i) => i >= 0 && i < passages.length)
          .toSet();
      final shown = cited.isEmpty
          ? List.generate(passages.length.clamp(0, 3), (i) => i)
          : (cited.toList()..sort());
      _msgs.add(_Msg(false, answer.trim(), [for (final i in shown) (i + 1, passages[i])]));
    } catch (e) {
      if (mounted) _msgs.add(_Msg(false, aiErrorText(context, e)));
    } finally {
      if (mounted) setState(() => _busy = false);
      _toBottom();
    }
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  void _openSource(Passage p) {
    if (p.kind == 'note') {
      context.push('/note/${p.sourceId}');
    } else {
      context.push('/meeting/${p.sourceId}?tab=${p.kind == 'summary' ? 1 : 0}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final projects = ref.watch(projectsProvider).value ?? [];
    final info = aiProviderById(ref.watch(settingsProvider).aiProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.assistantTitle)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('${l.assistantScope}:'),
            ChoiceChip(
                label: Text(l.scopeAll),
                selected: _scope == 'all',
                onSelected: (_) => setState(() => _scope = 'all')),
            if (widget.meetingId != null)
              ChoiceChip(
                  label: Text(l.scopeMeeting),
                  selected: _scope == 'meeting',
                  onSelected: (_) => setState(() => _scope = 'meeting')),
            if (projects.isNotEmpty)
              ChoiceChip(
                  label: Text(l.scopeProject),
                  selected: _scope == 'project',
                  onSelected: (_) => setState(() {
                        _scope = 'project';
                        _projectId ??= projects.first.id;
                      })),
            if (_scope == 'project')
              DropdownButton<String>(
                value: _projectId,
                items: [for (final p in projects) DropdownMenuItem(value: p.id, child: Text(p.name))],
                onChanged: (v) => setState(() => _projectId = v),
              ),
            Chip(
              visualDensity: VisualDensity.compact,
              avatar: Icon(info.local ? Icons.lock_outline : Icons.cloud_outlined, size: 16),
              label: Text(info.name, style: const TextStyle(fontSize: 12)),
            ),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: _msgs.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.forum_outlined, size: 48, color: cs.primary),
                      const SizedBox(height: 12),
                      Text(l.assistantHint, textAlign: TextAlign.center),
                    ]),
                  ),
                )
              : SelectionArea(
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: _msgs.length + (_busy ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == _msgs.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                          ),
                        );
                      }
                      return _bubble(_msgs[i]);
                    },
                  ),
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(hintText: l.assistantHint),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                  onPressed: _busy ? null : _send, icon: const Icon(Icons.send)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _bubble(_Msg m) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Align(
      alignment: m.user ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: m.user ? cs.primary : cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
          ),
          child: m.user
              ? Text(m.text, style: TextStyle(color: cs.onPrimary))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  MarkdownView(m.text),
                  if (m.sources.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(l.sources, style: TextStyle(fontSize: 12, color: cs.outline, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    for (final (n, src) in m.sources)
                      InkWell(
                        onTap: () => _openSource(src),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              '[$n] ${src.sourceTitle}${src.startMs != null ? ' · ${formatMs(src.startMs!)}' : ''}',
                              style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600, fontSize: 12),
                            ),
                            Text(src.text,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                          ]),
                        ),
                      ),
                  ],
                ]),
        ),
      ),
    );
  }
}
