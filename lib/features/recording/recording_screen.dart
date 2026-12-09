import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import '../transcription/transcription_service.dart';
import 'recorder_service.dart';

class RecordingScreen extends ConsumerStatefulWidget {
  const RecordingScreen({super.key});
  @override
  ConsumerState<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends ConsumerState<RecordingScreen> {
  final _note = TextEditingController();
  String? _noteId;

  Future<void> _saveNote() async {
    final text = _note.text.trim();
    final rec = ref.read(recorderProvider);
    if (text.isEmpty || rec.meetingId == null) return;
    final notes = ref.read(noteRepoProvider);
    final pos = ref.read(recorderProvider.notifier).positionMs;
    final line = '- [${formatMs(pos)}] $text';
    if (_noteId == null) {
      _noteId = await notes.create(
          title: context.l10n.notes,
          body: line,
          meetingId: rec.meetingId,
          positionMs: pos);
    } else {
      final n = await notes.get(_noteId!);
      await notes.update(
          _noteId!, NotesCompanion(body: Value('${n?.body ?? ''}\n$line')));
    }
    _note.clear();
    if (mounted) context.toast(context.l10n.saved);
  }

  Future<void> _stop() async {
    if (_note.text.trim().isNotEmpty) await _saveNote();
    final id = await ref.read(recorderProvider.notifier).stop();
    if (!mounted || id == null) return;
    final s = ref.read(settingsProvider);
    if (s.autoTranscribe) {
      try {
        await ref.read(transcriptionProvider.notifier).start(id);
      } catch (_) {
        // Sin modelo instalado: el usuario podrá transcribir desde el detalle.
      }
    }
    if (!mounted) return;
    context.pushReplacement('/meeting/$id');
  }

  Future<void> _discard() async {
    if (!await confirm(context, context.l10n.discardRecordingQ,
        ok: context.l10n.discard, destructive: true)) {
      return;
    }
    await ref.read(recorderProvider.notifier).discard();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final st = ref.watch(recorderProvider);
    final paused = st.phase == RecPhase.paused;
    final cs = Theme.of(context).colorScheme;
    if (!st.active && st.phase != RecPhase.stopping) {
      return Scaffold(
          appBar: AppBar(),
          body: Center(child: Text(st.error ?? l.emptyRecordings)));
    }
    final meeting = st.meetingId == null
        ? null
        : ref.watch(_meetingProvider(st.meetingId!)).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(meeting?.title ?? l.recording),
        actions: [
          IconButton(
              tooltip: l.discard,
              onPressed: _discard,
              icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _PulseDot(active: !paused),
                  const SizedBox(width: 8),
                  Text(paused ? l.paused : l.recording,
                      style: TextStyle(
                          color: paused ? Colors.orange : NoteliaColors.recording,
                          fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 8),
                Text(formatDuration(st.elapsed, forceHours: true),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w300,
                        fontFeatures: const [FontFeature.tabularFigures()])),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    child: WaveformView(levels: st.levels, active: !paused),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _RoundButton(
                      icon: Icons.bookmark_add_outlined,
                      label: l.addMarker,
                      onTap: () async {
                        await ref.read(recorderProvider.notifier).addMarker();
                        if (context.mounted) {
                          context.toast(l.markerAdded(formatDuration(st.elapsed)));
                        }
                      },
                    ),
                    _RoundButton(
                      big: true,
                      color: NoteliaColors.recording,
                      icon: Icons.stop_rounded,
                      label: l.stopAndSave,
                      onTap: st.phase == RecPhase.stopping ? null : _stop,
                    ),
                    _RoundButton(
                      icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      label: paused ? l.resume : l.pause,
                      onTap: () => paused
                          ? ref.read(recorderProvider.notifier).resume()
                          : ref.read(recorderProvider.notifier).pause(),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _note,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: l.quickNoteHint,
                    suffixIcon: IconButton(
                        tooltip: l.saveNote,
                        onPressed: _saveNote,
                        icon: const Icon(Icons.send)),
                  ),
                ),
                if (meeting != null)
                  StreamBuilder(
                    stream: ref.read(meetingRepoProvider).watchMarkers(meeting.id),
                    builder: (context, snap) {
                      final ms = snap.data ?? [];
                      if (ms.isEmpty) return const SizedBox();
                      return Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final m in ms)
                            Chip(
                                avatar: Icon(Icons.bookmark, size: 16, color: cs.primary),
                                label: Text(formatMs(m.positionMs))),
                        ]),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final _meetingProvider = StreamProvider.family(
    (ref, String id) => ref.watch(meetingRepoProvider).watch(id));

class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.active});
  final bool active;
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: widget.active ? Tween(begin: 0.3, end: 1.0).animate(_c) : const AlwaysStoppedAnimation(1),
        child: Icon(Icons.circle,
            size: 12,
            color: widget.active ? NoteliaColors.recording : Colors.orange),
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.big = false,
      this.color});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool big;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final size = big ? 84.0 : 60.0;
    return Column(children: [
      Material(
        color: color ?? cs.primaryContainer,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon,
                size: big ? 44 : 28,
                color: color != null ? Colors.white : cs.onPrimaryContainer),
          ),
        ),
      ),
      const SizedBox(height: 8),
      SizedBox(
        width: 110,
        child: Text(label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium),
      ),
    ]);
  }
}
