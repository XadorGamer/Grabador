import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/tiles.dart';
import '../home/home_screen.dart';
import '../recording/start_meeting.dart';

final _allMeetingsProvider =
    StreamProvider((ref) => ref.watch(meetingRepoProvider).watchAll());
final _trashedMeetingsProvider = StreamProvider(
    (ref) => ref.watch(meetingRepoProvider).watchAll(trashed: true));
final _trashedNotesProvider = StreamProvider(
    (ref) => ref.watch(noteRepoProvider).watchAll(trashed: true));
final _allDocsProvider =
    StreamProvider((ref) => ref.watch(documentRepoProvider).watchAll());

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _q = '';
  String? _project;
  bool _favOnly = false;
  String _sort = 'date';

  List<Meeting> _filter(List<Meeting> all) {
    var l = all.where((m) {
      if (_project != null && m.projectId != _project) return false;
      if (_favOnly && !m.favorite) return false;
      if (_q.isNotEmpty &&
          !m.title.toLowerCase().contains(_q.toLowerCase()) &&
          !m.participants.toLowerCase().contains(_q.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    l.sort((a, b) => switch (_sort) {
          'name' => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          'size' => b.audioBytes.compareTo(a.audioBytes),
          _ => b.startedAt.compareTo(a.startedAt),
        });
    return l;
  }

  Future<void> _meetingMenu(Meeting m, String action) async {
    final repo = ref.read(meetingRepoProvider);
    final l = context.l10n;
    switch (action) {
      case 'fav':
        await repo.update(m.id, MeetingsCompanion(favorite: Value(!m.favorite)));
      case 'rename':
        final t = await promptText(context, l.rename, initial: m.title);
        if (t != null && t.trim().isNotEmpty) {
          await repo.update(m.id, MeetingsCompanion(title: Value(t.trim())));
        }
      case 'project':
        final projects = ref.read(projectsProvider).value ?? [];
        if (!mounted) return;
        final pid = await showDialog<String>(
          context: context,
          builder: (c) => SimpleDialog(title: Text(l.moveTo), children: [
            SimpleDialogOption(
                onPressed: () => Navigator.pop(c, ''), child: Text(l.noProject)),
            for (final p in projects)
              SimpleDialogOption(
                  onPressed: () => Navigator.pop(c, p.id), child: Text(p.name)),
          ]),
        );
        if (pid != null) {
          await repo.update(
              m.id, MeetingsCompanion(projectId: Value(pid.isEmpty ? null : pid)));
        }
      case 'trash':
        await repo.moveToTrash(m.id);
        if (mounted) {
          context.toast(l.movedToTrash,
              action: SnackBarAction(label: l.undo, onPressed: () => repo.restore(m.id)));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final projects = ref.watch(projectsProvider).value ?? [];
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab.clamp(0, 2),
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.library),
          actions: [
            IconButton(
                tooltip: l.importFile,
                onPressed: () => showImportSheet(context, ref),
                icon: const Icon(Icons.upload_file)),
          ],
          bottom: TabBar(tabs: [
            Tab(text: l.meetings),
            Tab(text: l.documents),
            Tab(text: l.trash),
          ]),
        ),
        body: TabBarView(children: [
          // Reuniones
          Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                decoration: InputDecoration(
                    hintText: l.searchHint, prefixIcon: const Icon(Icons.search)),
                onChanged: (v) => setState(() => _q = v.trim()),
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  FilterChip(
                      label: Text(l.favorites),
                      selected: _favOnly,
                      onSelected: (v) => setState(() => _favOnly = v)),
                  const SizedBox(width: 8),
                  ChoiceChip(
                      label: Text(l.all),
                      selected: _project == null,
                      onSelected: (_) => setState(() => _project = null)),
                  for (final p in projects) ...[
                    const SizedBox(width: 8),
                    ChoiceChip(
                        avatar: CircleAvatar(backgroundColor: Color(p.color), radius: 5),
                        label: Text(p.name),
                        selected: _project == p.id,
                        onSelected: (_) => setState(() => _project = p.id)),
                  ],
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    tooltip: l.sortBy,
                    initialValue: _sort,
                    onSelected: (v) => setState(() => _sort = v),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'date', child: Text(l.sortDate)),
                      PopupMenuItem(value: 'name', child: Text(l.sortName)),
                      PopupMenuItem(value: 'size', child: Text(l.sortSize)),
                    ],
                    child: Chip(
                        avatar: const Icon(Icons.sort, size: 18),
                        label: Text(l.sortBy)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ref.watch(_allMeetingsProvider).when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('$e')),
                    data: (all) {
                      final list = _filter(all);
                      if (list.isEmpty) {
                        return ListView(padding: const EdgeInsets.all(16), children: [
                          EmptyHint(l.emptyRecordings, icon: Icons.mic_none)
                        ]);
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => MeetingTile(list[i],
                            trailing: PopupMenuButton<String>(
                              onSelected: (a) => _meetingMenu(list[i], a),
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                    value: 'fav',
                                    child: Text(list[i].favorite
                                        ? '★ ${l.favorite}'
                                        : l.favorite)),
                                PopupMenuItem(value: 'rename', child: Text(l.rename)),
                                PopupMenuItem(value: 'project', child: Text(l.moveTo)),
                                PopupMenuItem(value: 'trash', child: Text(l.delete)),
                              ],
                            )),
                      );
                    },
                  ),
            ),
          ]),
          // Documentos
          ref.watch(_allDocsProvider).when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('$e')),
                data: (docs) => docs.isEmpty
                    ? ListView(padding: const EdgeInsets.all(16), children: [
                        EmptyHint(l.emptyDocuments, icon: Icons.description_outlined)
                      ])
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => DocumentTile(docs[i],
                            trailing: IconButton(
                                tooltip: l.delete,
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => ref
                                    .read(documentRepoProvider)
                                    .delete(docs[i].id))),
                      ),
              ),
          // Papelera
          _TrashView(),
        ]),
      ),
    );
  }
}

class _TrashView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final meetings = ref.watch(_trashedMeetingsProvider).value ?? [];
    final notes = ref.watch(_trashedNotesProvider).value ?? [];
    if (meetings.isEmpty && notes.isEmpty) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        EmptyHint(l.trash, icon: Icons.delete_outline),
      ]);
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          icon: const Icon(Icons.delete_forever),
          label: Text(l.emptyTrash),
          onPressed: () async {
            if (!await confirm(context, '${l.emptyTrash}?',
                ok: l.deleteForever, destructive: true)) {
              return;
            }
            for (final m in meetings) {
              await ref.read(meetingRepoProvider).deleteForever(m.id);
            }
            for (final n in notes) {
              await ref.read(noteRepoProvider).deleteForever(n.id);
            }
          },
        ),
      ),
      for (final m in meetings)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: MeetingTile(m,
              onTap: () {},
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: l.restore,
                    icon: const Icon(Icons.restore),
                    onPressed: () => ref.read(meetingRepoProvider).restore(m.id)),
                IconButton(
                    tooltip: l.deleteForever,
                    icon: const Icon(Icons.delete_forever),
                    onPressed: () async {
                      if (await confirm(context, '${l.deleteForever}?',
                          destructive: true)) {
                        await ref.read(meetingRepoProvider).deleteForever(m.id);
                      }
                    }),
              ])),
        ),
      for (final n in notes)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: NoteTile(n,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: l.restore,
                    icon: const Icon(Icons.restore),
                    onPressed: () => ref.read(noteRepoProvider).restore(n.id)),
                IconButton(
                    tooltip: l.deleteForever,
                    icon: const Icon(Icons.delete_forever),
                    onPressed: () => ref.read(noteRepoProvider).deleteForever(n.id)),
              ])),
        ),
    ]);
  }
}
