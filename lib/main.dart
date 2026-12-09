import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/paths.dart';
import 'data/backup.dart';
import 'data/database.dart';
import 'data/repositories.dart';
import 'data/settings.dart';
import 'features/recording/recorder_service.dart';
import 'features/transcription/transcription_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPaths.init();
  // Restauración de copia pendiente (se aplica antes de abrir la base).
  await applyPendingRestore();
  final db = AppDatabase();
  SettingsNotifier.initial = await SettingsNotifier.load(db);
  final repo = MeetingRepository(db);
  // Recuperación tras cierres inesperados.
  final recovered = await recoverInterruptedRecordings(repo);
  await recoverTranscriptionJobs(repo);
  runApp(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: NoteliaApp(recoveredRecordings: recovered),
  ));
}
