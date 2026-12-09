import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'doc_model.dart';

/// Generador DOCX (Office Open XML) propio, sin dependencias de terceros.
/// Produce documentos editables reales: estilos de título (navegables en
/// Word), listas numeradas, tablas con encabezado repetido entre páginas,
/// pie de página con numeración automática y logotipo opcional.
Uint8List renderDocx(DocModel doc) {
  final s = DocStrings(doc.language);
  final accent = (doc.style.color & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();
  final font = doc.style.serif ? 'Cambria' : 'Calibri';
  final letter = doc.style.pageSize == 'letter';
  final pageW = letter ? 12240 : 11906;
  final pageH = letter ? 15840 : 16838;
  const margin = 1134; // 2 cm
  final contentW = pageW - margin * 2;

  final logo = doc.logo;
  final logoDims = logo == null ? null : _imageSize(logo);
  final logoExt = logo == null ? null : (_isPng(logo) ? 'png' : 'jpeg');

  final body = StringBuffer();

  String run(String text,
      {bool bold = false,
      bool italic = false,
      String? color,
      int? size,
      bool caps = false}) {
    final props = StringBuffer();
    if (bold) props.write('<w:b/>');
    if (italic) props.write('<w:i/>');
    if (caps) props.write('<w:caps/>');
    if (color != null) props.write('<w:color w:val="$color"/>');
    if (size != null) props.write('<w:sz w:val="$size"/><w:szCs w:val="$size"/>');
    final rpr = props.isEmpty ? '' : '<w:rPr>$props</w:rPr>';
    // Respetar saltos de línea dentro del texto.
    final parts = text.split('\n');
    final sb = StringBuffer();
    for (var i = 0; i < parts.length; i++) {
      if (i > 0) sb.write('<w:r>$rpr<w:br/></w:r>');
      sb.write('<w:r>$rpr<w:t xml:space="preserve">${_esc(parts[i])}</w:t></w:r>');
    }
    return sb.toString();
  }

  String para(String runs,
          {String? style, String? jc, int? numId, int? after, bool keepNext = false}) =>
      '<w:p><w:pPr>'
      '${style != null ? '<w:pStyle w:val="$style"/>' : ''}'
      '${keepNext ? '<w:keepNext/>' : ''}'
      '${numId != null ? '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="$numId"/></w:numPr>' : ''}'
      '${after != null ? '<w:spacing w:after="$after"/>' : ''}'
      '${jc != null ? '<w:jc w:val="$jc"/>' : ''}'
      '</w:pPr>$runs</w:p>';

  String cell(String content, int width,
          {String? fill, bool header = false}) =>
      '<w:tc><w:tcPr><w:tcW w:w="$width" w:type="dxa"/>'
      '${fill != null ? '<w:shd w:val="clear" w:color="auto" w:fill="$fill"/>' : ''}'
      '<w:tcMar><w:top w:w="60" w:type="dxa"/><w:bottom w:w="60" w:type="dxa"/></w:tcMar>'
      '</w:tcPr>'
      '${para(run(content, bold: header, color: header ? 'FFFFFF' : null, size: 19), after: 0)}'
      '</w:tc>';

  String table(List<String> headers, List<List<String>> rows, List<double> flex,
      {bool headerRow = true, String? firstColFill}) {
    final total = flex.fold<double>(0, (a, b) => a + b);
    final widths = flex.map((f) => (contentW * f / total).floor()).toList();
    final sb = StringBuffer()
      ..write('<w:tbl><w:tblPr><w:tblStyle w:val="NoteliaTable"/>'
          '<w:tblW w:w="$contentW" w:type="dxa"/><w:tblLayout w:type="fixed"/>'
          '<w:tblLook w:val="04A0" w:firstRow="1" w:lastRow="0" w:firstColumn="0" w:lastColumn="0" w:noHBand="0" w:noVBand="1"/>'
          '</w:tblPr><w:tblGrid>');
    for (final w in widths) {
      sb.write('<w:gridCol w:w="$w"/>');
    }
    sb.write('</w:tblGrid>');
    if (headerRow) {
      // w:tblHeader: la fila de encabezado se repite en cada página.
      sb.write('<w:tr><w:trPr><w:tblHeader/><w:cantSplit/></w:trPr>');
      for (var i = 0; i < headers.length; i++) {
        sb.write(cell(headers[i], widths[i], fill: accent, header: true));
      }
      sb.write('</w:tr>');
    }
    for (var r = 0; r < rows.length; r++) {
      sb.write('<w:tr><w:trPr><w:cantSplit/></w:trPr>');
      for (var i = 0; i < widths.length; i++) {
        final v = i < rows[r].length ? rows[r][i] : '';
        final fill = i == 0 && firstColFill != null
            ? firstColFill
            : (r.isOdd ? 'F3F0FB' : null);
        sb.write(cell(v, widths[i], fill: fill));
      }
      sb.write('</w:tr>');
    }
    sb.write('</w:tbl>');
    sb.write(para('', after: 120));
    return sb.toString();
  }

  // --- Encabezado del documento ---
  if (doc.orgName.isNotEmpty) {
    body.write(para(run(doc.orgName, bold: true, color: '64748B', size: 18, caps: true),
        after: 40));
  }
  if (logo != null && logoDims != null) {
    const maxW = 1600000; // EMU (~4.4 cm)
    const maxH = 900000;
    var w = logoDims.$1 * 9525;
    var h = logoDims.$2 * 9525;
    final scale = [1.0, maxW / w, maxH / h].reduce((a, b) => a < b ? a : b);
    w = (w * scale).round();
    h = (h * scale).round();
    body.write(para(_inlineImage('rIdLogo', w, h), jc: 'right', after: 0));
  }
  body.write(para(run(doc.subtitle), style: 'Subtitle'));
  body.write(para(run(doc.title), style: 'Title'));

  var bulletNum = 1;
  var numberedCount = 0;
  final numberedIds = <int>[];

  for (final b in doc.blocks) {
    switch (b) {
      case HeadingBlock():
        body.write(para(run(b.text), style: b.level == 1 ? 'Heading1' : 'Heading2'));
      case ParagraphBlock():
        body.write(para(
            run(b.text,
                italic: b.italic,
                color: b.muted ? '64748B' : null,
                size: b.muted ? 19 : null),
            jc: 'both'));
      case BulletsBlock():
        int numId = bulletNum;
        if (b.numbered) {
          // Cada lista numerada reinicia su numeración.
          numberedCount++;
          numId = 100 + numberedCount;
          numberedIds.add(numId);
        }
        for (final it in b.items) {
          final runs = StringBuffer();
          if (it.timestamp != null) {
            runs.write(run('[${it.timestamp}] ', color: '64748B', size: 18));
          }
          runs.write(run(it.text));
          if (it.note != null) {
            runs.write(run('\n${it.note}', italic: true, color: '64748B', size: 18));
          }
          if (it.flag) {
            runs.write(run('\n${s.needsReview}', color: 'B45309', size: 17));
          }
          body.write(para(runs.toString(), style: 'ListParagraph', numId: numId, after: 60));
        }
      case KeyValueBlock():
        body.write(table(const ['', ''], [for (final r in b.rows) [r.$1, r.$2]],
            const [1, 2.4],
            headerRow: false, firstColFill: 'F3F0FB'));
      case TableBlock():
        body.write(table(b.headers, b.rows,
            b.columnFlex ?? List.filled(b.headers.length, 1.0)));
      case TranscriptBlock():
        for (final l in b.lines) {
          final runs = StringBuffer();
          if (b.showTimestamps) {
            runs.write(run('[${l.timestamp}] ', color: '64748B', size: 17));
          }
          if (l.speaker.isNotEmpty) {
            runs.write(run('${l.speaker}: ', bold: true, color: accent, size: 19));
          }
          runs.write(run(l.text, size: 19));
          body.write(para(runs.toString(), after: 60));
        }
      case SignaturesBlock():
        final rows = <List<String>>[];
        for (var i = 0; i < b.roles.length; i += 2) {
          String sig((String, String) r) =>
              '\n\n______________________________\n${r.$2.isEmpty ? '' : '${r.$2}\n'}${r.$1}';
          rows.add([
            sig(b.roles[i]),
            if (i + 1 < b.roles.length) sig(b.roles[i + 1]) else '',
          ]);
        }
        body.write(table(const ['', ''], rows, const [1, 1], headerRow: false));
      case PageBreakBlock():
        body.write('<w:p><w:r><w:br w:type="page"/></w:r></w:p>');
    }
  }

  final sect = '<w:sectPr>'
      '<w:headerReference w:type="default" r:id="rIdHeader"/>'
      '<w:footerReference w:type="default" r:id="rIdFooter"/>'
      '<w:pgSz w:w="$pageW" w:h="$pageH"/>'
      '<w:pgMar w:top="$margin" w:right="$margin" w:bottom="$margin" w:left="$margin" w:header="567" w:footer="567" w:gutter="0"/>'
      '</w:sectPr>';

  final documentXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:document $_ns><w:body>$body$sect</w:body></w:document>';

  final footerText = doc.style.footerText.isNotEmpty ? doc.style.footerText : s.generatedWith;
  final pageNum = doc.style.pageNumbers
      ? '<w:r><w:tab/></w:r><w:r><w:rPr><w:color w:val="64748B"/><w:sz w:val="16"/></w:rPr><w:t xml:space="preserve">${_esc(s.page)} </w:t></w:r>${_fieldRun('PAGE')}'
          '<w:r><w:rPr><w:color w:val="64748B"/><w:sz w:val="16"/></w:rPr><w:t xml:space="preserve"> ${_esc(s.of)} </w:t></w:r>'
          '${_fieldRun('NUMPAGES')}'
      : '';
  final footerXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:ftr $_ns><w:p><w:pPr><w:pStyle w:val="Footer"/>'
      '<w:tabs><w:tab w:val="right" w:pos="$contentW"/></w:tabs></w:pPr>'
      '<w:r><w:rPr><w:color w:val="64748B"/><w:sz w:val="16"/></w:rPr><w:t xml:space="preserve">${_esc(footerText)}</w:t></w:r>'
      '$pageNum</w:p></w:ftr>';
  final headerText = doc.style.headerText.isNotEmpty
      ? doc.style.headerText
      : [doc.title, if (doc.orgName.isNotEmpty) doc.orgName].join(' · ');
  final headerXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:hdr $_ns><w:p><w:pPr><w:pStyle w:val="Header"/></w:pPr>'
      '<w:r><w:rPr><w:color w:val="64748B"/><w:sz w:val="16"/></w:rPr><w:t xml:space="preserve">${_esc(headerText)}</w:t></w:r>'
      '</w:p></w:hdr>';

  final numbering = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:numbering $_ns>'
        '<w:abstractNum w:abstractNumId="0"><w:multiLevelType w:val="singleLevel"/>'
        '<w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="bullet"/><w:lvlText w:val="•"/><w:lvlJc w:val="left"/>'
        '<w:pPr><w:ind w:left="360" w:hanging="360"/></w:pPr><w:rPr><w:color w:val="$accent"/></w:rPr></w:lvl></w:abstractNum>'
        '<w:abstractNum w:abstractNumId="1"><w:multiLevelType w:val="singleLevel"/>'
        '<w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="decimal"/><w:lvlText w:val="%1."/><w:lvlJc w:val="left"/>'
        '<w:pPr><w:ind w:left="360" w:hanging="360"/></w:pPr></w:lvl></w:abstractNum>'
        '<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>');
  for (final id in numberedIds) {
    numbering.write('<w:num w:numId="$id"><w:abstractNumId w:val="1"/>'
        '<w:lvlOverride w:ilvl="0"><w:startOverride w:val="1"/></w:lvlOverride></w:num>');
  }
  numbering.write('</w:numbering>');

  final now = DateTime.now().toUtc().toIso8601String().split('.').first;
  final files = <String, String>{
    '[Content_Types].xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Default Extension="png" ContentType="image/png"/>'
        '<Default Extension="jpeg" ContentType="image/jpeg"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
        '<Override PartName="/word/numbering.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml"/>'
        '<Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/>'
        '<Override PartName="/word/header1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml"/>'
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
        '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>'
        '</Types>',
    '_rels/.rels': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>'
        '</Relationships>',
    'word/_rels/document.xml.rels': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        '<Relationship Id="rIdNumbering" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/numbering" Target="numbering.xml"/>'
        '<Relationship Id="rIdFooter" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" Target="footer1.xml"/>'
        '<Relationship Id="rIdHeader" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/header" Target="header1.xml"/>'
        '${logo != null ? '<Relationship Id="rIdLogo" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/logo.$logoExt"/>' : ''}'
        '</Relationships>',
    'word/document.xml': documentXml,
    'word/styles.xml': _styles(font, accent),
    'word/numbering.xml': numbering.toString(),
    'word/footer1.xml': footerXml,
    'word/header1.xml': headerXml,
    'docProps/core.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" '
        'xmlns:dcmitype="http://purl.org/dc/dcmitype/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
        '<dc:title>${_esc(doc.title)}</dc:title><dc:subject>${_esc(doc.subtitle)}</dc:subject>'
        '<dc:creator>${_esc(doc.orgName.isEmpty ? 'Notelia AI' : doc.orgName)}</dc:creator>'
        '<dc:language>${doc.language}</dc:language>'
        '<dcterms:created xsi:type="dcterms:W3CDTF">${now}Z</dcterms:created>'
        '<dcterms:modified xsi:type="dcterms:W3CDTF">${now}Z</dcterms:modified>'
        '</cp:coreProperties>',
    'docProps/app.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties">'
        '<Application>Notelia AI</Application></Properties>',
  };

  final archive = Archive();
  for (final e in files.entries) {
    final bytes = utf8.encode(e.value);
    archive.addFile(ArchiveFile(e.key, bytes.length, bytes));
  }
  if (logo != null) {
    archive.addFile(ArchiveFile('word/media/logo.$logoExt', logo.length, logo));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

const _ns =
    'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
    'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
    'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
    'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"';

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    // Caracteres de control no permitidos en XML 1.0.
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

String _fieldRun(String instr) =>
    '<w:r><w:rPr><w:color w:val="64748B"/><w:sz w:val="16"/></w:rPr><w:fldChar w:fldCharType="begin"/></w:r>'
    '<w:r><w:rPr><w:color w:val="64748B"/><w:sz w:val="16"/></w:rPr><w:instrText xml:space="preserve"> $instr </w:instrText></w:r>'
    '<w:r><w:rPr><w:color w:val="64748B"/><w:sz w:val="16"/></w:rPr><w:fldChar w:fldCharType="separate"/></w:r>'
    '<w:r><w:rPr><w:color w:val="64748B"/><w:sz w:val="16"/></w:rPr><w:t>1</w:t></w:r>'
    '<w:r><w:rPr><w:color w:val="64748B"/><w:sz w:val="16"/></w:rPr><w:fldChar w:fldCharType="end"/></w:r>';

String _inlineImage(String rid, int cx, int cy) =>
    '<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0">'
    '<wp:extent cx="$cx" cy="$cy"/><wp:docPr id="1" name="Logo"/>'
    '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
    '<pic:pic><pic:nvPicPr><pic:cNvPr id="1" name="logo"/><pic:cNvPicPr/></pic:nvPicPr>'
    '<pic:blipFill><a:blip r:embed="$rid"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
    '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$cx" cy="$cy"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr>'
    '</pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r>';

String _styles(String font, String accent) =>
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<w:styles $_ns>'
    '<w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="$font" w:hAnsi="$font" w:eastAsia="$font" w:cs="$font"/>'
    '<w:sz w:val="21"/><w:szCs w:val="21"/><w:lang w:val="es-ES"/></w:rPr></w:rPrDefault>'
    '<w:pPrDefault><w:pPr><w:spacing w:after="120" w:line="276" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>'
    '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style>'
    '<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/>'
    '<w:pPr><w:spacing w:after="240"/><w:pBdr><w:bottom w:val="single" w:sz="18" w:space="6" w:color="$accent"/></w:pBdr></w:pPr>'
    '<w:rPr><w:b/><w:sz w:val="40"/><w:szCs w:val="40"/><w:color w:val="1E1B3A"/></w:rPr></w:style>'
    '<w:style w:type="paragraph" w:styleId="Subtitle"><w:name w:val="Subtitle"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/>'
    '<w:pPr><w:spacing w:after="40"/></w:pPr><w:rPr><w:color w:val="$accent"/><w:sz w:val="24"/></w:rPr></w:style>'
    '<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/>'
    '<w:pPr><w:keepNext/><w:keepLines/><w:spacing w:before="320" w:after="120"/>'
    '<w:pBdr><w:bottom w:val="single" w:sz="6" w:space="2" w:color="$accent"/></w:pBdr><w:outlineLvl w:val="0"/></w:pPr>'
    '<w:rPr><w:b/><w:color w:val="$accent"/><w:sz w:val="28"/><w:szCs w:val="28"/></w:rPr></w:style>'
    '<w:style w:type="paragraph" w:styleId="Heading2"><w:name w:val="heading 2"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/>'
    '<w:pPr><w:keepNext/><w:keepLines/><w:spacing w:before="200" w:after="80"/><w:outlineLvl w:val="1"/></w:pPr>'
    '<w:rPr><w:b/><w:color w:val="1E1B3A"/><w:sz w:val="24"/><w:szCs w:val="24"/></w:rPr></w:style>'
    '<w:style w:type="paragraph" w:styleId="ListParagraph"><w:name w:val="List Paragraph"/><w:basedOn w:val="Normal"/><w:qFormat/>'
    '<w:pPr><w:ind w:left="720"/><w:contextualSpacing/></w:pPr></w:style>'
    '<w:style w:type="paragraph" w:styleId="Header"><w:name w:val="header"/><w:basedOn w:val="Normal"/></w:style>'
    '<w:style w:type="paragraph" w:styleId="Footer"><w:name w:val="footer"/><w:basedOn w:val="Normal"/></w:style>'
    '<w:style w:type="table" w:styleId="NoteliaTable"><w:name w:val="Notelia Table"/>'
    '<w:tblPr><w:tblBorders>'
    '<w:top w:val="single" w:sz="4" w:space="0" w:color="DDD8EA"/><w:left w:val="single" w:sz="4" w:space="0" w:color="DDD8EA"/>'
    '<w:bottom w:val="single" w:sz="4" w:space="0" w:color="DDD8EA"/><w:right w:val="single" w:sz="4" w:space="0" w:color="DDD8EA"/>'
    '<w:insideH w:val="single" w:sz="4" w:space="0" w:color="DDD8EA"/><w:insideV w:val="single" w:sz="4" w:space="0" w:color="DDD8EA"/>'
    '</w:tblBorders><w:tblCellMar><w:left w:w="100" w:type="dxa"/><w:right w:w="100" w:type="dxa"/></w:tblCellMar></w:tblPr></w:style>'
    '</w:styles>';

bool _isPng(Uint8List b) =>
    b.length > 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47;

/// Dimensiones (px) de una imagen PNG o JPEG.
(int, int)? _imageSize(Uint8List b) {
  final bd = ByteData.sublistView(b);
  if (_isPng(b) && b.length > 24) {
    return (bd.getUint32(16), bd.getUint32(20));
  }
  if (b.length > 4 && b[0] == 0xFF && b[1] == 0xD8) {
    var i = 2;
    while (i + 9 < b.length) {
      if (b[i] != 0xFF) {
        i++;
        continue;
      }
      final marker = b[i + 1];
      final len = bd.getUint16(i + 2);
      if (marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC) {
        return (bd.getUint16(i + 7), bd.getUint16(i + 5));
      }
      i += 2 + len;
    }
  }
  return null;
}
