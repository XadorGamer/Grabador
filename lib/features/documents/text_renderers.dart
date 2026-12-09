import 'doc_model.dart';

String renderMarkdown(DocModel doc) {
  final s = DocStrings(doc.language);
  final sb = StringBuffer();
  if (doc.orgName.isNotEmpty) sb.writeln('**${doc.orgName}**\n');
  sb.writeln('# ${doc.title}\n');
  sb.writeln('_${doc.subtitle}_\n');
  String cellEsc(String v) => v.replaceAll('|', '\\|').replaceAll('\n', ' ');
  for (final b in doc.blocks) {
    switch (b) {
      case HeadingBlock():
        sb.writeln('${'#' * (b.level + 1)} ${b.text}\n');
      case ParagraphBlock():
        sb.writeln(b.italic ? '_${b.text}_\n' : '${b.text}\n');
      case BulletsBlock():
        for (var i = 0; i < b.items.length; i++) {
          final it = b.items[i];
          final p = b.numbered ? '${i + 1}.' : '-';
          final ts = it.timestamp != null ? '`[${it.timestamp}]` ' : '';
          sb.writeln('$p $ts${it.text}${it.flag ? ' _(${s.needsReview})_' : ''}');
          if (it.note != null) sb.writeln('  > ${it.note}');
        }
        sb.writeln();
      case KeyValueBlock():
        sb.writeln('| | |\n|---|---|');
        for (final r in b.rows) {
          sb.writeln('| **${cellEsc(r.$1)}** | ${cellEsc(r.$2)} |');
        }
        sb.writeln();
      case TableBlock():
        sb.writeln('| ${b.headers.map(cellEsc).join(' | ')} |');
        sb.writeln('|${List.filled(b.headers.length, '---').join('|')}|');
        for (final r in b.rows) {
          sb.writeln('| ${r.map(cellEsc).join(' | ')} |');
        }
        sb.writeln();
      case TranscriptBlock():
        for (final l in b.lines) {
          final ts = b.showTimestamps ? '`[${l.timestamp}]` ' : '';
          final who = l.speaker.isEmpty ? '' : '**${l.speaker}:** ';
          sb.writeln('$ts$who${l.text}\n');
        }
      case SignaturesBlock():
        for (final r in b.roles) {
          sb.writeln('\n\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_\\_  \n${r.$2.isEmpty ? '' : '${r.$2}  \n'}${r.$1}\n');
        }
      case PageBreakBlock():
        sb.writeln('\n---\n');
    }
  }
  return sb.toString();
}

String renderPlainText(DocModel doc) {
  final s = DocStrings(doc.language);
  final sb = StringBuffer();
  if (doc.orgName.isNotEmpty) sb.writeln(doc.orgName.toUpperCase());
  sb.writeln(doc.subtitle);
  sb.writeln(doc.title);
  sb.writeln('=' * doc.title.length.clamp(10, 80));
  sb.writeln();
  for (final b in doc.blocks) {
    switch (b) {
      case HeadingBlock():
        sb.writeln(b.level == 1 ? '\n${b.text.toUpperCase()}' : '\n${b.text}');
        sb.writeln((b.level == 1 ? '-' : '·') * b.text.length.clamp(4, 80));
      case ParagraphBlock():
        sb.writeln('${b.text}\n');
      case BulletsBlock():
        for (var i = 0; i < b.items.length; i++) {
          final it = b.items[i];
          final ts = it.timestamp != null ? '[${it.timestamp}] ' : '';
          sb.writeln('${b.numbered ? '${i + 1}.' : '•'} $ts${it.text}');
          if (it.note != null) sb.writeln('    ${it.note}');
          if (it.flag) sb.writeln('    (${s.needsReview})');
        }
        sb.writeln();
      case KeyValueBlock():
        for (final r in b.rows) {
          sb.writeln('${r.$1}: ${r.$2}');
        }
        sb.writeln();
      case TableBlock():
        sb.writeln(b.headers.join(' | '));
        for (final r in b.rows) {
          sb.writeln(r.join(' | '));
        }
        sb.writeln();
      case TranscriptBlock():
        for (final l in b.lines) {
          final ts = b.showTimestamps ? '[${l.timestamp}] ' : '';
          final who = l.speaker.isEmpty ? '' : '${l.speaker}: ';
          sb.writeln('$ts$who${l.text}');
        }
      case SignaturesBlock():
        for (final r in b.roles) {
          sb.writeln('\n\n______________________________');
          if (r.$2.isNotEmpty) sb.writeln(r.$2);
          sb.writeln(r.$1);
        }
      case PageBreakBlock():
        sb.writeln('\n\f');
    }
  }
  return sb.toString();
}

String _csvCell(String v) {
  final needs = v.contains(',') || v.contains('"') || v.contains('\n') || v.contains(';');
  final e = v.replaceAll('"', '""');
  return needs ? '"$e"' : e;
}

/// CSV de tareas (UTF-8 con BOM para que Excel muestre bien los acentos).
String renderTasksCsv(List<String> headers, List<List<String>> rows) {
  final sb = StringBuffer('\uFEFF');
  sb.writeln(headers.map(_csvCell).join(','));
  for (final r in rows) {
    sb.writeln(r.map(_csvCell).join(','));
  }
  return sb.toString();
}

class TimedText {
  TimedText(this.startMs, this.endMs, this.text, [this.speaker = '']);
  final int startMs;
  final int endMs;
  final String text;
  final String speaker;
}

String _srtTime(int ms, String sep) {
  final h = ms ~/ 3600000;
  final m = (ms ~/ 60000) % 60;
  final s = (ms ~/ 1000) % 60;
  final f = ms % 1000;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}$sep${f.toString().padLeft(3, '0')}';
}

String renderSrt(List<TimedText> segs) {
  final sb = StringBuffer();
  for (var i = 0; i < segs.length; i++) {
    final x = segs[i];
    sb.writeln(i + 1);
    sb.writeln('${_srtTime(x.startMs, ',')} --> ${_srtTime(x.endMs, ',')}');
    sb.writeln(x.speaker.isEmpty ? x.text : '${x.speaker}: ${x.text}');
    sb.writeln();
  }
  return sb.toString();
}

String renderVtt(List<TimedText> segs) {
  final sb = StringBuffer('WEBVTT\n\n');
  for (final x in segs) {
    sb.writeln('${_srtTime(x.startMs, '.')} --> ${_srtTime(x.endMs, '.')}');
    sb.writeln(x.speaker.isEmpty ? x.text : '<v ${x.speaker}>${x.text}');
    sb.writeln();
  }
  return sb.toString();
}
