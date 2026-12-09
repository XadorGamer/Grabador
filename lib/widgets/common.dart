import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/database.dart';
import '../l10n/gen/app_localizations.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  String get localeName => Localizations.localeOf(this).languageCode;
  bool get isWide => MediaQuery.sizeOf(this).width >= 840;
  void toast(String msg, {SnackBarAction? action}) =>
      ScaffoldMessenger.of(this)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(msg),
            action: action,
            behavior: SnackBarBehavior.floating));
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Row(children: [
          Expanded(
              child: Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700))),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ]),
      );
}

class EmptyHint extends StatelessWidget {
  const EmptyHint(this.text, {super.key, this.icon = Icons.inbox_outlined});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            Icon(icon, color: Theme.of(context).colorScheme.outline),
            const SizedBox(width: 12),
            Expanded(
                child: Text(text,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.outline))),
          ]),
        ),
      );
}

String statusLabel(BuildContext context, String status) {
  final l = context.l10n;
  return switch (status) {
    MeetingStatus.recording => l.statusRecording,
    MeetingStatus.interrupted => l.statusInterrupted,
    MeetingStatus.transcribing => l.statusTranscribing,
    MeetingStatus.transcribed => l.statusTranscribed,
    MeetingStatus.analyzed => l.statusAnalyzed,
    _ => l.statusRecorded,
  };
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = switch (status) {
      MeetingStatus.recording => NoteliaColors.recording,
      MeetingStatus.interrupted => Colors.orange,
      MeetingStatus.analyzed => Colors.green,
      MeetingStatus.transcribed => cs.primary,
      _ => cs.outline,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8)),
      child: Text(statusLabel(context, status),
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

/// Ondas de audio a partir de niveles RMS reales (0..1).
class WaveformView extends StatelessWidget {
  const WaveformView(
      {super.key, required this.levels, this.height = 96, this.color, this.active = true});
  final List<double> levels;
  final double height;
  final Color? color;
  final bool active;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _WavePainter(levels,
              (color ?? Theme.of(context).colorScheme.primary)
                  .withValues(alpha: active ? 1 : 0.35)),
        ),
      );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.levels, this.color);
  final List<double> levels;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    const barW = 4.0, gap = 3.0;
    final n = (size.width / (barW + gap)).floor();
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = barW;
    final mid = size.height / 2;
    for (var i = 0; i < n; i++) {
      final idx = levels.length - n + i;
      final raw = idx >= 0 && idx < levels.length ? levels[idx] : 0.0;
      // Escala logarítmica para que la voz normal sea visible.
      final v = raw <= 0
          ? 0.0
          : ((20 * math.log(raw) / math.ln10 + 60) / 60).clamp(0.0, 1.0);
      final h = math.max(3.0, v * size.height * 0.9);
      final x = i * (barW + gap) + barW / 2;
      canvas.drawLine(Offset(x, mid - h / 2), Offset(x, mid + h / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => true;
}

Future<bool> confirm(BuildContext context, String message,
    {String? ok, bool destructive = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(context.l10n.cancel)),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: Colors.red.shade700)
              : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok ?? context.l10n.ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

Future<String?> promptText(BuildContext context, String title,
    {String initial = '', int maxLines = 1}) async {
  final ctrl = TextEditingController(text: initial);
  final r = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        maxLines: maxLines,
        onSubmitted: maxLines == 1 ? (v) => Navigator.pop(c, v) : null,
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(context.l10n.cancel)),
        FilledButton(
            onPressed: () => Navigator.pop(c, ctrl.text),
            child: Text(context.l10n.save)),
      ],
    ),
  );
  return r;
}

String modeLabel(BuildContext context, String mode) {
  final l = context.l10n;
  return switch (mode) {
    'project' => l.modeProject,
    'academic' => l.modeAcademic,
    'conference' => l.modeConference,
    'interview' => l.modeInterview,
    'brainstorm' => l.modeBrainstorm,
    'personal' => l.modePersonal,
    'custom' => l.modeCustom,
    _ => l.modeBusiness,
  };
}

const meetingModes = [
  'business', 'project', 'academic', 'conference', 'interview', 'brainstorm',
  'personal', 'custom'
];
