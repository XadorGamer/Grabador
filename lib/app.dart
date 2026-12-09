import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/theme.dart';
import 'data/settings.dart';
import 'features/assistant/assistant_screen.dart';
import 'features/documents/document_composer_screen.dart';
import 'features/home/home_screen.dart';
import 'features/library/library_screen.dart';
import 'features/meetings/meeting_detail_screen.dart';
import 'features/notes/note_editor_screen.dart';
import 'features/notes/notes_screen.dart';
import 'features/recording/recording_screen.dart';
import 'features/settings/models_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/stats/stats_screen.dart';
import 'features/tasks/tasks_screen.dart';
import 'l10n/gen/app_localizations.dart';
import 'widgets/common.dart';

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) => GoRouter(
      navigatorKey: _rootKey,
      // Solo en depuración: permite abrir una ruta concreta (capturas, QA).
      initialLocation: (kDebugMode && !kIsWeb
              ? Platform.environment['NOTELIA_INITIAL_ROUTE']
              : null) ??
          '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(shell: shell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                  path: '/library',
                  builder: (_, s) => LibraryScreen(
                      initialTab: int.tryParse(s.uri.queryParameters['tab'] ?? '') ?? 0)),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/notes', builder: (_, _) => const NotesScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/tasks', builder: (_, _) => const TasksScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                  path: '/settings', builder: (_, _) => const SettingsScreen()),
            ]),
          ],
        ),
        GoRoute(
            parentNavigatorKey: _rootKey,
            path: '/record',
            builder: (_, _) => const RecordingScreen()),
        GoRoute(
            parentNavigatorKey: _rootKey,
            path: '/meeting/:id',
            builder: (_, s) => MeetingDetailScreen(
                meetingId: s.pathParameters['id']!,
                initialTab: int.tryParse(s.uri.queryParameters['tab'] ?? '') ?? 0)),
        GoRoute(
            parentNavigatorKey: _rootKey,
            path: '/meeting/:id/document',
            builder: (_, s) =>
                DocumentComposerScreen(meetingId: s.pathParameters['id']!)),
        GoRoute(
            parentNavigatorKey: _rootKey,
            path: '/note/:id',
            builder: (_, s) => NoteEditorScreen(
                noteId: s.pathParameters['id']!,
                dictate: s.uri.queryParameters['dictate'] == '1')),
        GoRoute(
            parentNavigatorKey: _rootKey,
            path: '/models',
            builder: (_, _) => const ModelsScreen()),
        GoRoute(
            parentNavigatorKey: _rootKey,
            path: '/assistant',
            builder: (_, s) =>
                AssistantScreen(meetingId: s.uri.queryParameters['meeting'])),
        GoRoute(
            parentNavigatorKey: _rootKey,
            path: '/stats',
            builder: (_, _) => const StatsScreen()),
      ],
    ));

class NoteliaApp extends ConsumerWidget {
  const NoteliaApp({super.key, this.recoveredRecordings = 0});
  final int recoveredRecordings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp.router(
      title: 'Notelia AI',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: settings.themeMode,
      locale: settings.localeCode == null ? null : Locale(settings.localeCode!),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Español si el idioma del dispositivo no es compatible.
      localeResolutionCallback: (locale, supported) =>
          supported.firstWhere((l) => l.languageCode == locale?.languageCode,
              orElse: () => const Locale('es')),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => _RecoveryNotice(
          count: recoveredRecordings, child: child ?? const SizedBox()),
    );
  }
}

class _RecoveryNotice extends StatefulWidget {
  const _RecoveryNotice({required this.count, required this.child});
  final int count;
  final Widget child;
  @override
  State<_RecoveryNotice> createState() => _RecoveryNoticeState();
}

class _RecoveryNoticeState extends State<_RecoveryNotice> {
  bool _shown = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_shown && widget.count > 0) {
      _shown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _rootKey.currentContext;
        if (ctx != null) ctx.toast(ctx.l10n.interruptedRecordings(widget.count));
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
