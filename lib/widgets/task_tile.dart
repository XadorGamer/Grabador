import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/format.dart';
import '../data/database.dart';
import '../data/repositories.dart';
import 'common.dart';

String priorityLabel(BuildContext context, int p) {
  final l = context.l10n;
  return switch (p) {
    0 => l.priorityLow,
    2 => l.priorityHigh,
    3 => l.priorityUrgent,
    _ => l.priorityMedium,
  };
}

Color priorityColor(int p) => switch (p) {
      0 => Colors.blueGrey,
      2 => Colors.orange.shade700,
      3 => Colors.red.shade700,
      _ => Colors.indigo,
    };

String taskStatusLabel(BuildContext context, String s) {
  final l = context.l10n;
  return switch (s) {
    TaskStatus.inProgress => l.statusInProgress,
    TaskStatus.done => l.statusDone,
    TaskStatus.cancelled => l.statusCancelled,
    _ => l.statusPending,
  };
}

const taskStatuses = [
  TaskStatus.pending,
  TaskStatus.inProgress,
  TaskStatus.done,
  TaskStatus.cancelled,
];

bool isOverdue(Task t) =>
    t.dueDate != null &&
    t.status != TaskStatus.done &&
    t.status != TaskStatus.cancelled &&
    t.dueDate!.isBefore(DateTime.now().subtract(const Duration(days: 1)));

class TaskTile extends ConsumerWidget {
  const TaskTile(this.t, {super.key, this.showMeeting = true, this.dense = false});
  final Task t;
  final bool showMeeting;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final repo = ref.read(taskRepoProvider);
    final done = t.status == TaskStatus.done;
    final suggestion = !t.approved;
    return Card(
      color: suggestion ? cs.secondaryContainer.withValues(alpha: 0.5) : null,
      child: ListTile(
        dense: dense,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: suggestion
            ? Icon(Icons.auto_awesome, color: cs.primary)
            : Checkbox(
                value: done,
                onChanged: (v) => repo.setStatus(
                    t.id, v == true ? TaskStatus.done : TaskStatus.pending)),
        title: Text(t.title,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                decoration: done ? TextDecoration.lineThrough : null)),
        subtitle: Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Pill(priorityLabel(context, t.priority), priorityColor(t.priority)),
              if (t.assignee.isNotEmpty)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.person_outline, size: 14),
                  Text(' ${t.assignee}'),
                ]),
              if (t.dueDate != null)
                Text(
                  '${formatDate(t.dueDate!, context.localeName)}${isOverdue(t) ? ' · ${l.overdue}' : ''}',
                  style: TextStyle(color: isOverdue(t) ? cs.error : null),
                )
              else if (t.dueText.isNotEmpty)
                Text(t.dueText),
              if (!suggestion && t.status != TaskStatus.pending && !done)
                Text(taskStatusLabel(context, t.status)),
              if (t.sourceMs != null && t.meetingId != null)
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.play_arrow, size: 14),
                  label: Text(formatMs(t.sourceMs!)),
                  onPressed: () => context.push('/meeting/${t.meetingId}?tab=0'),
                ),
            ]),
        trailing: suggestion
            ? Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: l.reject,
                    onPressed: () => repo.discardSuggestion(t.id),
                    icon: const Icon(Icons.close)),
                IconButton.filledTonal(
                    tooltip: l.approve,
                    onPressed: () => repo.approve(t.id),
                    icon: const Icon(Icons.check)),
              ])
            : PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'delete') {
                    await repo.delete(t.id);
                  } else if (v == 'edit') {
                    if (context.mounted) await showTaskEditor(context, ref, task: t);
                  } else {
                    await repo.setStatus(t.id, v);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text(l.edit)),
                  for (final s in taskStatuses)
                    PopupMenuItem(value: s, child: Text(taskStatusLabel(context, s))),
                  PopupMenuItem(value: 'delete', child: Text(l.delete)),
                ],
              ),
        onTap: () => showTaskEditor(context, ref, task: t),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(99)),
        child: Text(text,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
      );
}

/// Crea o edita una tarea. Devuelve true si se guardó.
Future<bool> showTaskEditor(BuildContext context, WidgetRef ref,
    {Task? task, String? meetingId, DateTime? initialDue}) async {
  final l = context.l10n;
  final title = TextEditingController(text: task?.title ?? '');
  final desc = TextEditingController(text: task?.description ?? '');
  final assignee = TextEditingController(text: task?.assignee ?? '');
  DateTime? due = task?.dueDate ?? initialDue;
  DateTime? reminder = task?.reminderAt;
  int priority = task?.priority ?? 1;
  String status = task?.status ?? TaskStatus.pending;

  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(
      builder: (c, setS) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, MediaQuery.viewInsetsOf(c).bottom + 20),
        child: SingleChildScrollView(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(task == null ? l.newTask : l.edit,
                    style: Theme.of(c).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(
                    controller: title,
                    autofocus: task == null,
                    decoration: InputDecoration(labelText: l.taskTitle)),
                const SizedBox(height: 10),
                TextField(
                    controller: desc,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: l.description)),
                const SizedBox(height: 10),
                TextField(
                    controller: assignee,
                    decoration: InputDecoration(labelText: l.assignee)),
                if (task != null && task.dueText.isNotEmpty && task.dueDate == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('${l.dueDate}: "${task.dueText}"',
                        style: TextStyle(color: Theme.of(c).colorScheme.outline)),
                  ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ActionChip(
                    avatar: const Icon(Icons.event, size: 18),
                    label: Text(due == null
                        ? l.dueDate
                        : formatDate(due!, c.localeName)),
                    onPressed: () async {
                      final d = await showDatePicker(
                          context: c,
                          initialDate: due ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100));
                      if (d != null) setS(() => due = d);
                    },
                  ),
                  if (due != null)
                    IconButton(
                        onPressed: () => setS(() => due = null),
                        icon: const Icon(Icons.clear, size: 18)),
                  ActionChip(
                    avatar: const Icon(Icons.alarm, size: 18),
                    label: Text(reminder == null
                        ? l.reminder
                        : formatDateTime(reminder!, c.localeName)),
                    onPressed: () async {
                      final d = await showDatePicker(
                          context: c,
                          initialDate: reminder ?? due ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100));
                      if (d == null || !c.mounted) return;
                      final t = await showTimePicker(
                          context: c,
                          initialTime: const TimeOfDay(hour: 9, minute: 0));
                      if (t == null) return;
                      setS(() => reminder =
                          DateTime(d.year, d.month, d.day, t.hour, t.minute));
                    },
                  ),
                  if (reminder != null)
                    IconButton(
                        onPressed: () => setS(() => reminder = null),
                        icon: const Icon(Icons.clear, size: 18)),
                ]),
                const SizedBox(height: 12),
                Text(l.priority),
                const SizedBox(height: 6),
                SegmentedButton<int>(
                  segments: [
                    for (var p = 0; p < 4; p++)
                      ButtonSegment(value: p, label: Text(priorityLabel(c, p))),
                  ],
                  selected: {priority},
                  onSelectionChanged: (s) => setS(() => priority = s.first),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: InputDecoration(labelText: l.status),
                  items: [
                    for (final s in taskStatuses)
                      DropdownMenuItem(value: s, child: Text(taskStatusLabel(c, s))),
                  ],
                  onChanged: (v) => setS(() => status = v ?? status),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    if (title.text.trim().isEmpty) return;
                    Navigator.pop(c, true);
                  },
                  child: Text(l.save),
                ),
              ]),
        ),
      ),
    ),
  );
  if (ok != true) return false;
  final repo = ref.read(taskRepoProvider);
  final data = TasksCompanion(
    title: Value(title.text.trim()),
    description: Value(desc.text.trim()),
    assignee: Value(assignee.text.trim()),
    dueDate: Value(due),
    reminderAt: Value(reminder),
    priority: Value(priority),
    status: Value(status),
  );
  if (task == null) {
    await repo.create(data.copyWith(meetingId: Value(meetingId)));
  } else {
    await repo.update(task.id, data);
  }
  return true;
}
