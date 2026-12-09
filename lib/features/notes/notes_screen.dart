import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/tiles.dart';

final _notesProvider = StreamProvider.family((ref, String view) => ref
    .watch(noteRepoProvider)
    .watchAll(archived: view == 'archived', trashed: view == 'trash'));

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});
  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  String _view = 'active';
  String _q = '';
  bool _favOnly = false;

  Future<void> _create({bool dictate = false}) async {
    final id = await ref.read(noteRepoProvider).create();
    if (mounted) context.push('/note/$id${dictate ? '?dictate=1' : ''}');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final all = ref.watch(_notesProvider(_view)).value ?? [];
    final notes = all.where((n) {
      if (_favOnly && !n.favorite) return false;
      if (_q.isEmpty) return true;
      final q = _q.toLowerCase();
      return n.title.toLowerCase().contains(q) || n.body.toLowerCase().contains(q);
    }).toList();
    final repo = ref.read(noteRepoProvider);
    final wide = context.isWide;

    Widget tile(Note n) => NoteTile(
          n,
          trailing: _view == 'trash'
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      tooltip: l.restore,
                      onPressed: () => repo.restore(n.id),
                      icon: const Icon(Icons.restore)),
                  IconButton(
                      tooltip: l.deleteForever,
                      onPressed: () async {
                        if (await confirm(context, '${l.deleteForever}?', destructive: true)) {
                          await repo.deleteForever(n.id);
                        }
                      },
                      icon: const Icon(Icons.delete_forever_outlined)),
                ])
              : (n.pinned ? const Icon(Icons.push_pin, size: 18) : null),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.navNotes)),
      floatingActionButton: _view == 'trash'
          ? null
          : FloatingActionButton.extended(
              heroTag: 'newNote',
              onPressed: _create,
              icon: const Icon(Icons.note_add_outlined),
              label: Text(l.newNote),
            ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
        TextField(
          decoration: InputDecoration(hintText: l.searchHint, prefixIcon: const Icon(Icons.search)),
          onChanged: (v) => setState(() => _q = v.trim()),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ChoiceChip(
              label: Text(l.all),
              selected: _view == 'active',
              onSelected: (_) => setState(() => _view = 'active')),
          ChoiceChip(
              label: Text(l.archived),
              selected: _view == 'archived',
              onSelected: (_) => setState(() => _view = 'archived')),
          ChoiceChip(
              label: Text(l.trash),
              selected: _view == 'trash',
              onSelected: (_) => setState(() => _view = 'trash')),
          FilterChip(
              avatar: const Icon(Icons.star, size: 16),
              label: Text(l.favorites),
              selected: _favOnly,
              onSelected: (v) => setState(() => _favOnly = v)),
          ActionChip(
              avatar: const Icon(Icons.mic, size: 16),
              label: Text(l.dictateNote),
              onPressed: () => _create(dictate: true)),
        ]),
        const SizedBox(height: 10),
        if (notes.isEmpty) EmptyHint(l.emptyNotes, icon: Icons.sticky_note_2_outlined),
        if (wide)
          GridView.extent(
            maxCrossAxisExtent: 520,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 4.2,
            children: [for (final n in notes) tile(n)],
          )
        else
          for (final n in notes) tile(n),
      ]),
    );
  }
}
