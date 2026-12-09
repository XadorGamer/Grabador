import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;

import '../core/paths.dart';

part 'database.g.dart';

/// Estados de una reunión a lo largo del flujo principal.
abstract final class MeetingStatus {
  static const recording = 'recording';
  static const interrupted = 'interrupted';
  static const recorded = 'recorded';
  static const transcribing = 'transcribing';
  static const transcribed = 'transcribed';
  static const analyzed = 'analyzed';
}

abstract final class TaskStatus {
  static const pending = 'pending';
  static const inProgress = 'in_progress';
  static const done = 'done';
  static const cancelled = 'cancelled';
  static const all = [pending, inProgress, done, cancelled];
}

class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get color => integer().withDefault(const Constant(0xFF7C3AED))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

class Folders extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get parentId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

class Meetings extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get projectId => text().nullable()();
  TextColumn get folderId => text().nullable()();
  /// Lista JSON de participantes: [{"name": "...", "role": "..."}].
  TextColumn get participants => text().withDefault(const Constant('[]'))();
  TextColumn get location => text().withDefault(const Constant(''))();
  TextColumn get objective => text().withDefault(const Constant(''))();
  TextColumn get meetingType => text().withDefault(const Constant(''))();
  /// Modo de procesamiento: business, project, academic, conference,
  /// interview, brainstorm, personal, custom.
  TextColumn get mode => text().withDefault(const Constant('business'))();
  TextColumn get customInstructions => text().withDefault(const Constant(''))();
  TextColumn get tags => text().withDefault(const Constant(''))();
  DateTimeColumn get scheduledAt => dateTime().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  /// Ruta relativa al directorio de datos de la app.
  TextColumn get audioPath => text().nullable()();
  IntColumn get audioBytes => integer().withDefault(const Constant(0))();
  TextColumn get status => text()();
  TextColumn get language => text().nullable()();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class Markers extends Table {
  TextColumn get id => text()();
  TextColumn get meetingId => text()();
  IntColumn get positionMs => integer()();
  TextColumn get label => text().withDefault(const Constant(''))();
  /// manual | smart
  TextColumn get kind => text().withDefault(const Constant('manual'))();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class TranscriptSegments extends Table {
  TextColumn get id => text()();
  TextColumn get meetingId => text()();
  IntColumn get idx => integer()();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer()();
  TextColumn get content => text()();
  IntColumn get speaker => integer().nullable()();
  BoolColumn get edited => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}

class Speakers extends Table {
  TextColumn get meetingId => text()();
  IntColumn get speakerIndex => integer()();
  TextColumn get name => text()();
  IntColumn get color => integer()();
  @override
  Set<Column> get primaryKey => {meetingId, speakerIndex};
}

/// Estado de una transcripción en curso, para poder reanudarla.
class TranscriptionJobs extends Table {
  TextColumn get meetingId => text()();
  TextColumn get modelId => text()();
  IntColumn get processedMs => integer().withDefault(const Constant(0))();
  IntColumn get totalMs => integer().withDefault(const Constant(0))();
  /// running | paused | failed | done
  TextColumn get status => text()();
  TextColumn get error => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {meetingId};
}

class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  /// Contenido en Markdown.
  TextColumn get body => text().withDefault(const Constant(''))();
  TextColumn get meetingId => text().nullable()();
  TextColumn get projectId => text().nullable()();
  TextColumn get folderId => text().nullable()();
  IntColumn get positionMs => integer().nullable()();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get assignee => text().withDefault(const Constant(''))();
  DateTimeColumn get dueDate => dateTime().nullable()();
  /// Fecha límite tal como se mencionó, cuando no es una fecha exacta.
  TextColumn get dueText => text().withDefault(const Constant(''))();
  /// 0 baja, 1 media, 2 alta, 3 urgente.
  IntColumn get priority => integer().withDefault(const Constant(1))();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get projectId => text().nullable()();
  TextColumn get meetingId => text().nullable()();
  IntColumn get sourceMs => integer().nullable()();
  TextColumn get sourceQuote => text().withDefault(const Constant(''))();
  /// Las tareas detectadas por IA requieren aprobación.
  BoolColumn get approved => boolean().withDefault(const Constant(true))();
  DateTimeColumn get reminderAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Cada análisis es una versión: nunca se sobrescriben.
class Analyses extends Table {
  TextColumn get id => text()();
  TextColumn get meetingId => text()();
  TextColumn get mode => text()();
  TextColumn get provider => text()();
  TextColumn get model => text()();
  TextColumn get json => text()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class Documents extends Table {
  TextColumn get id => text()();
  TextColumn get meetingId => text().nullable()();
  TextColumn get docType => text()();
  TextColumn get title => text()();
  TextColumn get format => text()();
  TextColumn get path => text()();
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class DocTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get json => text()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [
  Projects,
  Folders,
  Meetings,
  Markers,
  TranscriptSegments,
  Speakers,
  TranscriptionJobs,
  Notes,
  Tasks,
  Analyses,
  Documents,
  DocTemplates,
  AppSettings,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ??
            driftDatabase(
              name: 'notelia',
              native: DriftNativeOptions(
                  databasePath: () async =>
                      p.join(AppPaths.instance.root, 'notelia.sqlite')),
            ));

  /// Incrementar al cambiar el esquema y añadir el paso en [migration].
  /// Las migraciones nunca deben borrar datos del usuario.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
        },
        onUpgrade: (m, from, to) async {
          // Pasos de migración incrementales irán aquí (from < N).
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await customStatement('PRAGMA journal_mode = WAL');
        },
      );

  Future<void> _createIndexes() async {
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_segments_meeting ON transcript_segments (meeting_id, idx)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_markers_meeting ON markers (meeting_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_tasks_meeting ON tasks (meeting_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_notes_meeting ON notes (meeting_id)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_docs_meeting ON documents (meeting_id)');
  }
}
