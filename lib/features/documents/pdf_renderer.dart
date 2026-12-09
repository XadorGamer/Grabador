import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'doc_model.dart';

/// Fuentes TrueType incrustadas (Noto, licencia OFL): garantizan acentos,
/// "ñ" y texto seleccionable/buscable en el PDF.
class DocFonts {
  DocFonts({
    required this.regular,
    required this.bold,
    required this.italic,
    required this.boldItalic,
    this.serifRegular,
    this.serifBold,
  });
  final ByteData regular;
  final ByteData bold;
  final ByteData italic;
  final ByteData boldItalic;
  final ByteData? serifRegular;
  final ByteData? serifBold;
}

Future<Uint8List> renderPdf(DocModel doc, DocFonts fonts) async {
  final s = DocStrings(doc.language);
  final useSerif = doc.style.serif && fonts.serifRegular != null;
  final base = pw.Font.ttf(useSerif ? fonts.serifRegular! : fonts.regular);
  final bold = pw.Font.ttf(useSerif ? fonts.serifBold! : fonts.bold);
  final italic = pw.Font.ttf(fonts.italic);
  final boldItalic = pw.Font.ttf(fonts.boldItalic);
  final accent = PdfColor.fromInt(doc.style.color);
  final muted = PdfColor.fromInt(0xFF64748B);
  final light = PdfColor.fromInt(0xFFF3F0FB);
  final border = PdfColor.fromInt(0xFFDDD8EA);

  final theme = pw.ThemeData.withFont(
      base: base, bold: bold, italic: italic, boldItalic: boldItalic);
  final format =
      doc.style.pageSize == 'letter' ? PdfPageFormat.letter : PdfPageFormat.a4;

  final pdf = pw.Document(
    title: doc.title,
    author: doc.orgName.isEmpty ? 'Notelia AI' : doc.orgName,
    creator: 'Notelia AI',
    subject: doc.subtitle,
    theme: theme,
  );

  const bodySize = 10.5;
  final body = pw.TextStyle(fontSize: bodySize, lineSpacing: 2.5);

  pw.Widget heading(HeadingBlock h) => pw.Padding(
        padding: pw.EdgeInsets.only(top: h.level == 1 ? 16 : 10, bottom: 6),
        child: h.level == 1
            ? pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 4),
                decoration: pw.BoxDecoration(
                    border: pw.Border(
                        bottom: pw.BorderSide(color: accent, width: 1.2))),
                child: pw.Text(h.text,
                    style: pw.TextStyle(
                        fontSize: 14, fontWeight: pw.FontWeight.bold, color: accent)),
              )
            : pw.Text(h.text,
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
      );

  List<pw.Widget> blockWidgets(DocBlock b) {
    switch (b) {
      case HeadingBlock():
        return [heading(b)];
      case ParagraphBlock():
        return [
          pw.Paragraph(
            text: b.text,
            textAlign: pw.TextAlign.justify,
            margin: const pw.EdgeInsets.only(bottom: 6),
            style: body.copyWith(
              fontStyle: b.italic ? pw.FontStyle.italic : null,
              color: b.muted ? muted : null,
              fontSize: b.muted ? 9.5 : bodySize,
            ),
          )
        ];
      case BulletsBlock():
        return [
          for (var i = 0; i < b.items.length; i++)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4, left: 4),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 16,
                    child: pw.Text(b.numbered ? '${i + 1}.' : '•',
                        style: body.copyWith(color: accent)),
                  ),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.RichText(
                          text: pw.TextSpan(style: body, children: [
                            if (b.items[i].timestamp != null)
                              pw.TextSpan(
                                  text: '[${b.items[i].timestamp}] ',
                                  style: pw.TextStyle(
                                      color: muted, fontSize: 9)),
                            pw.TextSpan(text: b.items[i].text),
                          ]),
                        ),
                        if (b.items[i].note != null)
                          pw.Text(b.items[i].note!,
                              style: pw.TextStyle(
                                  fontSize: 9,
                                  color: muted,
                                  fontStyle: pw.FontStyle.italic)),
                        if (b.items[i].flag)
                          pw.Text(s.needsReview,
                              style: pw.TextStyle(
                                  fontSize: 8.5,
                                  color: PdfColor.fromInt(0xFFB45309))),
                      ],
                    ),
                  ),
                ],
              ),
            )
        ];
      case KeyValueBlock():
        return [
          pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 8),
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
                color: light, borderRadius: pw.BorderRadius.circular(6)),
            child: pw.Table(
              columnWidths: const {
                0: pw.FlexColumnWidth(1),
                1: pw.FlexColumnWidth(2.4)
              },
              children: [
                for (final r in b.rows)
                  pw.TableRow(children: [
                    pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 2),
                        child: pw.Text(r.$1,
                            style: pw.TextStyle(
                                fontSize: 9.5,
                                fontWeight: pw.FontWeight.bold,
                                color: muted))),
                    pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 2),
                        child: pw.Text(r.$2, style: const pw.TextStyle(fontSize: 10))),
                  ])
              ],
            ),
          )
        ];
      case TableBlock():
        final flex = b.columnFlex ?? List.filled(b.headers.length, 1.0);
        return [
          pw.Table(
            border: pw.TableBorder.all(color: border, width: 0.6),
            columnWidths: {
              for (var i = 0; i < flex.length; i++) i: pw.FlexColumnWidth(flex[i])
            },
            children: [
              pw.TableRow(
                repeat: true,
                decoration: pw.BoxDecoration(color: accent),
                children: [
                  for (final h in b.headers)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Text(h,
                          style: pw.TextStyle(
                              fontSize: 9.5,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.white)),
                    )
                ],
              ),
              for (var r = 0; r < b.rows.length; r++)
                pw.TableRow(
                  decoration: pw.BoxDecoration(
                      color: r.isOdd ? light : PdfColors.white),
                  children: [
                    for (final c in b.rows[r])
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(c, style: const pw.TextStyle(fontSize: 9.5)),
                      )
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 8),
        ];
      case TranscriptBlock():
        return [
          for (final l in b.lines)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.RichText(
                text: pw.TextSpan(style: const pw.TextStyle(fontSize: 9.5), children: [
                  if (b.showTimestamps)
                    pw.TextSpan(
                        text: '[${l.timestamp}] ',
                        style: pw.TextStyle(color: muted, fontSize: 8.5)),
                  if (l.speaker.isNotEmpty)
                    pw.TextSpan(
                        text: '${l.speaker}: ',
                        style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold, color: accent)),
                  pw.TextSpan(text: l.text),
                ]),
              ),
            )
        ];
      case SignaturesBlock():
        return [
          pw.Wrap(
            spacing: 28,
            runSpacing: 28,
            children: [
              for (final r in b.roles)
                pw.Container(
                  width: 200,
                  padding: const pw.EdgeInsets.only(top: 30),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(height: 0.8, color: PdfColors.grey700),
                      pw.SizedBox(height: 3),
                      pw.Text(r.$2.isEmpty ? ' ' : r.$2,
                          style: const pw.TextStyle(fontSize: 9.5)),
                      pw.Text(r.$1,
                          style: pw.TextStyle(fontSize: 8.5, color: muted)),
                    ],
                  ),
                ),
            ],
          )
        ];
      case PageBreakBlock():
        return [pw.NewPage()];
    }
  }

  final logo = doc.logo == null ? null : pw.MemoryImage(doc.logo!);

  pdf.addPage(pw.MultiPage(
    pageFormat: format,
    margin: const pw.EdgeInsets.fromLTRB(56, 48, 56, 48),
    maxPages: 2000,
    header: (ctx) {
      if (ctx.pageNumber == 1) return pw.SizedBox();
      return pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 6),
        margin: const pw.EdgeInsets.only(bottom: 10),
        decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: border, width: 0.5))),
        child: pw.Row(children: [
          pw.Expanded(
              child: pw.Text(
                  doc.style.headerText.isNotEmpty ? doc.style.headerText : doc.title,
                  maxLines: 1,
                  style: pw.TextStyle(fontSize: 8.5, color: muted))),
          if (doc.orgName.isNotEmpty)
            pw.Text(doc.orgName, style: pw.TextStyle(fontSize: 8.5, color: muted)),
        ]),
      );
    },
    footer: (ctx) => pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Row(children: [
        pw.Expanded(
          child: pw.Text(
              doc.style.footerText.isNotEmpty ? doc.style.footerText : s.generatedWith,
              style: pw.TextStyle(fontSize: 8, color: muted)),
        ),
        if (doc.style.pageNumbers)
          pw.Text('${s.page} ${ctx.pageNumber} ${s.of} ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: muted)),
      ]),
    ),
    build: (ctx) => [
      // Portada / encabezado del documento
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (doc.orgName.isNotEmpty)
                  pw.Text(doc.orgName.toUpperCase(),
                      style: pw.TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          color: muted,
                          fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text(doc.subtitle,
                    style: pw.TextStyle(fontSize: 11, color: accent)),
                pw.SizedBox(height: 2),
                pw.Text(doc.title,
                    style: pw.TextStyle(
                        fontSize: 20, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
          if (logo != null)
            pw.Container(
                width: 80,
                height: 50,
                alignment: pw.Alignment.topRight,
                child: pw.Image(logo, fit: pw.BoxFit.contain)),
        ],
      ),
      pw.SizedBox(height: 6),
      pw.Container(height: 3, width: 60, color: accent),
      pw.SizedBox(height: 10),
      ..._layout(doc.blocks, blockWidgets),
    ],
  ));
  return pdf.save();
}

/// Evita títulos huérfanos al final de página: el título se agrupa con el
/// primer elemento del bloque siguiente en un widget no divisible.
List<pw.Widget> _layout(
    List<DocBlock> blocks, List<pw.Widget> Function(DocBlock) build) {
  final out = <pw.Widget>[];
  for (var i = 0; i < blocks.length; i++) {
    final b = blocks[i];
    final next = i + 1 < blocks.length ? blocks[i + 1] : null;
    if (b is HeadingBlock &&
        next != null &&
        (next is BulletsBlock ||
            next is KeyValueBlock ||
            (next is ParagraphBlock && next.text.length < 700))) {
      final nextWidgets = build(next);
      out.add(pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [...build(b), nextWidgets.first]));
      out.addAll(nextWidgets.skip(1));
      i++;
      continue;
    }
    out.addAll(build(b));
  }
  return out;
}
