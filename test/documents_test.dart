import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notelia_ai/features/ai/analysis_model.dart';
import 'package:notelia_ai/features/documents/doc_model.dart';
import 'package:notelia_ai/features/documents/docx_renderer.dart';
import 'package:notelia_ai/features/documents/pdf_renderer.dart';
import 'package:notelia_ai/features/documents/text_renderers.dart';
import 'package:xml/xml.dart';

ByteData _font(String f) =>
    ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync());

DocSource sampleSource({int tasks = 60, int lines = 400}) {
  final a = MeetingAnalysis(
    title: 'Revisión de presupuesto — Proyecto Atlas',
    objective: 'Revisar el presupuesto y aprobar el diseño.',
    executiveSummary:
        'Se revisó el presupuesto del año. Se aprobó la propuesta de diseño. María enviará el informe antes del viernes 15 de diciembre. Ñandú & Cía. "pidió" <más> información.',
    detailedSummary: 'Párrafo uno con acentos: áéíóú ÁÉÍÓÚ ñÑ ü ¿? ¡!\n\nPárrafo dos.',
    topics: [Topic(title: 'Presupuesto', summary: 'Se discutió el gasto.', timestampMs: 65000)],
    decisions: [RefItem(text: 'Aprobar el diseño', timestampMs: 120000, quote: 'Decidimos aprobar la propuesta', verified: true)],
    proposals: [RefItem(text: 'Contratar un diseñador externo', verified: false)],
    tasks: [
      for (var i = 0; i < tasks; i++)
        RefItem(text: 'Tarea número $i con descripción larga para comprobar el ajuste de línea dentro de la celda de la tabla del plan de acción', owner: i.isEven ? 'María' : '', due: i % 3 == 0 ? '15/12/2026' : '', priority: 'alta')
    ],
    openQuestions: [RefItem(text: '¿Quién aprueba el gasto?', verified: true, timestampMs: 300000)],
    extras: [ExtraSection('Glosario', [RefItem(text: 'CAPEX — gasto de capital')])],
    conclusions: 'Reunión productiva.',
    generator: 'llm:ollama/qwen3',
  );
  return DocSource(
    meetingTitle: 'Reunión Atlas',
    startedAt: DateTime(2026, 12, 9, 10, 0),
    endedAt: DateTime(2026, 12, 9, 11, 15),
    durationMs: 4500000,
    location: 'Google Meet',
    projectName: 'Atlas',
    participants: [('María López', 'Directora'), ('José Núñez', '')],
    analysis: a,
    transcript: [
      for (var i = 0; i < lines; i++)
        TranscriptLine('${i ~/ 60}:${(i % 60).toString().padLeft(2, '0')}', i.isEven ? 'Interlocutor 1' : 'Interlocutor 2', 'Línea $i de la transcripción con acentos: canción, corazón, año.')
    ],
    markers: [(65000, 'Momento clave'), (90000, '')],
    notes: ['Nota manual: revisar contrato.'],
  );
}

void main() {
  final out = Platform.environment['NOTELIA_DOC_OUT'];
  final fonts = DocFonts(
      regular: _font('NotoSans-Regular.ttf'),
      bold: _font('NotoSans-Bold.ttf'),
      italic: _font('NotoSans-Italic.ttf'),
      boldItalic: _font('NotoSans-BoldItalic.ttf'),
      serifRegular: _font('NotoSerif-Regular.ttf'),
      serifBold: _font('NotoSerif-Bold.ttf'));

  for (final type in DocType.values) {
    test('render $type in all formats', () async {
      final opts = DocOptions(type: type, orgName: 'Empresa Ñandú S.A.', minutesNumber: '2026-014');
      if (type == DocType.detailedReport) opts.sections.add('transcript');
      final doc = buildDocument(sampleSource(), opts);
      final pdf = await renderPdf(doc, fonts);
      expect(String.fromCharCodes(pdf.sublist(0, 5)), '%PDF-');
      final docx = renderDocx(doc);
      final zip = ZipDecoder().decodeBytes(docx);
      for (final f in zip.files.where((f) => f.name.endsWith('.xml') || f.name.endsWith('.rels'))) {
        // Todos los XML deben ser válidos.
        XmlDocument.parse(String.fromCharCodes(f.content as List<int>).isEmpty ? '<a/>' : utf8Decode(f.content as List<int>));
      }
      final md = renderMarkdown(doc);
      final txt = renderPlainText(doc);
      expect(md, contains(doc.title));
      expect(txt, contains(doc.title));
      if (out != null) {
        final stem = '$out/${type.name}';
        File('$stem.pdf').writeAsBytesSync(pdf);
        File('$stem.docx').writeAsBytesSync(docx);
        File('$stem.md').writeAsStringSync(md);
        File('$stem.txt').writeAsStringSync(txt);
      }
    });
  }

  test('letter size, serif, english', () async {
    final opts = DocOptions(type: DocType.minutes, language: 'en',
        style: const DocStyle(pageSize: 'letter', serif: true, color: 0xFF0F766E));
    final doc = buildDocument(sampleSource(tasks: 5), opts);
    final pdf = await renderPdf(doc, fonts);
    final docx = renderDocx(doc);
    if (out != null) {
      File('$out/letter_en.pdf').writeAsBytesSync(pdf);
      File('$out/letter_en.docx').writeAsBytesSync(docx);
    }
    expect(DocStrings('en').section('decisions'), 'Decisions');
  });

  test('srt/vtt/csv', () {
    final segs = [TimedText(0, 1500, 'Hola, ¿qué tal?', 'Ana'), TimedText(3723004, 3725000, 'Fin')];
    final srt = renderSrt(segs);
    expect(srt, contains('00:00:00,000 --> 00:00:01,500'));
    expect(srt, contains('01:02:03,004'));
    expect(renderVtt(segs), startsWith('WEBVTT'));
    expect(renderVtt(segs), contains('01:02:03.004'));
    final csv = renderTasksCsv(['a', 'b'], [['x,y', 'comillas "q"']]);
    expect(csv, contains('"x,y","comillas ""q"""'));
  });
}

String utf8Decode(List<int> b) => const Utf8Codec().decode(b);
