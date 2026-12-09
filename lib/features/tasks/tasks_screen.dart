import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../widgets/common.dart';
import '../../widgets/task_tile.dart';

final _approvedProvider =
    StreamProvider((ref) => ref.watch(taskRepoProvider).watchAll());
final _suggestedProvider =
    StreamProvider((ref) => ref.watch(taskRepoProvider).watchAll(approved: false));

enum _View { list, kanban, calendar }

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});
  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  _View _view = _View.list;
  bool _showDone = false;
  String _q = '';
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _day;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final approved = ref.watch(_approvedProvider).value ?? [];
    final suggested = ref.watch(_suggestedProvider).value ?? [];
    final filtered = approved.where((t) {
      if (_q.isEmpty) return true;
      final q = _q.toLowerCase();
      return t.title.toLowerCase().contains(q) ||
          t.assignee.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l.navTasks),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<_View>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: _View.list, icon: const Icon(Icons.view_list), tooltip: l.viewList),
                ButtonSegment(value: _View.kanban, icon: const Icon(Icons.view_kanban), tooltip: l.viewKanban),
                ButtonSegment(value: _View.calendar, icon: const Icon(Icons.calendar_month), tooltip: l.viewCalendar),
              ],
              selected: {_view},
              onSelectionChanged: (s) => setState(() => _view = s.first),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newTask',
        onPressed: () => showTaskEditor(context, ref,
            initialDue: _view == _View.calendar ? _day : null),
        icon: const Icon(Icons.add_task),
        label: Text(l.newTask),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            decoration: InputDecoration(
                isDense: true, hintText: l.searchHint, prefixIcon: const Icon(Icons.search)),
            onChanged: (v) => setState(() => _q = v.trim()),
          ),
        ),
        if (suggested.isNotEmpty) _suggestions(suggested),
        Expanded(
          child: switch (_view) {
            _View.list => _list(filtered),
            _View.kanban => _kanban(filtered),
            _View.calendar => _calendar(filtered),
          },
        ),
      ]),
    );
  }

  Widget _suggestions(List<Task> suggested) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        color: Theme.of(context).colorScheme.secondaryContainer.withValues(alpha: 0.4),
        child: ExpansionTile(
          shape: const Border(),
          leading: const Icon(Icons.auto_awesome),
          title: Text(l.suggestedTasks(suggested.length)),
          subtitle: Text(l.suggestedTasksHint, style: const TextStyle(fontSize: 12)),
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  for (final t in suggested) {
                    await ref.read(taskRepoProvider).approve(t.id);
                  }
                },
                child: Text(l.approveAll),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                children: [for (final t in suggested) TaskTile(t, dense: true)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(List<Task> tasks) {
    final l = context.l10n;
    final open = tasks
        .where((t) => t.status != TaskStatus.done && t.status != TaskStatus.cancelled)
        .toList();
    final closed = tasks.where((t) => !open.contains(t)).toList();
    final overdue = open.where(isOverdue).toList();
    final rest = open.where((t) => !isOverdue(t)).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
      if (open.isEmpty) EmptyHint(l.emptyTasks, icon: Icons.task_alt),
      if (overdue.isNotEmpty) ...[
        SectionHeader(l.overdue),
        for (final t in overdue) TaskTile(t),
      ],
      if (rest.isNotEmpty) ...[
        SectionHeader(l.pendingTasks),
        for (final t in rest) TaskTile(t),
      ],
      if (closed.isNotEmpty)
        SectionHeader('${l.statusDone} (${closed.length})',
            action: _showDone ? l.close : l.seeAll,
            onAction: () => setState(() => _showDone = !_showDone)),
      if (_showDone) for (final t in closed) TaskTile(t),
    ]);
  }

  Widget _kanban(List<Task> tasks) {
    final cs = Theme.of(context).colorScheme;
    final repo = ref.read(taskRepoProvider);
    final columns = [TaskStatus.pending, TaskStatus.inProgress, TaskStatus.done];
    final wide = context.isWide;
    Widget column(String status) {
      final items = tasks.where((t) => t.status == status).toList();
      return DragTarget<Task>(
        onWillAcceptWithDetails: (d) => d.data.status != status,
        onAcceptWithDetails: (d) => repo.setStatus(d.data.id, status),
        builder: (context, candidates, _) => Container(
          width: wide ? null : 300,
          margin: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: candidates.isNotEmpty
                ? cs.primaryContainer.withValues(alpha: 0.5)
                : cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(children: [
            ListTile(
              title: Text(taskStatusLabel(context, status),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              trailing: CircleAvatar(radius: 13, child: Text('${items.length}', style: const TextStyle(fontSize: 12))),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.all(6), children: [
                for (final t in items)
                  LongPressDraggable<Task>(
                    data: t,
                    feedback: Material(
                      color: Colors.transparent,
                      child: SizedBox(width: 280, child: Opacity(opacity: 0.85, child: TaskTile(t, dense: true))),
                    ),
                    childWhenDragging: Opacity(opacity: 0.3, child: TaskTile(t, dense: true)),
                    child: TaskTile(t, dense: true),
                  ),
              ]),
            ),
          ]),
        ),
      );
    }

    if (wide) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 80),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final s in columns) Expanded(child: column(s))],
        ),
      );
    }
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 80),
      children: [for (final s in columns) column(s)],
    );
  }

  Widget _calendar(List<Task> tasks) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final first = _month;
    final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
    final offset = (first.weekday + 6) % 7; // lunes = 0
    final byDay = <int, List<Task>>{};
    for (final t in tasks) {
      final d = t.dueDate;
      if (d != null && d.year == first.year && d.month == first.month) {
        byDay.putIfAbsent(d.day, () => []).add(t);
      }
    }
    final selected = _day != null && _day!.year == first.year && _day!.month == first.month
        ? (byDay[_day!.day] ?? [])
        : <Task>[];
    final undated = tasks
        .where((t) => t.dueDate == null && t.status != TaskStatus.done)
        .toList();

    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
      Row(children: [
        IconButton(
            onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
            icon: const Icon(Icons.chevron_left)),
        Expanded(
          child: Text(
            MaterialLocalizations.of(context).formatMonthYear(_month),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
            onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
            icon: const Icon(Icons.chevron_right)),
      ]),
      Row(children: [
        for (final w in MaterialLocalizations.of(context).narrowWeekdays.skip(1).followedBy(
            MaterialLocalizations.of(context).narrowWeekdays.take(1)))
          Expanded(
              child: Center(
                  child: Text(w, style: TextStyle(color: cs.outline, fontWeight: FontWeight.w600)))),
      ]),
      const SizedBox(height: 4),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: context.isWide ? 1.6 : 0.95,
        children: [
          for (var i = 0; i < offset; i++) const SizedBox(),
          for (var d = 1; d <= daysInMonth; d++)
            _DayCell(
              day: d,
              tasks: byDay[d] ?? const [],
              today: DateUtils.isSameDay(DateTime(first.year, first.month, d), DateTime.now()),
              selected: _day != null && DateUtils.isSameDay(_day, DateTime(first.year, first.month, d)),
              onTap: () => setState(() => _day = DateTime(first.year, first.month, d)),
            ),
        ],
      ),
      if (_day != null) ...[
        SectionHeader(formatDate(_day!, context.localeName)),
        if (selected.isEmpty) EmptyHint(l.emptyTasks, icon: Icons.event_available),
        for (final t in selected) TaskTile(t),
      ],
      if (undated.isNotEmpty) ...[
        SectionHeader('${l.noDate} (${undated.length})'),
        for (final t in undated) TaskTile(t),
      ],
    ]);
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell(
      {required this.day,
      required this.tasks,
      required this.today,
      required this.selected,
      required this.onTap});
  final int day;
  final List<Task> tasks;
  final bool today;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final open = tasks.where((t) => t.status != TaskStatus.done).length;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: selected ? cs.primaryContainer : null,
          border: today ? Border.all(color: cs.primary, width: 1.5) : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$day', style: TextStyle(fontWeight: today ? FontWeight.w800 : FontWeight.w500)),
          if (tasks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < tasks.length.clamp(0, 3); i++)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: open > 0 ? priorityColor(tasks[i].priority) : cs.outline,
                    ),
                  ),
              ]),
            ),
        ]),
      ),
    );
  }
}
