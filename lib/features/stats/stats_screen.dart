import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../widgets/common.dart';

class StatsData {
  StatsData({
    required this.totalMs,
    required this.meetings,
    required this.notes,
    required this.docs,
    required this.tasksPending,
    required this.tasksDone,
    required this.weekly,
    required this.byProject,
    required this.aiUsage,
  });
  final int totalMs;
  final int meetings;
  final int notes;
  final int docs;
  final int tasksPending;
  final int tasksDone;

  /// (inicio de semana, minutos grabados), últimas 8 semanas.
  final List<(DateTime, double)> weekly;
  final List<(String, int)> byProject;
  final Map<String, int> aiUsage;
}

final statsProvider = FutureProvider.autoDispose<StatsData>((ref) async {
  final db = ref.watch(databaseProvider);
  final meetings =
      await (db.select(db.meetings)..where((m) => m.deletedAt.isNull())).get();
  final notes = await (db.select(db.notes)..where((n) => n.deletedAt.isNull())).get();
  final docs = await (db.select(db.documents)..where((d) => d.deletedAt.isNull())).get();
  final tasks = await (db.select(db.tasks)
        ..where((t) => t.deletedAt.isNull() & t.approved.equals(true)))
      .get();
  final projects = await db.select(db.projects).get();
  final analyses = await db.select(db.analyses).get();

  final now = DateTime.now();
  final thisMonday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
  final weeks = [for (var i = 7; i >= 0; i--) thisMonday.subtract(Duration(days: 7 * i))];
  final weekly = [
    for (final w in weeks)
      (
        w,
        meetings
                .where((m) =>
                    !m.startedAt.isBefore(w) &&
                    m.startedAt.isBefore(w.add(const Duration(days: 7))))
                .fold<int>(0, (a, m) => a + m.durationMs) /
            60000.0
      )
  ];
  final names = {for (final p in projects) p.id: p.name};
  final perProject = <String, int>{};
  for (final m in meetings) {
    final k = m.projectId == null ? '' : (names[m.projectId] ?? '');
    perProject[k] = (perProject[k] ?? 0) + m.durationMs;
  }
  final byProject = perProject.entries.map((e) => (e.key, e.value)).toList()
    ..sort((a, b) => b.$2.compareTo(a.$2));
  final ai = <String, int>{};
  for (final a in analyses) {
    ai[a.provider] = (ai[a.provider] ?? 0) + 1;
  }
  return StatsData(
    totalMs: meetings.fold(0, (a, m) => a + m.durationMs),
    meetings: meetings.length,
    notes: notes.length,
    docs: docs.length,
    tasksPending: tasks.where((t) => t.status == TaskStatus.pending || t.status == TaskStatus.inProgress).length,
    tasksDone: tasks.where((t) => t.status == TaskStatus.done).length,
    weekly: weekly,
    byProject: byProject.take(8).toList(),
    aiUsage: ai,
  );
});

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(statsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.stats)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l.error('$e'))),
        data: (s) => ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 12, runSpacing: 12, children: [
            _Tile(l.hoursRecorded,
                s.totalMs >= 3600000 ? (s.totalMs / 3600000).toStringAsFixed(1) : formatMs(s.totalMs),
                Icons.schedule),
            _Tile(l.meetingsCount, '${s.meetings}', Icons.graphic_eq),
            _Tile(l.notesCount, '${s.notes}', Icons.sticky_note_2_outlined),
            _Tile(l.docsCount, '${s.docs}', Icons.description_outlined),
            _Tile(l.tasksPending, '${s.tasksPending}', Icons.pending_actions),
            _Tile(l.tasksDone, '${s.tasksDone}', Icons.task_alt),
          ]),
          SectionHeader(l.weeklyActivity),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
              child: SizedBox(height: 220, child: _WeeklyChart(s.weekly)),
            ),
          ),
          SectionHeader(l.byProject),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: s.byProject.isEmpty
                  ? Text(l.noResults)
                  : Column(children: [
                      for (final (name, ms) in s.byProject)
                        _HBar(
                          label: name.isEmpty ? l.noProject : name,
                          value: formatMs(ms),
                          fraction: s.byProject.first.$2 == 0 ? 0 : ms / s.byProject.first.$2,
                        ),
                    ]),
            ),
          ),
          SectionHeader(l.aiUsage),
          Card(
            child: Column(children: [
              if (s.aiUsage.isEmpty) ListTile(title: Text(l.noResults)),
              for (final e in s.aiUsage.entries)
                ListTile(
                  dense: true,
                  leading: Icon(e.key == 'extractive' || e.key == 'ollama' || e.key == 'openai_compatible'
                      ? Icons.lock_outline
                      : Icons.cloud_outlined),
                  title: Text(e.key == 'extractive' ? l.providerLocal : e.key),
                  trailing: Text('${e.value}'),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, this.icon);
  final String label;
  final String value;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 170,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: cs.primary, size: 20),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            Text(label, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart(this.data);
  final List<(DateTime, double)> data;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final maxY = data.fold<double>(0, (a, e) => e.$2 > a ? e.$2 : a);
    final locale = context.localeName;
    final top = maxY <= 0 ? 10.0 : (maxY * 1.15).ceilToDouble();
    final interval = top <= 4 ? 1.0 : (top / 4).ceilToDouble();
    return BarChart(BarChartData(
      maxY: top < interval * 2 ? interval * 2 : top,
      gridData: FlGridData(
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: cs.outlineVariant.withValues(alpha: 0.5), strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            interval: interval,
            getTitlesWidget: (v, meta) => SideTitleWidget(
              meta: meta,
              child: Text('${v.round()}m', style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (v, meta) => SideTitleWidget(
              meta: meta,
              child: Text(formatDate(data[v.toInt()].$1, locale).split(' ').take(2).join(' '),
                  style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
            ),
          ),
        ),
      ),
      barTouchData: BarTouchData(
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (_) => cs.inverseSurface,
          getTooltipItem: (g, _, rod, _) => BarTooltipItem(
            '${formatDate(data[g.x].$1, locale)}\n${formatMs((rod.toY * 60000).round())}',
            TextStyle(color: cs.onInverseSurface, fontSize: 12),
          ),
        ),
      ),
      barGroups: [
        for (var i = 0; i < data.length; i++)
          BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: data[i].$2,
              width: 14,
              color: cs.primary,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            ),
          ]),
      ],
    ));
  }
}

class _HBar extends StatelessWidget {
  const _HBar({required this.label, required this.value, required this.fraction});
  final String label;
  final String value;
  final double fraction;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        SizedBox(width: 120, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
        Expanded(
          child: LayoutBuilder(
            builder: (_, c) => Align(
              alignment: Alignment.centerLeft,
              child: Container(
                height: 12,
                width: (c.maxWidth * fraction).clamp(4.0, c.maxWidth),
                decoration: BoxDecoration(
                    color: cs.primary, borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(width: 64, child: Text(value, textAlign: TextAlign.right)),
      ]),
    );
  }
}
