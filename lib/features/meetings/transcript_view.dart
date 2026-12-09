import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../widgets/common.dart';
import '../transcription/transcription_service.dart';
import 'audio_player_bar.dart';

final segmentsProvider = StreamProvider.family(
    (ref, String id) => ref.watch(meetingRepoProvider).watchSegments(id));
final speakersProvider = StreamProvider.family(
    (ref, String id) => ref.watch(meetingRepoProvider).watchSpeakers(id));
final markersProvider = StreamProvider.family(
    (ref, String id) => ref.watch(meetingRepoProvider).watchMarkers(id));
final jobProvider = StreamProvider.family(
    (ref, String id) => ref.watch(meetingRepoProvider).watchJob(id));

class TranscriptView extends ConsumerStatefulWidget {
  const TranscriptView({super.key, required this.meeting, this.player});
  final Meeting meeting;
  final PlayerController? player;
  @override
  ConsumerState<TranscriptView> createState() => _TranscriptViewState();
}

class _TranscriptViewState extends ConsumerState<TranscriptView> {
  String _q = '';
  int? _speakerFilter;

  Future<void> _startTranscription({bool restart = false}) async {
    try {
      await ref
          .read(transcriptionProvider.notifier)
          .start(widget.meeting.id, restart: restart);
    } on TranscriptionException catch (e) {
      if (!mounted) return;
      if (e.code == 'no_model') {
        context.toast(context.l10n.noModelInstalled,
            action: SnackBarAction(
                label: context.l10n.goToModels,
                onPressed: () => context.push('/models')));
      } else {
        context.toast(context.l10n.error(e.code));
      }
    }
  }

  Future<void> _editSegment(TranscriptSegment s, List<Speaker> speakers) async {
    final l = context.l10n;
    final ctrl = TextEditingController(text: s.content);
    int? speaker = s.speaker;
    final result = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: Text('${l.editSegment} · ${formatMs(s.startMs)}'),
          content: SizedBox(
            width: 520,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: ctrl, maxLines: 6, autofocus: true),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: speaker,
                decoration: InputDecoration(labelText: l.assignSpeaker),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.noSpeaker)),
                  for (var i = 0; i < 8; i++)
                    DropdownMenuItem(
                        value: i,
                        child: Row(children: [
                          CircleAvatar(radius: 6, backgroundColor: NoteliaColors.speaker(i)),
                          const SizedBox(width: 8),
                          Text(_speakerName(i, speakers)),
                        ])),
                ],
                onChanged: (v) => setS(() => speaker = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
            FilledButton(
                onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
          ],
        ),
      ),
    );
    if (result != true) return;
    final repo = ref.read(meetingRepoProvider);
    await repo.updateSegment(s.id, text: ctrl.text.trim());
    if (speaker != s.speaker) {
      // updateSegment ignora null: limpiar explícitamente si se quitó.
      await (repo.db.update(repo.db.transcriptSegments)
            ..where((t) => t.id.equals(s.id)))
          .write(TranscriptSegmentsCompanion(speaker: Value(speaker)));
      if (speaker != null && !speakers.any((x) => x.speakerIndex == speaker)) {
        await repo.upsertSpeaker(widget.meeting.id, speaker!,
            l.speakerN(speaker! + 1), NoteliaColors.speaker(speaker!).toARGB32());
      }
    }
  }

  String _speakerName(int i, List<Speaker> speakers) =>
      speakers.where((s) => s.speakerIndex == i).firstOrNull?.name ??
      context.l10n.speakerN(i + 1);

  Future<void> _renameSpeakers(List<Speaker> speakers) async {
    final l = context.l10n;
    for (final s in speakers) {
      if (!mounted) return;
      final name = await promptText(context, '${l.renameSpeaker} (${s.name})',
          initial: s.name);
      if (name == null) break;
      if (name.trim().isNotEmpty) {
        await ref
            .read(meetingRepoProvider)
            .upsertSpeaker(s.meetingId, s.speakerIndex, name.trim(), s.color);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final m = widget.meeting;
    final segs = ref.watch(segmentsProvider(m.id)).value ?? [];
    final speakers = ref.watch(speakersProvider(m.id)).value ?? [];
    final markers = ref.watch(markersProvider(m.id)).value ?? [];
    final progress = ref.watch(transcriptionProvider)[m.id];
    final job = ref.watch(jobProvider(m.id)).value;
    final running = progress != null && progress.running;
    final cs = Theme.of(context).colorScheme;

    final filtered = segs.where((s) {
      if (_speakerFilter != null && s.speaker != _speakerFilter) return false;
      if (_q.isNotEmpty && !s.content.toLowerCase().contains(_q.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    final header = <Widget>[
      if (running)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(l.transcribingProgress((progress.fraction * 100).round()),
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                TextButton(
                    onPressed: () =>
                        ref.read(transcriptionProvider.notifier).cancel(m.id),
                    child: Text(l.cancel)),
              ]),
              const SizedBox(height: 6),
              LinearProgressIndicator(value: progress.fraction),
              const SizedBox(height: 4),
              Text('${formatMs(progress.processedMs)} / ${formatMs(progress.totalMs)}',
                  style: TextStyle(color: cs.outline, fontSize: 12)),
            ]),
          ),
        )
      else if (progress?.error != null)
        Card(
          color: cs.errorContainer,
          child: ListTile(
              title: Text(l.error(progress!.error!)),
              trailing: TextButton(
                  onPressed: () => _startTranscription(), child: Text(l.resume))),
        ),
      if (!running)
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (segs.isEmpty)
            FilledButton.icon(
                onPressed: () => _startTranscription(),
                icon: const Icon(Icons.subtitles_outlined),
                label: Text(l.transcribe))
          else if (job != null && job.status != 'done')
            FilledButton.icon(
                onPressed: () => _startTranscription(),
                icon: const Icon(Icons.play_arrow),
                label: Text(l.resumeTranscription)),
          if (segs.isNotEmpty)
            OutlinedButton.icon(
                onPressed: () async {
                  if (await confirm(context, '${l.retranscribe}?')) {
                    await _startTranscription(restart: true);
                  }
                },
                icon: const Icon(Icons.refresh),
                label: Text(l.retranscribe)),
        ]),
      if (segs.isNotEmpty) ...[
        const SizedBox(height: 10),
        TextField(
          decoration: InputDecoration(
              isDense: true,
              hintText: l.searchInTranscript,
              prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() => _q = v.trim()),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          ChoiceChip(
              label: Text(l.allSpeakers),
              selected: _speakerFilter == null,
              onSelected: (_) => setState(() => _speakerFilter = null)),
          for (final s in speakers)
            ChoiceChip(
                avatar: CircleAvatar(radius: 6, backgroundColor: Color(s.color)),
                label: Text(s.name),
                selected: _speakerFilter == s.speakerIndex,
                onSelected: (_) => setState(() => _speakerFilter = s.speakerIndex)),
          if (speakers.isNotEmpty)
            IconButton(
                tooltip: l.renameSpeaker,
                onPressed: () => _renameSpeakers(speakers),
                icon: const Icon(Icons.edit, size: 18)),
        ]),
      ],
      const SizedBox(height: 8),
    ];

    if (segs.isEmpty && !running) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        ...header,
        EmptyHint(l.noTranscriptYet, icon: Icons.subtitles_off_outlined),
      ]);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: header.length + filtered.length,
      itemBuilder: (context, i) {
        if (i < header.length) return header[i];
        final s = filtered[i - header.length];
        final marked = markers.any(
            (mk) => mk.positionMs >= s.startMs - 3000 && mk.positionMs <= s.endMs + 3000);
        final color =
            s.speaker == null ? cs.outline : NoteliaColors.speaker(s.speaker!);
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: widget.player == null
              ? null
              : () => widget.player!.seek(Duration(milliseconds: s.startMs)),
          onLongPress: () => _editSegment(s, speakers),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: marked
                ? BoxDecoration(
                    color: cs.tertiaryContainer.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12))
                : null,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 62,
                child: Text(formatMs(s.startMs),
                    style: TextStyle(
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (s.speaker != null)
                    Text(_speakerName(s.speaker!, speakers),
                        style: TextStyle(
                            color: color, fontWeight: FontWeight.w700, fontSize: 12)),
                  Text(s.content, style: const TextStyle(height: 1.4)),
                ]),
              ),
              if (marked) Icon(Icons.bookmark, size: 16, color: cs.tertiary),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l.edit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => _editSegment(s, speakers),
              ),
            ]),
          ),
        );
      },
    );
  }
}
