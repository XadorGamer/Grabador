import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/paths.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import '../../widgets/task_tile.dart';
import '../../widgets/tiles.dart';
import '../documents/document_service.dart';
import '../recording/start_meeting.dart';
import 'analysis_view.dart';
import 'audio_player_bar.dart';
import 'transcript_view.dart';

final meetingProvider = StreamProvider.family(
    (ref, String id) => ref.watch(meetingRepoProvider).watch(id));
final meetingNotesProvider = StreamProvider.family((ref, String id) =>
    ref.watch(noteRepoProvider).watchAll(meetingId: id));
final meetingTasksProvider = StreamProvider.family((ref, String id) =>
    ref.watch(taskRepoProvider).watchAll(approved: null, meetingId: id));
final meetingDocsProvider = StreamProvider.family((ref, String id) =>
    ref.watch(documentRepoProvider).watchAll(meetingId: id));

class MeetingDetailScreen extends ConsumerWidget {
  const MeetingDetailScreen(
      {super.key, required this.meetingId, this.initialTab = 0});
  final String meetingId;
  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(meetingProvider(meetingId));
    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(appBar: AppBar(), body: Center(child: Text('$e'))),
      data: (m) => m == null
          ? Scaffold(appBar: AppBar(), body: Center(child: Text(context.l10n.noResults)))
          : _MeetingBody(meeting: m, initialTab: initialTab),
    );
  }
}

class _MeetingBody extends ConsumerWidget {
  const _MeetingBody({required this.meeting, required this.initialTab});
  final Meeting meeting;
  final int initialTab;

  Future<void> _menu(BuildContext context, WidgetRef ref, String v) async {
    final l = context.l10n;
    final repo = ref.read(meetingRepoProvider);
    final m = meeting;
    switch (v) {
      case 'info':
        await showMeetingInfoEditor(context, ref, m);
      case 'srt':
      case 'vtt':
        final (name, bytes) =
            await ref.read(documentServiceProvider).transcriptSubtitles(m.id, v);
        final path = await ref
            .read(documentServiceProvider)
            .saveAs(bytes, name, v == 'vtt' ? 'text/vtt' : 'application/x-subrip');
        if (path != null && context.mounted) context.toast(l.savedTo(path));
      case 'assistant':
        context.push('/assistant?meeting=${m.id}');
      case 'trash':
        if (await confirm(context, l.moveToTrashQ, destructive: true)) {
          await repo.moveToTrash(m.id);
          if (context.mounted) {
            context.pop();
            context.toast(l.movedToTrash);
          }
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final m = meeting;
    final audio = m.audioPath == null ? null : AppPaths.instance.abs(m.audioPath!);
    final hasAudio = audio != null && File(audio).existsSync();
    final player = hasAudio ? ref.watch(playerProvider(audio)) : null;
    final markers = ref.watch(markersProvider(m.id)).value ?? [];
    final wide = context.isWide;

    final transcript = TranscriptView(meeting: m, player: player);
    final summary = AnalysisView(meeting: m, player: player);
    final notes = _NotesTab(meeting: m, player: player);
    final tasks = _TasksTab(meeting: m);
    final docs = _DocsTab(meeting: m);

    final appBar = AppBar(
      title: InkWell(
        onTap: () async {
          final v = await promptText(context, l.rename, initial: m.title);
          if (v != null && v.trim().isNotEmpty) {
            await ref
                .read(meetingRepoProvider)
                .update(m.id, MeetingsCompanion(title: Value(v.trim())));
          }
        },
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            '${formatDateTime(m.startedAt, context.localeName)} · ${formatMs(m.durationMs)} · ${modeLabel(context, m.mode)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ]),
      ),
      actions: [
        IconButton(
          tooltip: l.favorite,
          icon: Icon(m.favorite ? Icons.star : Icons.star_border,
              color: m.favorite ? Colors.amber.shade700 : null),
          onPressed: () => ref
              .read(meetingRepoProvider)
              .update(m.id, MeetingsCompanion(favorite: Value(!m.favorite))),
        ),
        PopupMenuButton<String>(
          onSelected: (v) => _menu(context, ref, v),
          itemBuilder: (_) => [
            PopupMenuItem(value: 'info', child: Text(l.meetingInfo)),
            PopupMenuItem(value: 'assistant', child: Text(l.aiAssistant)),
            PopupMenuItem(value: 'srt', child: Text('${l.exportSubtitles} (SRT)')),
            PopupMenuItem(value: 'vtt', child: Text('${l.exportSubtitles} (VTT)')),
            PopupMenuItem(value: 'trash', child: Text(l.delete)),
          ],
        ),
      ],
    );

    final playerBar = player == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: AudioPlayerBar(
                controller: player,
                knownDurationMs: m.durationMs,
                markers: markers.map((e) => e.positionMs).toList()),
          );

    if (wide) {
      final rightTab = (initialTab - 1).clamp(0, 3);
      return Scaffold(
        appBar: appBar,
        body: Column(children: [
          playerBar,
          Expanded(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                flex: 5,
                child: Column(children: [
                  ListTile(
                      dense: true,
                      title: Text(l.tabTranscript,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                  Expanded(child: transcript),
                ]),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                flex: 4,
                child: DefaultTabController(
                  length: 4,
                  initialIndex: rightTab,
                  child: Column(children: [
                    TabBar(tabs: [
                      Tab(text: l.tabSummary),
                      Tab(text: l.tabNotes),
                      Tab(text: l.tabTasks),
                      Tab(text: l.tabDocuments),
                    ]),
                    Expanded(child: TabBarView(children: [summary, notes, tasks, docs])),
                  ]),
                ),
              ),
            ]),
          ),
        ]),
      );
    }

    return DefaultTabController(
      length: 5,
      initialIndex: initialTab.clamp(0, 4),
      child: Scaffold(
        appBar: appBar,
        body: Column(children: [
          playerBar,
          TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
            Tab(text: l.tabTranscript),
            Tab(text: l.tabSummary),
            Tab(text: l.tabNotes),
            Tab(text: l.tabTasks),
            Tab(text: l.tabDocuments),
          ]),
          Expanded(
              child: TabBarView(children: [transcript, summary, notes, tasks, docs])),
        ]),
      ),
    );
  }
}

/// Edición de los datos de la reunión (título, participantes, lugar...).
Future<void> showMeetingInfoEditor(
    BuildContext context, WidgetRef ref, Meeting m) async {
  final l = context.l10n;
  final title = TextEditingController(text: m.title);
  final participants = TextEditingController(
      text: Participant.listFrom(m.participants)
          .map((p) => p.role.isEmpty ? p.name : '${p.name}: ${p.role}')
          .join(', '));
  final location = TextEditingController(text: m.location);
  final objective = TextEditingController(text: m.objective);
  final type = TextEditingController(text: m.meetingType == 'import' ? '' : m.meetingType);
  final custom = TextEditingController(text: m.customInstructions);
  String mode = m.mode;
  String? projectId = m.projectId;
  final projects = await ref.read(projectsProvider.future);
  if (!context.mounted) return;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(
      builder: (c, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(c).bottom + 20),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.meetingInfo, style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(controller: title, decoration: InputDecoration(labelText: l.meetingName)),
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(
              initialValue: projects.any((p) => p.id == projectId) ? projectId : null,
              decoration: InputDecoration(labelText: l.project),
              items: [
                DropdownMenuItem(value: null, child: Text(l.noProject)),
                for (final p in projects) DropdownMenuItem(value: p.id, child: Text(p.name)),
              ],
              onChanged: (v) => setS(() => projectId = v),
            ),
            const SizedBox(height: 10),
            TextField(
                controller: participants,
                decoration: InputDecoration(
                    labelText: l.participants, helperText: l.participantsHint)),
            const SizedBox(height: 10),
            TextField(controller: location, decoration: InputDecoration(labelText: l.location)),
            const SizedBox(height: 10),
            TextField(
                controller: objective,
                maxLines: 2,
                decoration: InputDecoration(labelText: l.objective)),
            const SizedBox(height: 10),
            TextField(controller: type, decoration: InputDecoration(labelText: l.meetingType)),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: meetingModes.contains(mode) ? mode : 'business',
              decoration: InputDecoration(labelText: l.processingMode),
              items: [
                for (final md in meetingModes)
                  DropdownMenuItem(value: md, child: Text(modeLabel(c, md))),
              ],
              onChanged: (v) => setS(() => mode = v ?? mode),
            ),
            const SizedBox(height: 10),
            TextField(
                controller: custom,
                maxLines: 3,
                decoration: InputDecoration(labelText: l.customInstructions)),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
          ]),
        ),
      ),
    ),
  );
  if (ok != true) return;
  final parts = participants.text
      .split(RegExp(r'[,;\n]'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .map((e) {
    final i = e.indexOf(':');
    return i < 0
        ? Participant(e, '')
        : Participant(e.substring(0, i).trim(), e.substring(i + 1).trim());
  }).toList();
  await ref.read(meetingRepoProvider).update(
      m.id,
      MeetingsCompanion(
        title: Value(title.text.trim().isEmpty ? m.title : title.text.trim()),
        projectId: Value(projectId),
        participants: Value(Participant.listTo(parts)),
        location: Value(location.text.trim()),
        objective: Value(objective.text.trim()),
        meetingType: Value(m.meetingType == 'import' && type.text.trim().isEmpty
            ? 'import'
            : type.text.trim()),
        mode: Value(mode),
        customInstructions: Value(custom.text.trim()),
      ));
}

class _NotesTab extends ConsumerWidget {
  const _NotesTab({required this.meeting, this.player});
  final Meeting meeting;
  final PlayerController? player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final notes = ref.watch(meetingNotesProvider(meeting.id)).value ?? [];
    return ListView(padding: const EdgeInsets.all(16), children: [
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.tonalIcon(
          onPressed: () async {
            final id = await ref.read(noteRepoProvider).create(
                title: meeting.title,
                meetingId: meeting.id,
                positionMs: player?.position.value.inMilliseconds);
            if (context.mounted) context.push('/note/$id');
          },
          icon: const Icon(Icons.note_add_outlined),
          label: Text(l.newNote),
        ),
      ),
      const SizedBox(height: 8),
      if (notes.isEmpty) EmptyHint(l.emptyNotes, icon: Icons.sticky_note_2_outlined),
      for (final n in notes) NoteTile(n),
    ]);
  }
}

class _TasksTab extends ConsumerWidget {
  const _TasksTab({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final all = ref.watch(meetingTasksProvider(meeting.id)).value ?? [];
    final suggested = all.where((t) => !t.approved).toList();
    final approved = all.where((t) => t.approved).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.tonalIcon(
          onPressed: () => showTaskEditor(context, ref, meetingId: meeting.id),
          icon: const Icon(Icons.add_task),
          label: Text(l.newTask),
        ),
        if (approved.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () async {
              final svc = ref.read(documentServiceProvider);
              final (name, bytes) = await svc.tasksCsv(
                  approved, ref.read(settingsProvider).localeCode ?? context.localeName);
              final path = await svc.saveAs(bytes, name, 'text/csv');
              if (path != null && context.mounted) context.toast(l.savedTo(path));
            },
            icon: const Icon(Icons.table_view_outlined),
            label: Text(l.exportCsv),
          ),
      ]),
      if (suggested.isNotEmpty) ...[
        SectionHeader(l.suggestedTasks(suggested.length),
            action: l.approveAll,
            onAction: () async {
              for (final t in suggested) {
                await ref.read(taskRepoProvider).approve(t.id);
              }
            }),
        Text(l.suggestedTasksHint,
            style: TextStyle(color: Theme.of(context).colorScheme.outline, fontSize: 12)),
        const SizedBox(height: 6),
        for (final t in suggested) TaskTile(t, showMeeting: false),
      ],
      SectionHeader(l.tasks),
      if (approved.isEmpty) EmptyHint(l.emptyTasks, icon: Icons.task_alt),
      for (final t in approved) TaskTile(t, showMeeting: false),
    ]);
  }
}

class _DocsTab extends ConsumerWidget {
  const _DocsTab({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final docs = ref.watch(meetingDocsProvider(meeting.id)).value ?? [];
    return ListView(padding: const EdgeInsets.all(16), children: [
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => context.push('/meeting/${meeting.id}/document'),
          icon: const Icon(Icons.description_outlined),
          label: Text(l.generateDocument),
        ),
      ),
      const SizedBox(height: 8),
      if (docs.isEmpty) EmptyHint(l.emptyDocuments, icon: Icons.description_outlined),
      for (final d in docs) DocumentTile(d),
    ]);
  }
}
