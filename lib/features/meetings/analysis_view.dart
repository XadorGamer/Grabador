import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import '../ai/analysis_model.dart';
import '../ai/analysis_service.dart';
import '../ai/providers.dart';
import 'audio_player_bar.dart';
import 'transcript_view.dart';

final analysesProvider = StreamProvider.family(
    (ref, String id) => ref.watch(meetingRepoProvider).watchAnalyses(id));

/// Pide consentimiento antes de enviar datos a un proveedor en la nube.
/// Devuelve null si se canceló, true para usar el proveedor configurado y
/// false para usar el análisis local.
Future<bool?> askCloudConsent(BuildContext context, WidgetRef ref) async {
  final s = ref.read(settingsProvider);
  final info = aiProviderById(s.aiProvider);
  if (info.local) return true;
  final l = context.l10n;
  return showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.cloud_upload_outlined),
      title: Text(l.cloudConsentTitle),
      content: Text(l.cloudConsentBody(info.name)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.useLocalInstead)),
        FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.continueAction)),
      ],
    ),
  );
}

String aiErrorText(BuildContext context, Object e) {
  final l = context.l10n;
  final msg = e.toString();
  if (msg == 'missing_key') return '${l.apiKey}: ${l.notSpecified}';
  return l.error(msg);
}

class AnalysisView extends ConsumerStatefulWidget {
  const AnalysisView({super.key, required this.meeting, this.player});
  final Meeting meeting;
  final PlayerController? player;
  @override
  ConsumerState<AnalysisView> createState() => _AnalysisViewState();
}

class _AnalysisViewState extends ConsumerState<AnalysisView> {
  String? _versionId;

  Future<void> _analyze() async {
    final useCloud = await askCloudConsent(context, ref);
    if (useCloud == null || !mounted) return;
    try {
      await ref
          .read(analysisProvider.notifier)
          .analyze(widget.meeting.id, forceExtractive: !useCloud);
      if (mounted) setState(() => _versionId = null);
    } catch (e) {
      if (mounted) context.toast(aiErrorText(context, e));
    }
  }

  Future<void> _editItem(Analyse row, MeetingAnalysis a, RefItem item) async {
    final l = context.l10n;
    final v = await promptText(context, l.edit, initial: item.text, maxLines: 4);
    if (v == null) return;
    if (v.trim().isEmpty) {
      for (final k in MeetingAnalysis.listKeys) {
        a.list(k).remove(item);
      }
      for (final x in a.extras) {
        x.items.remove(item);
      }
    } else {
      item.text = v.trim();
    }
    await ref.read(meetingRepoProvider).updateAnalysisJson(row.id, a.encode());
  }

  Future<void> _editText(Analyse row, MeetingAnalysis a, String key) async {
    final l = context.l10n;
    final current = switch (key) {
      'objective' => a.objective,
      'executiveSummary' => a.executiveSummary,
      'detailedSummary' => a.detailedSummary,
      _ => a.conclusions,
    };
    final v = await promptText(context, l.edit, initial: current, maxLines: 10);
    if (v == null) return;
    switch (key) {
      case 'objective':
        a.objective = v.trim();
      case 'executiveSummary':
        a.executiveSummary = v.trim();
      case 'detailedSummary':
        a.detailedSummary = v.trim();
      default:
        a.conclusions = v.trim();
    }
    await ref.read(meetingRepoProvider).updateAnalysisJson(row.id, a.encode());
  }

  String _label(String key) {
    final l = context.l10n;
    return switch (key) {
      'objective' => l.secObjective,
      'executiveSummary' => l.secExecutive,
      'detailedSummary' => l.secDetailed,
      'topics' => l.secTopics,
      'keyPoints' => l.secKeyPoints,
      'decisions' => l.secDecisions,
      'agreements' => l.secAgreements,
      'proposals' => l.secProposals,
      'problems' => l.secProblems,
      'solutions' => l.secSolutions,
      'commitments' => l.secCommitments,
      'tasks' => l.secTasks,
      'openQuestions' => l.secQuestions,
      'nextSteps' => l.secNextSteps,
      'dates' => l.secDates,
      'conclusions' => l.secConclusions,
      _ => key,
    };
  }

  IconData _icon(String key) => switch (key) {
        'decisions' => Icons.gavel,
        'agreements' => Icons.handshake_outlined,
        'proposals' => Icons.lightbulb_outline,
        'problems' => Icons.report_problem_outlined,
        'solutions' => Icons.build_outlined,
        'commitments' => Icons.assignment_ind_outlined,
        'tasks' => Icons.task_alt,
        'openQuestions' => Icons.help_outline,
        'nextSteps' => Icons.arrow_forward,
        'dates' => Icons.event,
        _ => Icons.label_outline,
      };

  void _seek(int ms) => widget.player?.seek(Duration(milliseconds: ms));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final m = widget.meeting;
    final rows = ref.watch(analysesProvider(m.id)).value ?? [];
    final segs = ref.watch(segmentsProvider(m.id)).value ?? [];
    final progress = ref.watch(analysisProvider)[m.id];
    final running = progress != null && progress.error == null;

    final row = rows.isEmpty
        ? null
        : rows.firstWhere((r) => r.id == _versionId, orElse: () => rows.first);
    final a = row == null ? null : MeetingAnalysis.decode(row.json);

    final children = <Widget>[
      if (segs.isEmpty)
        EmptyHint(l.analysisNeedsTranscript, icon: Icons.subtitles_off_outlined)
      else
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          FilledButton.icon(
            onPressed: running ? null : _analyze,
            icon: const Icon(Icons.auto_awesome),
            label: Text(a == null ? l.analyze : l.reanalyze),
          ),
          if (a != null)
            OutlinedButton.icon(
              onPressed: () => context.push('/meeting/${m.id}/document'),
              icon: const Icon(Icons.description_outlined),
              label: Text(l.generateDocument),
            ),
          if (rows.length > 1)
            DropdownButton<String>(
              value: row!.id,
              items: [
                for (final r in rows)
                  DropdownMenuItem(
                      value: r.id,
                      child: Text(formatDateTime(r.createdAt, context.localeName))),
              ],
              onChanged: (v) => setState(() => _versionId = v),
            ),
        ]),
      if (running) ...[
        const SizedBox(height: 12),
        Text(l.analyzing),
        const SizedBox(height: 6),
        LinearProgressIndicator(value: progress.fraction > 0 ? progress.fraction : null),
      ],
      if (progress?.error != null) ...[
        const SizedBox(height: 12),
        Card(
            color: cs.errorContainer,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(aiErrorText(context, progress!.error!)))),
      ],
    ];

    if (a != null && row != null) {
      children.addAll([
        const SizedBox(height: 12),
        Text(l.analysisVersion(formatDateTime(row.createdAt, context.localeName),
            a.generator == 'extractive' ? l.providerLocal : '${row.provider} · ${row.model}'),
            style: TextStyle(color: cs.outline, fontSize: 12)),
        if (a.generator == 'extractive')
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Card(
              color: cs.secondaryContainer.withValues(alpha: 0.5),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Icon(Icons.info_outline, color: cs.secondary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.extractiveNotice)),
                ]),
              ),
            ),
          ),
        for (final k in ['objective', 'executiveSummary', 'detailedSummary'])
          _textSection(row, a, k),
        _topics(a),
        for (final k in MeetingAnalysis.listKeys) _listSection(row, a, k, _label(k), _icon(k), a.list(k)),
        for (final x in a.extras)
          _listSection(row, a, 'extra', x.title, Icons.auto_awesome_outlined, x.items),
        _textSection(row, a, 'conclusions'),
        const SizedBox(height: 24),
      ]);
    }

    return SelectionArea(
      child: ListView(padding: const EdgeInsets.all(16), children: children),
    );
  }

  Widget _card(String title, IconData icon, List<Widget> body,
      {VoidCallback? onEdit, IconData editIcon = Icons.edit_outlined}) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 20, color: cs.primary),
            const SizedBox(width: 8),
            Expanded(
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
            if (onEdit != null)
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                  icon: Icon(editIcon, size: 18)),
          ]),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: body),
          ),
        ]),
      ),
    );
  }

  Widget _muted(String t) => Text(t,
      style: TextStyle(color: Theme.of(context).colorScheme.outline, fontStyle: FontStyle.italic));

  Widget _textSection(Analyse row, MeetingAnalysis a, String key) {
    final value = switch (key) {
      'objective' => a.objective,
      'executiveSummary' => a.executiveSummary,
      'detailedSummary' => a.detailedSummary,
      _ => a.conclusions,
    };
    return _card(
      _label(key),
      key == 'objective' ? Icons.flag_outlined : Icons.notes,
      [
        value.trim().isEmpty
            ? _muted(context.l10n.notSpecified)
            : Text(value, style: const TextStyle(height: 1.45)),
      ],
      onEdit: () => _editText(row, a, key),
    );
  }

  Widget _topics(MeetingAnalysis a) => _card(
        _label('topics'),
        Icons.topic_outlined,
        a.topics.isEmpty
            ? [_muted(context.l10n.notSpecified)]
            : [
                for (final t in a.topics)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(
                            child: Text(t.title,
                                style: const TextStyle(fontWeight: FontWeight.w600))),
                        if (t.timestampMs != null) _tsChip(t.timestampMs!),
                      ]),
                      if (t.summary.isNotEmpty) Text(t.summary),
                    ]),
                  ),
              ],
      );

  Widget _tsChip(int ms) => ActionChip(
        visualDensity: VisualDensity.compact,
        avatar: const Icon(Icons.play_arrow, size: 14),
        label: Text(formatMs(ms)),
        onPressed: widget.player == null ? null : () => _seek(ms),
      );

  Widget _listSection(Analyse row, MeetingAnalysis a, String key, String title,
      IconData icon, List<RefItem> items) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return _card(
      title,
      icon,
      items.isEmpty
          ? [_muted(l.notSpecified)]
          : [
              for (final it in items)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onLongPress: () => _editItem(row, a, it),
                  onTap: it.timestampMs == null ? null : () => _seek(it.timestampMs!),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Padding(
                          padding: EdgeInsets.only(top: 7, right: 8),
                          child: Icon(Icons.circle, size: 6)),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(it.text, style: const TextStyle(height: 1.4)),
                          if (it.owner.isNotEmpty || it.due.isNotEmpty || it.priority.isNotEmpty)
                            Wrap(spacing: 10, children: [
                              if (it.owner.isNotEmpty || key == 'tasks' || key == 'commitments')
                                Text('${l.assignee}: ${it.owner.isEmpty ? l.notSpecified : it.owner}',
                                    style: TextStyle(fontSize: 12, color: cs.secondary)),
                              if (it.due.isNotEmpty || key == 'tasks')
                                Text('${l.dueDate}: ${it.due.isEmpty ? l.notSpecified : it.due}',
                                    style: TextStyle(fontSize: 12, color: cs.secondary)),
                              if (it.priority.isNotEmpty)
                                Text('${l.priority}: ${it.priority}',
                                    style: TextStyle(fontSize: 12, color: cs.secondary)),
                            ]),
                          if (it.quote.isNotEmpty)
                            Text('“${it.quote}”',
                                style: TextStyle(
                                    fontStyle: FontStyle.italic, fontSize: 12, color: cs.outline)),
                          if (!it.verified && it.timestampMs == null)
                            Text(l.notVerified,
                                style: TextStyle(fontSize: 11, color: cs.error)),
                        ]),
                      ),
                      if (it.timestampMs != null) _tsChip(it.timestampMs!),
                    ]),
                  ),
                ),
            ],
      onEdit: items.isEmpty
          ? null
          : () => Clipboard.setData(ClipboardData(
                  text: items.map((e) => '- ${e.text}').join('\n')))
              .then((_) {
              if (mounted) context.toast(l.copied);
            }),
      editIcon: Icons.copy_outlined,
    );
  }
}
