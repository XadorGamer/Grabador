import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../recording/recorder_service.dart';
import '../recording/start_meeting.dart';

/// Navegación adaptable: barra inferior en móvil, barra lateral en escritorio.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  void _go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final rec = ref.watch(recorderProvider);
    final items = [
      (Icons.home_outlined, Icons.home, l.navHome),
      (Icons.folder_open_outlined, Icons.folder, l.navLibrary),
      (Icons.sticky_note_2_outlined, Icons.sticky_note_2, l.navNotes),
      (Icons.task_alt_outlined, Icons.task_alt, l.navTasks),
      (Icons.settings_outlined, Icons.settings, l.navSettings),
    ];
    final banner = rec.active ? _RecordingBanner(state: rec) : null;

    if (context.isWide) {
      return Scaffold(
        body: Row(children: [
          Container(
            width: 248,
            color: Theme.of(context).navigationRailTheme.backgroundColor,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Row(children: [
                      const _Logo(),
                      const SizedBox(width: 10),
                      Text('Notelia AI',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: FilledButton.icon(
                      onPressed: rec.active
                          ? () => context.push('/record')
                          : () => showStartMeetingSheet(context, ref),
                      icon: Icon(rec.active ? Icons.graphic_eq : Icons.mic),
                      label: Text(rec.active ? l.recording : l.newMeeting),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (var i = 0; i < items.length; i++)
                    _SideItem(
                      icon: shell.currentIndex == i ? items[i].$2 : items[i].$1,
                      label: items[i].$3,
                      selected: shell.currentIndex == i,
                      onTap: () => _go(i),
                    ),
                  _SideItem(
                      icon: Icons.auto_awesome_outlined,
                      label: l.navAssistant,
                      selected: false,
                      onTap: () => context.push('/assistant')),
                  _SideItem(
                      icon: Icons.insights_outlined,
                      label: l.navStats,
                      selected: false,
                      onTap: () => context.push('/stats')),
                ],
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(children: [
              ?banner,
              Expanded(child: shell),
            ]),
          ),
        ]),
      );
    }
    return Scaffold(
      body: Column(children: [
        if (banner != null) SafeArea(bottom: false, child: banner),
        Expanded(child: shell),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _go,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: [
          for (final it in items)
            NavigationDestination(
                icon: Icon(it.$1), selectedIcon: Icon(it.$2), label: it.$3),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [NoteliaColors.violet, Color(0xFF4F46E5)]),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.graphic_eq, color: Colors.white, size: 20),
      );
}

class _SideItem extends StatelessWidget {
  const _SideItem(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: selected ? cs.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(icon,
                  size: 22,
                  color: selected ? cs.onPrimaryContainer : cs.onSurfaceVariant),
              const SizedBox(width: 14),
              Text(label,
                  style: TextStyle(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? cs.onPrimaryContainer : cs.onSurface)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RecordingBanner extends StatelessWidget {
  const _RecordingBanner({required this.state});
  final RecorderState state;
  @override
  Widget build(BuildContext context) {
    final paused = state.phase == RecPhase.paused;
    return Material(
      color: paused ? Colors.orange.shade700 : NoteliaColors.recording,
      child: InkWell(
        onTap: () => context.push('/record'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            Icon(paused ? Icons.pause_circle : Icons.fiber_manual_record,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
                '${paused ? context.l10n.paused : context.l10n.recording} · ${formatDuration(state.elapsed)}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
            const Spacer(),
            const Icon(Icons.chevron_right, color: Colors.white),
          ]),
        ),
      ),
    );
  }
}
