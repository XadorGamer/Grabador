import 'package:flutter/material.dart';

/// Visor de Markdown ligero (títulos, listas, casillas, negrita, cursiva y
/// código en línea). Suficiente para notas; no ejecuta HTML ni enlaces.
class MarkdownView extends StatelessWidget {
  const MarkdownView(this.text, {super.key, this.onToggleCheck});
  final String text;

  /// Llamado con el índice de línea al pulsar una casilla "- [ ]".
  final void Function(int line)? onToggleCheck;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lines = text.split('\n');
    final out = <Widget>[];
    for (var i = 0; i < lines.length; i++) {
      final raw = lines[i];
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        out.add(const SizedBox(height: 8));
        continue;
      }
      final h = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(line);
      if (h != null) {
        final level = h.group(1)!.length;
        final style = switch (level) {
          1 => theme.textTheme.headlineSmall,
          2 => theme.textTheme.titleLarge,
          _ => theme.textTheme.titleMedium,
        };
        out.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text.rich(inlineSpans(h.group(2)!, style!.copyWith(fontWeight: FontWeight.w700))),
        ));
        continue;
      }
      final cb = RegExp(r'^(\s*)[-*]\s+\[([ xX])\]\s+(.*)$').firstMatch(line);
      if (cb != null) {
        final checked = cb.group(2)!.toLowerCase() == 'x';
        final indent = cb.group(1)!.length * 8.0;
        final idx = i;
        out.add(Padding(
          padding: EdgeInsets.only(left: indent),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 28,
              width: 32,
              child: Checkbox(
                  value: checked,
                  onChanged: onToggleCheck == null ? null : (_) => onToggleCheck!(idx)),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text.rich(inlineSpans(
                    cb.group(3)!,
                    theme.textTheme.bodyLarge!.copyWith(
                        decoration: checked ? TextDecoration.lineThrough : null))),
              ),
            ),
          ]),
        ));
        continue;
      }
      final bl = RegExp(r'^(\s*)([-*•]|\d+[.)])\s+(.*)$').firstMatch(line);
      if (bl != null) {
        final indent = bl.group(1)!.length * 8.0;
        final marker = bl.group(2)!;
        out.add(Padding(
          padding: EdgeInsets.only(left: 6 + indent, top: 2, bottom: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: 22,
                child: Text(RegExp(r'\d').hasMatch(marker) ? marker : '•',
                    style: theme.textTheme.bodyLarge)),
            Expanded(child: Text.rich(inlineSpans(bl.group(3)!, theme.textTheme.bodyLarge!))),
          ]),
        ));
        continue;
      }
      if (line.startsWith('> ')) {
        out.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.only(left: 10),
          decoration: BoxDecoration(
              border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 3))),
          child: Text.rich(inlineSpans(line.substring(2),
              theme.textTheme.bodyLarge!.copyWith(fontStyle: FontStyle.italic))),
        ));
        continue;
      }
      out.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text.rich(inlineSpans(line, theme.textTheme.bodyLarge!.copyWith(height: 1.45))),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out);
  }
}

/// Convierte **negrita**, *cursiva* y `código` en TextSpans.
TextSpan inlineSpans(String text, TextStyle base) {
  final spans = <InlineSpan>[];
  final re = RegExp(r'(\*\*[^*]+\*\*|__[^_]+__|\*[^*]+\*|_[^_]+_|`[^`]+`)');
  var last = 0;
  for (final m in re.allMatches(text)) {
    if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
    final t = m.group(0)!;
    if (t.startsWith('**') || t.startsWith('__')) {
      spans.add(TextSpan(
          text: t.substring(2, t.length - 2),
          style: const TextStyle(fontWeight: FontWeight.w700)));
    } else if (t.startsWith('`')) {
      spans.add(TextSpan(
          text: t.substring(1, t.length - 1),
          style: const TextStyle(fontFamily: 'monospace')));
    } else {
      spans.add(TextSpan(
          text: t.substring(1, t.length - 1),
          style: const TextStyle(fontStyle: FontStyle.italic)));
    }
    last = m.end;
  }
  if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
  return TextSpan(style: base, children: spans);
}
