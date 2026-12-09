import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../core/ids.dart';
import '../../core/paths.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../ai/analysis_model.dart';
import '../ai/analysis_service.dart';
import 'doc_model.dart';
import 'docx_renderer.dart';
import 'pdf_renderer.dart';
import 'text_renderers.dart';

enum ExportFormat { pdf, docx, md, txt }

extension ExportFormatX on ExportFormat {
  String get ext => name;
  String get mime => switch (this) {
        ExportFormat.pdf => 'application/pdf',
        ExportFormat.docx =>
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        ExportFormat.md => 'text/markdown',
        ExportFormat.txt => 'text/plain',
      };
}

final documentServiceProvider = Provider((ref) => DocumentService(ref));

class DocumentService {
  DocumentService(this.ref);
  final Ref ref;

  static DocFonts? _fonts;
  static Future<DocFonts> fonts() async => _fonts ??= DocFonts(
        regular: await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
        bold: await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
        italic: await rootBundle.load('assets/fonts/NotoSans-Italic.ttf'),
        boldItalic: await rootBundle.load('assets/fonts/NotoSans-BoldItalic.ttf'),
        serifRegular: await rootBundle.load('assets/fonts/NotoSerif-Regular.ttf'),
        serifBold: await rootBundle.load('assets/fonts/NotoSerif-Bold.ttf'),
      );

  MeetingRepository get _meetings => ref.read(meetingRepoProvider);

  /// Reúne todos los datos estructurados de una reunión.
  Future<DocSource> sourceFor(String meetingId,
      {MeetingAnalysis? analysis}) async {
    final m = (await _meetings.get(meetingId))!;
    final a = analysis ??
        await _meetings.latestAnalysis(meetingId).then(
            (x) => x == null ? null : MeetingAnalysis.decode(x.json));
    final segs = await loadTSegs(_meetings, meetingId);
    final tasks = (await ref.read(taskRepoProvider).all(meetingId: meetingId))
        .where((t) => t.approved)
        .toList();
    final notes = await (ref.read(databaseProvider).select(
            ref.read(databaseProvider).notes)
          ..where((n) => n.meetingId.equals(meetingId) & n.deletedAt.isNull()))
        .get();
    final markers = await _meetings.markers(meetingId);
    String projectName = '';
    if (m.projectId != null) {
      final db = ref.read(databaseProvider);
      final pr = await (db.select(db.projects)
            ..where((x) => x.id.equals(m.projectId!)))
          .getSingleOrNull();
      projectName = pr?.name ?? '';
    }
    return DocSource(
      meetingTitle: m.title,
      startedAt: m.startedAt,
      endedAt: m.endedAt,
      durationMs: m.durationMs,
      location: m.location,
      projectName: projectName,
      meetingType: m.meetingType,
      participants: Participant.listFrom(m.participants)
          .map((p) => (p.name, p.role))
          .toList(),
      analysis: a,
      plan: tasks
          .map((t) => PlanRow(
              t.title,
              t.assignee,
              t.dueDate != null ? isoDate(t.dueDate!) : t.dueText,
              t.priority,
              t.status))
          .toList(),
      transcript: segs
          .map((s) => TranscriptLine(formatMs(s.startMs), s.speaker, s.text))
          .toList(),
      markers: markers.map((x) => (x.positionMs, x.label)).toList(),
      notes: notes
          .map((n) => [n.title, n.body].where((e) => e.trim().isNotEmpty).join('\n'))
          .where((e) => e.isNotEmpty)
          .toList(),
    );
  }

  Future<Uint8List> render(DocModel doc, ExportFormat f) async => switch (f) {
        ExportFormat.pdf => await renderPdf(doc, await fonts()),
        ExportFormat.docx => renderDocx(doc),
        ExportFormat.md => Uint8List.fromList(utf8.encode(renderMarkdown(doc))),
        ExportFormat.txt => Uint8List.fromList(utf8.encode(renderPlainText(doc))),
      };

  String fileName(DocModel doc, DocType type, ExportFormat f, int version,
      {String? project}) {
    final s = DocStrings(doc.language);
    final parts = [
      s.fileStem(type),
      safeFileName(project?.isNotEmpty == true ? project! : doc.title, maxLength: 40),
      isoDate(doc.createdAt ?? DateTime.now()),
      if (version > 1) 'v$version',
    ];
    return '${parts.join('_')}.${f.ext}';
  }

  /// Genera y guarda el documento en la biblioteca (nueva versión, sin
  /// borrar las anteriores). Devuelve la ruta absoluta.
  Future<String> saveToLibrary(String? meetingId, DocModel doc, DocType type,
      ExportFormat f, {String? project}) async {
    final repo = ref.read(documentRepoProvider);
    final version = await repo.nextVersion(meetingId, '${type.name}.${f.ext}');
    final bytes = await render(doc, f);
    final name = fileName(doc, type, f, version, project: project);
    final dir = p.join(AppPaths.instance.documentsDir, meetingId ?? 'general');
    await Directory(dir).create(recursive: true);
    final path = p.join(dir, name);
    await File(path).writeAsBytes(bytes, flush: true);
    await repo.add(DocumentsCompanion.insert(
      id: newId(),
      meetingId: Value(meetingId),
      docType: '${type.name}.${f.ext}',
      title: doc.title,
      format: f.ext,
      path: AppPaths.instance.rel(path),
      sizeBytes: Value(bytes.length),
      version: Value(version),
      createdAt: DateTime.now(),
    ));
    return path;
  }

  /// "Guardar como": selector del sistema (SAF en Android, diálogo en
  /// Windows). Devuelve la ruta elegida o null si se canceló.
  Future<String?> saveAs(Uint8List bytes, String name, String mime) async {
    final ext = p.extension(name).replaceFirst('.', '');
    final uri = await FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: mime,
      windowsOptions: WindowsOptions(saveExtensions: [ext]),
      linuxOptions: LinuxOptions(saveExtensions: [ext]),
    );
    return uri?.toString();
  }

  Future<void> share(Uint8List bytes, String name, String mime,
      {String? subject}) async {
    final tmp = File(p.join(AppPaths.instance.tempDir, name));
    await tmp.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(tmp.path, mimeType: mime, name: name)],
      subject: subject,
    ));
  }

  Future<void> printPdf(Uint8List pdf, String name) =>
      Printing.layoutPdf(onLayout: (_) async => pdf, name: name);

  // --- Exportaciones especiales ---

  Future<(String name, Uint8List bytes)> transcriptSubtitles(
      String meetingId, String format) async {
    final m = (await _meetings.get(meetingId))!;
    final segs = await loadTSegs(_meetings, meetingId);
    final timed =
        segs.map((s) => TimedText(s.startMs, s.endMs, s.text, s.speaker)).toList();
    final text = format == 'vtt' ? renderVtt(timed) : renderSrt(timed);
    return (
      '${safeFileName(m.title)}_${isoDate(m.startedAt)}.$format',
      Uint8List.fromList(utf8.encode(text))
    );
  }

  Future<(String name, Uint8List bytes)> tasksCsv(
      List<Task> tasks, String lang) async {
    final s = DocStrings(lang);
    final en = lang == 'en';
    final headers = [
      ...s.planHeaders,
      en ? 'Description' : 'Descripción',
      en ? 'Source (mm:ss)' : 'Origen (mm:ss)',
    ];
    final rows = [
      for (var i = 0; i < tasks.length; i++)
        [
          '${i + 1}',
          tasks[i].title,
          tasks[i].assignee.isEmpty ? s.notSpecified : tasks[i].assignee,
          tasks[i].dueDate != null
              ? isoDate(tasks[i].dueDate!)
              : (tasks[i].dueText.isEmpty ? s.notSpecified : tasks[i].dueText),
          s.priority(tasks[i].priority),
          s.status(tasks[i].status),
          tasks[i].description,
          tasks[i].sourceMs == null ? '' : formatMs(tasks[i].sourceMs!),
        ]
    ];
    return (
      '${en ? 'Tasks' : 'Tareas'}_${isoDate(DateTime.now())}.csv',
      Uint8List.fromList(utf8.encode(renderTasksCsv(headers, rows)))
    );
  }
}
