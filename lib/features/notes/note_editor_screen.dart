import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import '../../widgets/markdown_view.dart';
import '../ai/providers.dart';
import '../meetings/analysis_view.dart';
import 'dictation.dart';
import 'note_ai.dart';

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, required this.noteId, this.dictate = false});
  final String noteId;
  final bool dictate;
  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _bodyFocus = FocusNode();
  Note? _note;
  Meeting? _meeting;
  bool _preview = false;
  bool _dirty = false;
  bool _savedFlash = false;
  Timer? _debounce;

  Dictation? _dictation;
  bool _listening = false;
  bool _transcribing = false;
  double _level = 0;
  StreamSubscription<double>? _levelSub;

  bool _aiBusy = false;

  NoteRepository get _repo => ref.read(noteRepoProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final n = await _repo.get(widget.noteId);
    if (!mounted) return;
    Meeting? m;
    if (n?.meetingId != null) m = await ref.read(meetingRepoProvider).get(n!.meetingId!);
    if (!mounted) return;
    setState(() {
      _note = n;
      _meeting = m;
      _title.text = n?.title ?? '';
      _body.text = n?.body ?? '';
      _preview = (n?.body.isNotEmpty ?? false) && !widget.dictate;
    });
    _title.addListener(_onChanged);
    _body.addListener(_onChanged);
    if (widget.dictate) WidgetsBinding.instance.addPostFrameCallback((_) => _toggleDictation());
  }

  void _onChanged() {
    _dirty = true;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), _save);
  }

  Future<void> _save() async {
    if (!_dirty || _note == null) return;
    _dirty = false;
    await _repo.update(_note!.id,
        NotesCompanion(title: Value(_title.text.trim()), body: Value(_body.text)));
    if (mounted) {
      setState(() => _savedFlash = true);
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) setState(() => _savedFlash = false);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    // Guardado final sin depender del widget.
    if (_dirty && _note != null) {
      _repo.update(_note!.id,
          NotesCompanion(title: Value(_title.text.trim()), body: Value(_body.text)));
    }
    _levelSub?.cancel();
    _dictation?.cancel();
    _dictation?.dispose();
    _title.dispose();
    _body.dispose();
    _bodyFocus.dispose();
    super.dispose();
  }

  // --- Edición ---

  void _insert(String text, {bool block = false}) {
    final sel = _body.selection;
    final t = _body.text;
    final start = sel.isValid ? sel.start : t.length;
    final end = sel.isValid ? sel.end : t.length;
    var ins = text;
    if (block && start > 0 && t[start - 1] != '\n') ins = '\n$ins';
    _body.value = TextEditingValue(
      text: t.replaceRange(start, end, ins),
      selection: TextSelection.collapsed(offset: start + ins.length),
    );
  }

  void _wrap(String left, [String? right]) {
    right ??= left;
    final sel = _body.selection;
    final t = _body.text;
    if (!sel.isValid) return _insert('$left$right');
    final inner = t.substring(sel.start, sel.end);
    _body.value = TextEditingValue(
      text: t.replaceRange(sel.start, sel.end, '$left$inner$right'),
      selection: TextSelection(
          baseOffset: sel.start + left.length,
          extentOffset: sel.start + left.length + inner.length),
    );
  }

  void _linePrefix(String prefix) {
    final sel = _body.selection;
    final t = _body.text;
    final pos = sel.isValid ? sel.start : t.length;
    final lineStart = t.lastIndexOf('\n', pos - 1 < 0 ? 0 : pos - 1) + 1;
    final fixedStart = pos == 0 ? 0 : lineStart;
    _body.value = TextEditingValue(
      text: t.replaceRange(fixedStart, fixedStart, prefix),
      selection: TextSelection.collapsed(offset: pos + prefix.length),
    );
  }

  void _toggleCheck(int line) {
    final lines = _body.text.split('\n');
    final l = lines[line];
    lines[line] = l.contains('[ ]')
        ? l.replaceFirst('[ ]', '[x]')
        : l.replaceFirst(RegExp(r'\[[xX]\]'), '[ ]');
    _body.text = lines.join('\n');
  }

  // --- Dictado ---

  Future<void> _toggleDictation() async {
    final l = context.l10n;
    if (_transcribing) return;
    if (!_listening) {
      _dictation ??= Dictation();
      try {
        await _dictation!.start(deviceId: ref.read(settingsProvider).inputDeviceId);
        _levelSub = _dictation!.levels.stream.listen((v) {
          if (mounted) setState(() => _level = v);
        });
        setState(() {
          _listening = true;
          _preview = false;
        });
      } on DictationException {
        if (mounted) context.toast(l.micPermissionDenied);
      } catch (e) {
        if (mounted) context.toast(l.error(e.toString()));
      }
      return;
    }
    setState(() {
      _listening = false;
      _transcribing = true;
    });
    await _levelSub?.cancel();
    try {
      final text = await _dictation!.stopAndTranscribe(ref.read(settingsProvider));
      if (text.isNotEmpty) {
        final needsSpace = _body.text.isNotEmpty &&
            !_body.text.endsWith(' ') &&
            !_body.text.endsWith('\n');
        _insert('${needsSpace ? ' ' : ''}$text');
      }
    } on DictationException catch (e) {
      if (!mounted) return;
      if (e.code == 'no_model') {
        context.toast(l.noModelInstalled,
            action: SnackBarAction(label: l.goToModels, onPressed: () => context.push('/models')));
      } else {
        context.toast(l.error(e.code));
      }
    } catch (e) {
      if (mounted) context.toast(l.error(e.toString()));
    } finally {
      if (mounted) setState(() => _transcribing = false);
    }
  }

  // --- IA ---

  String _aiLabel(NoteAiAction a) {
    final l = context.l10n;
    return switch (a) {
      NoteAiAction.improve => l.aiImprove,
      NoteAiAction.fixSpelling => l.aiFixSpelling,
      NoteAiAction.summarize => l.aiSummarize,
      NoteAiAction.expand => l.aiExpand,
      NoteAiAction.translate => l.aiTranslate,
      NoteAiAction.organize => l.aiOrganize,
      NoteAiAction.toTasks => l.aiToTasks,
    };
  }

  Future<void> _runAi(NoteAiAction action) async {
    final l = context.l10n;
    final settings = ref.read(settingsProvider);
    if (settings.aiProvider == 'extractive') {
      context.toast(l.aiNeedsModel,
          action: SnackBarAction(label: l.settings, onPressed: () => context.go('/settings')));
      return;
    }
    final sel = _body.selection;
    final hasSel = sel.isValid && !sel.isCollapsed;
    final source = hasSel ? _body.text.substring(sel.start, sel.end) : _body.text;
    if (source.trim().isEmpty) return;
    final ok = await askCloudConsent(context, ref);
    if (ok != true || !mounted) return;
    final lang = settings.localeCode ?? context.localeName;
    setState(() => _aiBusy = true);
    String result;
    try {
      final client = await buildLlmClient(settings, ref.read(secretStoreProvider));
      if (client == null) return;
      result = await runNoteAi(client, action, source, lang);
    } catch (e) {
      if (mounted) context.toast(aiErrorText(context, e));
      return;
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
    if (!mounted) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${l.aiResult} · ${_aiLabel(action)}'),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(child: SelectableText(result)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.discard)),
          if (action == NoteAiAction.toTasks)
            TextButton(onPressed: () => Navigator.pop(c, 'tasks'), child: Text(l.approveAll)),
          TextButton(onPressed: () => Navigator.pop(c, 'insert'), child: Text(l.insert)),
          FilledButton(onPressed: () => Navigator.pop(c, 'replace'), child: Text(l.replace)),
        ],
      ),
    );
    if (choice == null) return;
    if (choice == 'tasks') {
      final tasks = ref.read(taskRepoProvider);
      final re = RegExp(r'^\s*[-*]\s+\[[ xX]\]\s+(.+)$');
      var n = 0;
      for (final line in result.split('\n')) {
        final m = re.firstMatch(line);
        if (m == null) continue;
        await tasks.create(TasksCompanion(
          title: Value(m.group(1)!.trim()),
          meetingId: Value(_note?.meetingId),
          sourceQuote: Value(m.group(1)!.trim()),
        ));
        n++;
      }
      if (mounted) context.toast('${l.tasks}: $n');
      return;
    }
    if (choice == 'replace') {
      if (hasSel) {
        _body.value = TextEditingValue(
          text: _body.text.replaceRange(sel.start, sel.end, result),
          selection: TextSelection.collapsed(offset: sel.start + result.length),
        );
      } else {
        _body.text = result;
      }
    } else {
      _body.selection = TextSelection.collapsed(offset: hasSel ? sel.end : _body.text.length);
      _insert('\n\n$result\n', block: true);
    }
    setState(() => _preview = false);
  }

  Future<void> _menu(String v) async {
    final l = context.l10n;
    final n = _note!;
    switch (v) {
      case 'pin':
        await _repo.update(n.id, NotesCompanion(pinned: Value(!n.pinned)));
      case 'fav':
        await _repo.update(n.id, NotesCompanion(favorite: Value(!n.favorite)));
      case 'archive':
        await _repo.update(n.id, NotesCompanion(archived: Value(!n.archived)));
      case 'trash':
        await _save();
        await _repo.trash(n.id);
        if (mounted) {
          context.pop();
          context.toast(l.movedToTrash);
        }
        return;
    }
    final fresh = await _repo.get(n.id);
    if (mounted) setState(() => _note = fresh);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final n = _note;
    if (n == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    return PopScope(
      onPopInvokedWithResult: (_, _) => _save(),
      child: Scaffold(
        appBar: AppBar(
          title: AnimatedOpacity(
            opacity: _savedFlash ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            child: Text(l.saved, style: TextStyle(color: cs.outline, fontSize: 14)),
          ),
          actions: [
            IconButton(
              tooltip: _preview ? l.edit : l.preview2,
              icon: Icon(_preview ? Icons.edit_outlined : Icons.visibility_outlined),
              onPressed: () => setState(() => _preview = !_preview),
            ),
            PopupMenuButton<NoteAiAction>(
              tooltip: l.aiAssistant,
              icon: _aiBusy
                  ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome),
              enabled: !_aiBusy,
              onSelected: _runAi,
              itemBuilder: (_) => [
                for (final a in NoteAiAction.values)
                  PopupMenuItem(value: a, child: Text(_aiLabel(a))),
              ],
            ),
            PopupMenuButton<String>(
              onSelected: _menu,
              itemBuilder: (_) => [
                PopupMenuItem(value: 'pin', child: Text(n.pinned ? l.unpin : l.pin)),
                PopupMenuItem(
                    value: 'fav',
                    child: Text(n.favorite ? '${l.favorite} ✓' : l.favorite)),
                PopupMenuItem(
                    value: 'archive', child: Text(n.archived ? l.unarchive : l.archive)),
                PopupMenuItem(value: 'trash', child: Text(l.delete)),
              ],
            ),
          ],
        ),
        body: Column(children: [
          if (_meeting != null)
            Material(
              color: cs.primaryContainer.withValues(alpha: 0.4),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.graphic_eq),
                title: Text(l.linkedMeeting(_meeting!.title)),
                subtitle: n.positionMs == null ? null : Text(formatMs(n.positionMs!)),
                onTap: () => context.push('/meeting/${_meeting!.id}?tab=2'),
              ),
            ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
                  TextField(
                    controller: _title,
                    style: Theme.of(context).textTheme.headlineSmall,
                    decoration: InputDecoration(
                      hintText: l.noteTitle,
                      border: InputBorder.none,
                      filled: false,
                    ),
                  ),
                  Text(formatDateTime(n.updatedAt, context.localeName),
                      style: TextStyle(color: cs.outline, fontSize: 12)),
                  const SizedBox(height: 12),
                  if (_preview)
                    GestureDetector(
                      onDoubleTap: () => setState(() => _preview = false),
                      child: _body.text.trim().isEmpty
                          ? Text(l.noteBodyHint, style: TextStyle(color: cs.outline))
                          : MarkdownView(_body.text, onToggleCheck: _toggleCheck),
                    )
                  else
                    TextField(
                      controller: _body,
                      focusNode: _bodyFocus,
                      maxLines: null,
                      minLines: 12,
                      keyboardType: TextInputType.multiline,
                      style: const TextStyle(height: 1.5),
                      decoration: InputDecoration(
                        hintText: l.noteBodyHint,
                        border: InputBorder.none,
                        filled: false,
                      ),
                    ),
                ]),
              ),
            ),
          ),
          if (_listening || _transcribing)
            Container(
              color: cs.errorContainer.withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(children: [
                Icon(_listening ? Icons.mic : Icons.hourglass_top, color: cs.error),
                const SizedBox(width: 10),
                Expanded(child: Text(_listening ? l.dictationHint : l.transcribingShort)),
                if (_listening)
                  SizedBox(
                    width: 80,
                    child: LinearProgressIndicator(value: (_level * 4).clamp(0.0, 1.0)),
                  )
                else
                  const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              ]),
            ),
          if (!_preview) _toolbar(),
        ]),
        floatingActionButton: FloatingActionButton(
          heroTag: 'dictate',
          tooltip: l.dictation,
          backgroundColor: _listening ? cs.error : null,
          foregroundColor: _listening ? cs.onError : null,
          onPressed: _transcribing ? null : _toggleDictation,
          child: Icon(_listening ? Icons.stop : Icons.mic),
        ),
      ),
    );
  }

  Widget _toolbar() {
    final cs = Theme.of(context).colorScheme;
    Widget b(IconData i, VoidCallback f, String tip) =>
        IconButton(tooltip: tip, icon: Icon(i, size: 20), onPressed: f);
    return Material(
      color: cs.surfaceContainer,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(right: 80),
          child: Row(children: [
            b(Icons.title, () => _linePrefix('## '), 'H2'),
            b(Icons.format_bold, () => _wrap('**'), 'B'),
            b(Icons.format_italic, () => _wrap('*'), 'I'),
            b(Icons.format_list_bulleted, () => _linePrefix('- '), '•'),
            b(Icons.format_list_numbered, () => _linePrefix('1. '), '1.'),
            b(Icons.check_box_outlined, () => _linePrefix('- [ ] '), '☐'),
            b(Icons.format_quote, () => _linePrefix('> '), '>'),
            b(Icons.code, () => _wrap('`'), '`'),
            b(Icons.access_time, () => _insert(formatDateTime(DateTime.now(), context.localeName)), '⏱'),
          ]),
        ),
      ),
    );
  }
}
