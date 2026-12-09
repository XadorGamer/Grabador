import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import 'recorder_service.dart';

final projectsProvider =
    StreamProvider((ref) => ref.watch(projectRepoProvider).watchAll());

/// Inicia una reunión con el mínimo de pasos: un toque en «Grabar ahora»
/// empieza a grabar; los datos de la reunión son opcionales.
Future<void> showStartMeetingSheet(BuildContext context, WidgetRef ref,
    {bool quick = false}) async {
  final settings = ref.read(settingsProvider);
  if (!settings.consentNoticeSeen) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.privacy_tip_outlined),
        title: Text(context.l10n.consentTitle),
        content: Text(context.l10n.consentBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(context.l10n.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(context.l10n.understood)),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(settingsProvider.notifier).patch({'consentNoticeSeen': true});
  }
  if (!context.mounted) return;
  if (quick) {
    await _start(context, ref, null);
    return;
  }
  final meta = await showModalBottomSheet<MeetingsCompanion?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _StartSheet(),
  );
  if (meta == null || !context.mounted) return;
  await _start(context, ref, meta);
}

Future<void> _start(
    BuildContext context, WidgetRef ref, MeetingsCompanion? meta) async {
  final rec = ref.read(recorderProvider.notifier);
  final id = await rec.start(meta: meta);
  if (!context.mounted) return;
  if (id == null) {
    final err = ref.read(recorderProvider).error;
    context.toast(err == 'permission'
        ? context.l10n.micPermissionDenied
        : context.l10n.recordingError(err ?? ''));
    return;
  }
  context.push('/record');
}

class _StartSheet extends ConsumerStatefulWidget {
  const _StartSheet();
  @override
  ConsumerState<_StartSheet> createState() => _StartSheetState();
}

class _StartSheetState extends ConsumerState<_StartSheet> {
  final _title = TextEditingController();
  final _participants = TextEditingController();
  final _location = TextEditingController();
  final _objective = TextEditingController();
  final _type = TextEditingController();
  final _custom = TextEditingController();
  String? _projectId;
  late String _mode = ref.read(settingsProvider).defaultMode;
  DateTime? _when;
  bool _expanded = false;

  MeetingsCompanion _build() {
    final parts = _participants.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .map((e) {
      final i = e.indexOf(':');
      return i > 0
          ? Participant(e.substring(0, i).trim(), e.substring(i + 1).trim())
          : Participant(e);
    }).toList();
    return MeetingsCompanion(
      title: Value(_title.text.trim()),
      participants: Value(Participant.listTo(parts)),
      location: Value(_location.text.trim()),
      objective: Value(_objective.text.trim()),
      meetingType: Value(_type.text.trim()),
      mode: Value(_mode),
      customInstructions: Value(_custom.text.trim()),
      projectId: Value(_projectId),
      scheduledAt: Value(_when),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final projects = ref.watch(projectsProvider).value ?? [];
    return Padding(
      padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.newMeeting, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            TextField(
                controller: _title,
                decoration: InputDecoration(
                    labelText: l.meetingName,
                    prefixIcon: const Icon(Icons.title))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _mode,
              decoration: InputDecoration(
                  labelText: l.processingMode,
                  prefixIcon: const Icon(Icons.tune)),
              items: [
                for (final m in meetingModes)
                  DropdownMenuItem(value: m, child: Text(modeLabel(context, m)))
              ],
              onChanged: (v) => setState(() => _mode = v!),
            ),
            if (_mode == 'custom') ...[
              const SizedBox(height: 12),
              TextField(
                  controller: _custom,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: l.customInstructions)),
            ],
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l.meetingDetails),
              initiallyExpanded: _expanded,
              onExpansionChanged: (v) => _expanded = v,
              children: [
                DropdownButtonFormField<String?>(
                  initialValue: _projectId,
                  decoration: InputDecoration(
                      labelText: l.project,
                      prefixIcon: const Icon(Icons.workspaces_outline)),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l.noProject)),
                    for (final p in projects)
                      DropdownMenuItem(value: p.id, child: Text(p.name)),
                  ],
                  onChanged: (v) => setState(() => _projectId = v),
                ),
                const SizedBox(height: 12),
                TextField(
                    controller: _participants,
                    decoration: InputDecoration(
                        labelText: l.participants,
                        helperText: l.participantsHint,
                        prefixIcon: const Icon(Icons.people_outline))),
                const SizedBox(height: 12),
                TextField(
                    controller: _location,
                    decoration: InputDecoration(
                        labelText: l.location,
                        prefixIcon: const Icon(Icons.place_outlined))),
                const SizedBox(height: 12),
                TextField(
                    controller: _objective,
                    maxLines: 2,
                    decoration: InputDecoration(
                        labelText: l.objective,
                        prefixIcon: const Icon(Icons.flag_outlined))),
                const SizedBox(height: 12),
                TextField(
                    controller: _type,
                    decoration: InputDecoration(
                        labelText: l.meetingType,
                        prefixIcon: const Icon(Icons.category_outlined))),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.event),
                  label: Text(_when == null
                      ? l.dateTime
                      : MaterialLocalizations.of(context).formatFullDate(_when!)),
                  onPressed: () async {
                    final d = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        initialDate: DateTime.now());
                    if (d == null || !context.mounted) return;
                    final t = await showTimePicker(
                        context: context, initialTime: TimeOfDay.now());
                    setState(() => _when = DateTime(
                        d.year, d.month, d.day, t?.hour ?? 0, t?.minute ?? 0));
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18)),
              icon: const Icon(Icons.mic),
              label: Text(l.recordNow),
              onPressed: () => Navigator.pop(context, _build()),
            ),
          ],
        ),
      ),
    );
  }
}
