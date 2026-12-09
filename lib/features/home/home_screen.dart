import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/paths.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import '../../widgets/tiles.dart';
import '../library/importer.dart';
import '../recording/recorder_service.dart';
import '../recording/start_meeting.dart';

final recentMeetingsProvider = StreamProvider(
    (ref) => ref.watch(meetingRepoProvider).watchAll(limit: 5));
final recentDocsProvider = StreamProvider(
    (ref) => ref.watch(documentRepoProvider).watchAll(limit: 4));
final allNotesProvider =
    StreamProvider((ref) => ref.watch(noteRepoProvider).watchAll());
final approvedTasksProvider =
    StreamProvider((ref) => ref.watch(taskRepoProvider).watchAll());
final storageUsageProvider =
    FutureProvider((ref) => AppPaths.instance.usage());

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();
  String _query = '';

  String _greeting(BuildContext context) {
    final h = DateTime.now().hour;
    final l = context.l10n;
    final g = h < 12
        ? l.greetingMorning
        : h < 20
            ? l.greetingAfternoon
            : l.greetingEvening;
    final name = ref.read(settingsProvider).userName.trim();
    return name.isEmpty ? g : '$g, $name';
  }

  Future<void> _newNote({bool dictate = false}) async {
    final id = await ref.read(noteRepoProvider).create();
    if (mounted) context.push('/note/$id${dictate ? '?dictate=1' : ''}');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final meetings = ref.watch(recentMeetingsProvider).value ?? [];
    final docs = ref.watch(recentDocsProvider).value ?? [];
    final notes = (ref.watch(allNotesProvider).value ?? []).take(4).toList();
    final tasks = (ref.watch(approvedTasksProvider).value ?? [])
        .where((t) =>
            t.status == TaskStatus.pending || t.status == TaskStatus.inProgress)
        .take(5)
        .toList();
    final projects = ref.watch(projectsProvider).value ?? [];
    final rec = ref.watch(recorderProvider);
    final wide = context.isWide;

    final quick = [
      (Icons.note_add_outlined, l.newNote, () => _newNote()),
      (Icons.keyboard_voice_outlined, l.dictateNote, () => _newNote(dictate: true)),
      (Icons.upload_file_outlined, l.importFile, () => showImportSheet(context, ref)),
      (Icons.auto_awesome_outlined, l.aiAssistant, () => context.push('/assistant')),
    ];

    final left = <Widget>[
      SectionHeader(l.recentRecordings,
          action: l.seeAll, onAction: () => context.go('/library')),
      if (meetings.isEmpty) EmptyHint(l.emptyRecordings, icon: Icons.mic_none),
      for (final m in meetings)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: MeetingTile(m)),
      SectionHeader(l.recentDocuments,
          action: l.seeAll, onAction: () => context.go('/library?tab=1')),
      if (docs.isEmpty) EmptyHint(l.emptyDocuments, icon: Icons.description_outlined),
      for (final d in docs)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: DocumentTile(d)),
    ];
    final right = <Widget>[
      SectionHeader(l.pendingTasks,
          action: l.seeAll, onAction: () => context.go('/tasks')),
      if (tasks.isEmpty) EmptyHint(l.emptyTasks, icon: Icons.task_alt),
      for (final t in tasks)
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: CheckboxListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            value: false,
            title: Text(t.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text([
              if (t.assignee.isNotEmpty) t.assignee,
              if (t.dueDate != null) formatDate(t.dueDate!, context.localeName)
              else if (t.dueText.isNotEmpty) t.dueText,
            ].join(' · ')),
            onChanged: (_) =>
                ref.read(taskRepoProvider).setStatus(t.id, TaskStatus.done),
          ),
        ),
      SectionHeader(l.recentNotes,
          action: l.seeAll, onAction: () => context.go('/notes')),
      if (notes.isEmpty) EmptyHint(l.emptyNotes, icon: Icons.sticky_note_2_outlined),
      for (final n in notes)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: NoteTile(n)),
      SectionHeader(l.projects),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final p in projects)
          ActionChip(
            avatar: CircleAvatar(backgroundColor: Color(p.color), radius: 6),
            label: Text(p.name),
            onPressed: () => context.go('/library?project=${p.id}'),
          ),
        ActionChip(
          avatar: const Icon(Icons.add, size: 18),
          label: Text(l.newProject),
          onPressed: () async {
            final name = await promptText(context, l.projectName);
            if (name != null && name.trim().isNotEmpty) {
              await ref.read(projectRepoProvider).create(
                  name.trim(),
                  NoteliaColors.speakers[projects.length % NoteliaColors.speakers.length]
                      .toARGB32());
            }
          },
        ),
      ]),
      const SizedBox(height: 16),
      const _StorageCard(),
    ];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 16, vertical: 16),
          children: [
            Text(_greeting(context),
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(l.homeSubtitle,
                style: TextStyle(color: Theme.of(context).colorScheme.outline)),
            const SizedBox(height: 16),
            TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: l.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() {
                              _search.clear();
                              _query = '';
                            })),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
            if (_query.length >= 2) _SearchResults(query: _query),
            const SizedBox(height: 16),
            _HeroRecord(
              active: rec.active,
              onTap: rec.active
                  ? () => context.push('/record')
                  : () => showStartMeetingSheet(context, ref),
              onQuick: rec.active
                  ? null
                  : () => showStartMeetingSheet(context, ref, quick: true),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: wide ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: wide ? 3.2 : 2.6,
              children: [
                for (final q in quick)
                  Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: q.$3,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(children: [
                          Icon(q.$1, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(q.$2,
                                  maxLines: 2,
                                  style: const TextStyle(fontWeight: FontWeight.w600))),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
            if (wide)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: Column(children: left)),
                const SizedBox(width: 24),
                Expanded(flex: 2, child: Column(children: right)),
              ])
            else ...[
              ...left,
              ...right,
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroRecord extends StatelessWidget {
  const _HeroRecord({required this.active, required this.onTap, this.onQuick});
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onQuick;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [NoteliaColors.violet, Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle),
                child: Icon(active ? Icons.graphic_eq : Icons.mic,
                    color: Colors.white, size: 34),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(active ? l.recording : l.newMeeting,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(active ? l.stopAndSave : l.startRecording,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                  ],
                ),
              ),
              if (onQuick != null)
                IconButton.filled(
                  tooltip: l.recordNow,
                  style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: NoteliaColors.recording),
                  onPressed: onQuick,
                  icon: const Icon(Icons.fiber_manual_record),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _StorageCard extends ConsumerWidget {
  const _StorageCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(storageUsageProvider).value;
    final total = usage?.values.fold<int>(0, (a, b) => a + b) ?? 0;
    final audio = usage?['audio'] ?? 0;
    final models = usage?['models'] ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.storage_outlined),
            const SizedBox(width: 8),
            Text(context.l10n.storage,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: total == 0 ? 0 : (audio + models) / total,
            ),
          ),
          const SizedBox(height: 8),
          Text(context.l10n.storageUsed(formatBytes(total))),
          Text('${context.l10n.audio}: ${formatBytes(audio)} · ${context.l10n.models}: ${formatBytes(models)}',
              style: TextStyle(color: Theme.of(context).colorScheme.outline, fontSize: 12)),
        ]),
      ),
    );
  }
}

class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.query});
  final String query;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder(
      future: Future.wait([
        ref.read(meetingRepoProvider).search(query),
        ref.read(noteRepoProvider).search(query),
      ]),
      builder: (context, snap) {
        if (!snap.hasData) return const LinearProgressIndicator();
        final meetings = snap.data![0] as List<Meeting>;
        final notes = snap.data![1] as List<Note>;
        if (meetings.isEmpty && notes.isEmpty) {
          return Padding(
              padding: const EdgeInsets.all(12),
              child: Text(context.l10n.noResults));
        }
        return Column(children: [
          const SizedBox(height: 8),
          for (final m in meetings.take(8))
            Padding(
                padding: const EdgeInsets.only(bottom: 6), child: MeetingTile(m)),
          for (final n in notes.take(8))
            Padding(
                padding: const EdgeInsets.only(bottom: 6), child: NoteTile(n)),
        ]);
      },
    );
  }
}

/// Hoja para importar audio/vídeo o documentos.
Future<void> showImportSheet(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final kind = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
            leading: const Icon(Icons.audio_file_outlined),
            title: Text(l.importAudio),
            subtitle: const Text('MP3, WAV, M4A, FLAC, OGG, MP4, MOV, MKV…'),
            onTap: () => Navigator.pop(c, 'media')),
        ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(l.importDocument),
            onTap: () => Navigator.pop(c, 'doc')),
      ]),
    ),
  );
  if (kind == null || !context.mounted) return;
  final files = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: kind == 'media'
        ? {...importAudioExtensions, ...importVideoExtensions}.toList()
        : importDocExtensions,
  );
  final path = files.firstOrNull?.path;
  if (path == null || !context.mounted) return;
  context.toast(l.importing);
  try {
    final importer = ref.read(importerProvider);
    if (kind == 'media') {
      final id = await importer.importMedia(path);
      if (context.mounted) {
        context.toast(l.importDone);
        context.push('/meeting/$id');
      }
    } else {
      final id = await importer.importDocument(path);
      if (context.mounted) context.push('/note/$id');
    }
  } on ImportException catch (e) {
    if (!context.mounted) return;
    context.toast(switch (e.code) {
      'unsupported' => l.importUnsupported(e.detail),
      'too_large' => l.importTooLarge,
      'decoder_missing' => l.importNoDecoder,
      'empty' => l.importEmpty,
      _ => l.importCorrupt,
    });
  } catch (e) {
    if (context.mounted) context.toast(l.error(e.toString()));
  }
}
