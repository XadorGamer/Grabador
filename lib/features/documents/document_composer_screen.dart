import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';

import '../../core/ids.dart';
import '../../core/paths.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import '../ai/analysis_service.dart';
import '../meetings/analysis_view.dart';
import 'doc_model.dart';
import 'document_service.dart';
import 'pdf_renderer.dart';
import 'text_renderers.dart';

const docColors = [
  0xFF7C3AED, // violeta Notelia
  0xFF1E3A8A, // azul marino
  0xFF0F766E, // verde azulado
  0xFF334155, // gris pizarra
  0xFFB91C1C, // rojo
  0xFF111827, // negro
];

String docTypeLabel(BuildContext context, DocType t) {
  final l = context.l10n;
  return switch (t) {
    DocType.minutes => l.docMinutes,
    DocType.executiveSummary => l.docExecutive,
    DocType.detailedReport => l.docDetailed,
    DocType.transcript => l.docTranscript,
    DocType.agreements => l.docAgreements,
    DocType.actionPlan => l.docActionPlan,
    DocType.followUp => l.docFollowUp,
    DocType.academicNotes => l.docAcademic,
    DocType.requirements => l.docRequirements,
    DocType.custom => l.docCustom,
  };
}

final docTemplatesProvider = StreamProvider((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.docTemplates)
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();
});

class DocumentComposerScreen extends ConsumerStatefulWidget {
  const DocumentComposerScreen({super.key, required this.meetingId});
  final String meetingId;
  @override
  ConsumerState<DocumentComposerScreen> createState() =>
      _DocumentComposerScreenState();
}

class _DocumentComposerScreenState extends ConsumerState<DocumentComposerScreen> {
  DocSource? _src;
  late DocOptions _o;
  final _title = TextEditingController();
  final _org = TextEditingController();
  final _number = TextEditingController();
  final _header = TextEditingController();
  final _footer = TextEditingController();
  Uint8List? _pdf;
  int _gen = 0;
  bool _rendering = false;
  bool _busy = false;
  Timer? _debounce;
  String? _error;

  DocumentService get _svc => ref.read(documentServiceProvider);

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _o = DocOptions(
      type: DocType.minutes,
      language: s.localeCode ?? 'es',
      orgName: s.orgName,
      style: DocStyle(color: s.docColor, pageSize: s.pageSize),
    );
    _org.text = s.orgName;
    if (s.logoPath != null) {
      final f = File(AppPaths.instance.abs(s.logoPath!));
      if (f.existsSync()) _o.logo = f.readAsBytesSync();
    }
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ref.read(settingsProvider).localeCode == null) {
      _o.language = context.localeName == 'en' ? 'en' : 'es';
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [_title, _org, _number, _header, _footer]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final src = await _svc.sourceFor(widget.meetingId);
      if (!mounted) return;
      setState(() {
        _src = src;
        if (src.analysis == null) {
          _o.type = DocType.transcript;
          _o.sections = defaultSections(DocType.transcript);
        }
      });
      _render();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  DocModel _doc() {
    _o.title = _title.text.trim();
    _o.orgName = _org.text.trim();
    _o.minutesNumber = _number.text.trim();
    _o.style = DocStyle(
      color: _o.style.color,
      pageSize: _o.style.pageSize,
      serif: _o.style.serif,
      pageNumbers: _o.style.pageNumbers,
      headerText: _header.text.trim(),
      footerText: _footer.text.trim(),
    );
    return buildDocument(_src!, _o);
  }

  void _changed() {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _render);
  }

  Future<void> _render() async {
    if (_src == null) return;
    final doc = _doc();
    final gen = ++_gen;
    setState(() => _rendering = true);
    try {
      final fonts = await DocumentService.fonts();
      // Los documentos largos (transcripciones de horas) se generan fuera
      // del hilo de la interfaz.
      final bytes = await renderPdfInBackground(doc, fonts);
      if (!mounted || gen != _gen) return;
      setState(() {
        _pdf = bytes;
        _rendering = false;
      });
    } catch (e) {
      if (mounted && gen == _gen) {
        setState(() {
          _rendering = false;
          _error = e.toString();
        });
        debugPrint('PDF preview failed: $e');
      }
    }
  }

  String get _project => _src?.projectName ?? '';

  Future<void> _run(Future<void> Function() f) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) context.toast(context.l10n.error(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveLibrary(ExportFormat f) => _run(() async {
        final path = await _svc.saveToLibrary(widget.meetingId, _doc(), _o.type, f,
            project: _project);
        if (mounted) context.toast(context.l10n.savedTo(p.basename(path)));
      });

  Future<void> _saveAs(ExportFormat f) => _run(() async {
        final doc = _doc();
        final bytes = await _svc.render(doc, f);
        final name = _svc.fileName(doc, _o.type, f, 1, project: _project);
        final path = await _svc.saveAs(bytes, name, f.mime);
        if (path != null && mounted) context.toast(context.l10n.savedTo(path));
      });

  Future<void> _share(ExportFormat f) => _run(() async {
        final doc = _doc();
        final bytes = await _svc.render(doc, f);
        await _svc.share(bytes, _svc.fileName(doc, _o.type, f, 1, project: _project),
            f.mime, subject: doc.title);
      });

  Future<void> _print() => _run(() async {
        final doc = _doc();
        final bytes = _pdf ?? await _svc.render(doc, ExportFormat.pdf);
        await _svc.printPdf(bytes, _svc.fileName(doc, _o.type, ExportFormat.pdf, 1));
      });

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: renderMarkdown(_doc())));
    if (mounted) context.toast(context.l10n.copied);
  }

  Future<void> _regenerate() => _run(() async {
        final useCloud = await askCloudConsent(context, ref);
        if (useCloud == null) return;
        await ref
            .read(analysisProvider.notifier)
            .analyze(widget.meetingId, forceExtractive: !useCloud);
        await _load();
      });

  Future<void> _pickLogo() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['png', 'jpg', 'jpeg']);
    final path = files.firstOrNull?.path;
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    final dest = p.join(AppPaths.instance.attachmentsDir, 'logo${p.extension(path).toLowerCase()}');
    await File(dest).writeAsBytes(bytes, flush: true);
    await ref.read(settingsProvider.notifier).patch({'logoPath': AppPaths.instance.rel(dest)});
    _o.logo = bytes;
    _changed();
  }

  Map<String, dynamic> _templateJson() => {
        'type': _o.type.name,
        'sections': _o.sections.toList(),
        'language': _o.language,
        'orgName': _org.text.trim(),
        'includeTimestamps': _o.includeTimestamps,
        'includeQuotes': _o.includeQuotes,
        'color': _o.style.color,
        'pageSize': _o.style.pageSize,
        'serif': _o.style.serif,
        'pageNumbers': _o.style.pageNumbers,
        'headerText': _header.text.trim(),
        'footerText': _footer.text.trim(),
      };

  void _applyTemplate(String json) {
    final j = jsonDecode(json) as Map<String, dynamic>;
    setState(() {
      _o.type = DocType.values.firstWhere((t) => t.name == j['type'], orElse: () => _o.type);
      _o.sections = ((j['sections'] as List?) ?? []).cast<String>().toSet();
      _o.language = (j['language'] ?? _o.language).toString();
      _org.text = (j['orgName'] ?? '').toString();
      _o.includeTimestamps = j['includeTimestamps'] != false;
      _o.includeQuotes = j['includeQuotes'] == true;
      _header.text = (j['headerText'] ?? '').toString();
      _footer.text = (j['footerText'] ?? '').toString();
      _o.style = DocStyle(
        color: (j['color'] as num?)?.toInt() ?? _o.style.color,
        pageSize: (j['pageSize'] ?? 'a4').toString(),
        serif: j['serif'] == true,
        pageNumbers: j['pageNumbers'] != false,
      );
    });
    _changed();
  }

  Future<void> _saveTemplate() async {
    final l = context.l10n;
    final name = await promptText(context, l.templateName,
        initial: docTypeLabel(context, _o.type));
    if (name == null || name.trim().isEmpty) return;
    final db = ref.read(databaseProvider);
    await db.into(db.docTemplates).insert(DocTemplatesCompanion.insert(
        id: newId(),
        name: name.trim(),
        json: jsonEncode(_templateJson()),
        createdAt: DateTime.now()));
    if (mounted) context.toast(l.templateSaved);
  }

  void _setStyle({int? color, String? pageSize, bool? serif, bool? pageNumbers}) {
    _o.style = DocStyle(
      color: color ?? _o.style.color,
      pageSize: pageSize ?? _o.style.pageSize,
      serif: serif ?? _o.style.serif,
      pageNumbers: pageNumbers ?? _o.style.pageNumbers,
    );
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final wide = context.isWide;
    if (_src == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.generateDocument)),
        body: Center(
            child: _error == null
                ? const CircularProgressIndicator()
                : Text(l.error(_error!))),
      );
    }

    final actions = _actionsBar();
    final options = _options();
    final preview = _preview();

    if (wide) {
      return Scaffold(
        appBar: AppBar(title: Text(l.generateDocument), actions: [_templatesMenu()]),
        body: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(width: 400, child: options),
          const VerticalDivider(width: 1),
          Expanded(child: Column(children: [actions, Expanded(child: preview)])),
        ]),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.generateDocument),
          actions: [_templatesMenu()],
          bottom: TabBar(tabs: [Tab(text: l.options), Tab(text: l.preview)]),
        ),
        body: TabBarView(children: [
          options,
          Column(children: [actions, Expanded(child: preview)]),
        ]),
      ),
    );
  }

  Widget _templatesMenu() {
    final l = context.l10n;
    final templates = ref.watch(docTemplatesProvider).value ?? [];
    return PopupMenuButton<String>(
      tooltip: l.templates,
      icon: const Icon(Icons.bookmarks_outlined),
      onSelected: (v) async {
        if (v == '__save') return _saveTemplate();
        if (v.startsWith('__del:')) {
          final db = ref.read(databaseProvider);
          await (db.delete(db.docTemplates)..where((t) => t.id.equals(v.substring(6)))).go();
          return;
        }
        final t = templates.firstWhere((t) => t.id == v);
        _applyTemplate(t.json);
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: '__save', child: Text(l.saveTemplate)),
        if (templates.isNotEmpty) const PopupMenuDivider(),
        for (final t in templates)
          PopupMenuItem(
            value: t.id,
            child: Row(children: [
              Expanded(child: Text(t.name)),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () {
                  Navigator.pop(context, '__del:${t.id}');
                },
              ),
            ]),
          ),
      ],
    );
  }

  Widget _actionsBar() {
    final l = context.l10n;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            if (_busy || _rendering)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            FilledButton.icon(
                onPressed: _busy ? null : () => _saveLibrary(ExportFormat.pdf),
                icon: const Icon(Icons.library_add_outlined),
                label: Text('${l.saveToLibrary} PDF')),
            const SizedBox(width: 6),
            FilledButton.tonalIcon(
                onPressed: _busy ? null : () => _saveLibrary(ExportFormat.docx),
                icon: const Icon(Icons.library_add_outlined),
                label: Text('${l.saveToLibrary} Word')),
            const SizedBox(width: 6),
            OutlinedButton.icon(
                onPressed: _busy ? null : () => _saveAs(ExportFormat.pdf),
                icon: const Icon(Icons.download),
                label: Text(l.downloadPdf)),
            const SizedBox(width: 6),
            OutlinedButton.icon(
                onPressed: _busy ? null : () => _saveAs(ExportFormat.docx),
                icon: const Icon(Icons.download),
                label: Text(l.downloadWord)),
            IconButton(
                tooltip: l.share,
                onPressed: _busy ? null : () => _share(ExportFormat.pdf),
                icon: const Icon(Icons.share)),
            IconButton(
                tooltip: l.print,
                onPressed: _busy ? null : _print,
                icon: const Icon(Icons.print_outlined)),
            IconButton(
                tooltip: l.copyContent,
                onPressed: _copy,
                icon: const Icon(Icons.copy_outlined)),
            IconButton(
                tooltip: l.editContent,
                onPressed: () => context.push('/meeting/${widget.meetingId}?tab=1'),
                icon: const Icon(Icons.edit_note)),
            IconButton(
                tooltip: l.regenerate,
                onPressed: _busy ? null : _regenerate,
                icon: const Icon(Icons.refresh)),
            PopupMenuButton<String>(
              tooltip: l.moreFormats,
              icon: const Icon(Icons.more_horiz),
              onSelected: (v) {
                switch (v) {
                  case 'md':
                    _saveAs(ExportFormat.md);
                  case 'txt':
                    _saveAs(ExportFormat.txt);
                  case 'md_lib':
                    _saveLibrary(ExportFormat.md);
                  case 'docx_share':
                    _share(ExportFormat.docx);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'md', child: Text('Markdown (.md)')),
                const PopupMenuItem(value: 'txt', child: Text('Texto (.txt)')),
                PopupMenuItem(value: 'md_lib', child: Text('${l.saveToLibrary} (.md)')),
                PopupMenuItem(value: 'docx_share', child: Text('${l.share} Word')),
              ],
            ),
          ]),
        ),
      ),
    );
  }

  Widget _preview() {
    if (_pdf == null) {
      return Center(
          child: _error != null && !_rendering
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(context.l10n.error(_error!)))
              : const CircularProgressIndicator());
    }
    return PdfPreview(
      key: ValueKey(_pdf.hashCode),
      build: (_) async => _pdf!,
      useActions: false,
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      allowPrinting: false,
      allowSharing: false,
      maxPageWidth: 760,
      loadingWidget: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _options() {
    final l = context.l10n;
    final strings = DocStrings(_o.language);
    final noAnalysis = _src!.analysis == null;
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (noAnalysis)
        Card(
          color: Theme.of(context).colorScheme.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(l.noAnalysisForDoc),
          ),
        ),
      DropdownButtonFormField<DocType>(
        initialValue: _o.type,
        decoration: InputDecoration(labelText: l.documentType),
        items: [
          for (final t in DocType.values)
            DropdownMenuItem(value: t, child: Text(docTypeLabel(context, t))),
        ],
        onChanged: (t) {
          if (t == null) return;
          _o.type = t;
          _o.sections = defaultSections(t);
          _changed();
        },
      ),
      const SizedBox(height: 12),
      TextField(
          controller: _title,
          decoration: InputDecoration(labelText: l.documentTitle, hintText: _src!.meetingTitle),
          onChanged: (_) => _changed()),
      const SizedBox(height: 12),
      TextField(
          controller: _org,
          decoration: InputDecoration(labelText: l.orgName),
          onChanged: (_) => _changed()),
      const SizedBox(height: 12),
      if (_o.type == DocType.minutes) ...[
        TextField(
            controller: _number,
            decoration: InputDecoration(labelText: l.minutesNumber),
            onChanged: (_) => _changed()),
        const SizedBox(height: 12),
      ],
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'es', label: Text('Español')),
          ButtonSegment(value: 'en', label: Text('English')),
        ],
        selected: {_o.language},
        onSelectionChanged: (s) {
          _o.language = s.first;
          _changed();
        },
      ),
      SectionHeader(l.sections),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final s in allSections)
          FilterChip(
            label: Text(strings.section(s)),
            selected: _o.sections.contains(s),
            onSelected: (v) {
              v ? _o.sections.add(s) : _o.sections.remove(s);
              _changed();
            },
          ),
      ]),
      SectionHeader(l.options),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.includeTimestamps),
        value: _o.includeTimestamps,
        onChanged: (v) {
          _o.includeTimestamps = v;
          _changed();
        },
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.includeQuotes),
        value: _o.includeQuotes,
        onChanged: (v) {
          _o.includeQuotes = v;
          _changed();
        },
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.includeTranscript),
        value: _o.sections.contains('transcript'),
        onChanged: (v) {
          v ? _o.sections.add('transcript') : _o.sections.remove('transcript');
          _changed();
        },
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.pageNumbers),
        value: _o.style.pageNumbers,
        onChanged: (v) => _setStyle(pageNumbers: v),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            initialValue: _o.style.pageSize,
            decoration: InputDecoration(labelText: l.pageSize),
            items: const [
              DropdownMenuItem(value: 'a4', child: Text('A4')),
              DropdownMenuItem(value: 'letter', child: Text('Carta / Letter')),
            ],
            onChanged: (v) => _setStyle(pageSize: v),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonFormField<bool>(
            initialValue: _o.style.serif,
            decoration: InputDecoration(labelText: l.font),
            items: [
              DropdownMenuItem(value: false, child: Text(l.fontSans)),
              DropdownMenuItem(value: true, child: Text(l.fontSerif)),
            ],
            onChanged: (v) => _setStyle(serif: v),
          ),
        ),
      ]),
      const SizedBox(height: 12),
      Text(l.color),
      const SizedBox(height: 6),
      Wrap(spacing: 10, children: [
        for (final c in docColors)
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _setStyle(color: c),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Color(c),
              child: _o.style.color == c
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
          ),
      ]),
      const SizedBox(height: 12),
      TextField(
          controller: _header,
          decoration: InputDecoration(labelText: l.headerText),
          onChanged: (_) => _changed()),
      const SizedBox(height: 12),
      TextField(
          controller: _footer,
          decoration: InputDecoration(labelText: l.footerText),
          onChanged: (_) => _changed()),
      const SizedBox(height: 12),
      Row(children: [
        Text(l.logo),
        const SizedBox(width: 12),
        if (_o.logo != null)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Image.memory(_o.logo!, height: 36),
          ),
        TextButton(onPressed: _pickLogo, child: Text(l.chooseLogo)),
        if (_o.logo != null)
          TextButton(
              onPressed: () async {
                await ref.read(settingsProvider.notifier).patch({'logoPath': null});
                _o.logo = null;
                _changed();
              },
              child: Text(l.removeLogo)),
      ]),
      const SizedBox(height: 24),
    ]);
  }
}

/// Función de nivel superior: el cierre enviado al isolate solo captura el
/// documento y las fuentes (un cierre creado dentro del State arrastraría
/// objetos de la interfaz que no se pueden enviar entre isolates).
Future<Uint8List> renderPdfInBackground(DocModel doc, DocFonts fonts) =>
    Isolate.run(() => renderPdf(doc, fonts));
