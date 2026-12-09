import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/ids.dart';
import '../core/paths.dart';
import 'database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final meetingRepoProvider =
    Provider((ref) => MeetingRepository(ref.watch(databaseProvider)));
final noteRepoProvider =
    Provider((ref) => NoteRepository(ref.watch(databaseProvider)));
final taskRepoProvider =
    Provider((ref) => TaskRepository(ref.watch(databaseProvider)));
final projectRepoProvider =
    Provider((ref) => ProjectRepository(ref.watch(databaseProvider)));
final documentRepoProvider =
    Provider((ref) => DocumentRepository(ref.watch(databaseProvider)));

class Participant {
  Participant(this.name, [this.role = '']);
  final String name;
  final String role;
  Map<String, dynamic> toJson() => {'name': name, 'role': role};
  static List<Participant> listFrom(String json) {
    try {
      final l = jsonDecode(json) as List;
      return l
          .map((e) => Participant(
              (e['name'] ?? '').toString(), (e['role'] ?? '').toString()))
          .where((p) => p.name.trim().isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static String listTo(List<Participant> l) =>
      jsonEncode(l.map((e) => e.toJson()).toList());
}

class MeetingRepository {
  MeetingRepository(this.db);
  final AppDatabase db;

  Stream<List<Meeting>> watchAll({bool trashed = false, int? limit}) {
    final q = db.select(db.meetings)
      ..where((m) => trashed ? m.deletedAt.isNotNull() : m.deletedAt.isNull())
      ..orderBy([(m) => OrderingTerm.desc(m.startedAt)]);
    if (limit != null) q.limit(limit);
    return q.watch();
  }

  Stream<Meeting?> watch(String id) =>
      (db.select(db.meetings)..where((m) => m.id.equals(id)))
          .watchSingleOrNull();

  Future<Meeting?> get(String id) =>
      (db.select(db.meetings)..where((m) => m.id.equals(id))).getSingleOrNull();

  Future<List<Meeting>> byStatus(String status) =>
      (db.select(db.meetings)..where((m) => m.status.equals(status))).get();

  Future<Meeting> create(MeetingsCompanion data) async {
    final now = DateTime.now();
    final id = data.id.present ? data.id.value : newId();
    await db.into(db.meetings).insert(data.copyWith(
          id: Value(id),
          createdAt: Value(now),
          updatedAt: Value(now),
          startedAt: data.startedAt.present ? data.startedAt : Value(now),
        ));
    return (await get(id))!;
  }

  Future<void> update(String id, MeetingsCompanion data) =>
      (db.update(db.meetings)..where((m) => m.id.equals(id)))
          .write(data.copyWith(updatedAt: Value(DateTime.now())));

  Future<void> moveToTrash(String id) =>
      update(id, MeetingsCompanion(deletedAt: Value(DateTime.now())));
  Future<void> restore(String id) =>
      update(id, const MeetingsCompanion(deletedAt: Value(null)));

  /// Eliminación definitiva: borra filas relacionadas y archivos.
  Future<void> deleteForever(String id) async {
    final m = await get(id);
    await db.transaction(() async {
      await (db.delete(db.transcriptSegments)
            ..where((t) => t.meetingId.equals(id)))
          .go();
      await (db.delete(db.markers)..where((t) => t.meetingId.equals(id))).go();
      await (db.delete(db.speakers)..where((t) => t.meetingId.equals(id)))
          .go();
      await (db.delete(db.analyses)..where((t) => t.meetingId.equals(id)))
          .go();
      await (db.delete(db.transcriptionJobs)
            ..where((t) => t.meetingId.equals(id)))
          .go();
      await (db.delete(db.meetings)..where((t) => t.id.equals(id))).go();
    });
    if (m?.audioPath != null) {
      final f = File(AppPaths.instance.abs(m!.audioPath!));
      if (await f.exists()) await f.delete();
    }
  }

  // Marcadores
  Stream<List<Marker>> watchMarkers(String meetingId) =>
      (db.select(db.markers)
            ..where((m) => m.meetingId.equals(meetingId))
            ..orderBy([(m) => OrderingTerm.asc(m.positionMs)]))
          .watch();
  Future<List<Marker>> markers(String meetingId) =>
      (db.select(db.markers)
            ..where((m) => m.meetingId.equals(meetingId))
            ..orderBy([(m) => OrderingTerm.asc(m.positionMs)]))
          .get();
  Future<void> addMarker(String meetingId, int positionMs,
          {String label = '', String kind = 'manual'}) =>
      db.into(db.markers).insert(MarkersCompanion.insert(
          id: newId(),
          meetingId: meetingId,
          positionMs: positionMs,
          label: Value(label),
          kind: Value(kind),
          createdAt: DateTime.now()));
  Future<void> deleteMarker(String id) =>
      (db.delete(db.markers)..where((m) => m.id.equals(id))).go();

  // Transcripción
  Stream<List<TranscriptSegment>> watchSegments(String meetingId) =>
      (db.select(db.transcriptSegments)
            ..where((s) => s.meetingId.equals(meetingId))
            ..orderBy([(s) => OrderingTerm.asc(s.startMs)]))
          .watch();
  Future<List<TranscriptSegment>> segments(String meetingId) =>
      (db.select(db.transcriptSegments)
            ..where((s) => s.meetingId.equals(meetingId))
            ..orderBy([(s) => OrderingTerm.asc(s.startMs)]))
          .get();

  Future<void> addSegments(
      String meetingId, List<({int startMs, int endMs, String text, int? speaker})> segs) async {
    if (segs.isEmpty) return;
    final last = await (db.selectOnly(db.transcriptSegments)
          ..addColumns([db.transcriptSegments.idx.max()])
          ..where(db.transcriptSegments.meetingId.equals(meetingId)))
        .map((r) => r.read(db.transcriptSegments.idx.max()))
        .getSingleOrNull();
    var idx = (last ?? -1) + 1;
    await db.batch((b) {
      for (final s in segs) {
        b.insert(
            db.transcriptSegments,
            TranscriptSegmentsCompanion.insert(
              id: newId(),
              meetingId: meetingId,
              idx: idx++,
              startMs: s.startMs,
              endMs: s.endMs,
              content: s.text,
              speaker: Value(s.speaker),
            ));
      }
    });
  }

  Future<void> clearSegments(String meetingId) =>
      (db.delete(db.transcriptSegments)
            ..where((s) => s.meetingId.equals(meetingId)))
          .go();

  Future<void> updateSegment(String id, {String? text, int? speaker}) =>
      (db.update(db.transcriptSegments)..where((s) => s.id.equals(id))).write(
          TranscriptSegmentsCompanion(
              content: text == null ? const Value.absent() : Value(text),
              speaker: speaker == null ? const Value.absent() : Value(speaker),
              edited: const Value(true)));

  // Interlocutores
  Stream<List<Speaker>> watchSpeakers(String meetingId) =>
      (db.select(db.speakers)
            ..where((s) => s.meetingId.equals(meetingId))
            ..orderBy([(s) => OrderingTerm.asc(s.speakerIndex)]))
          .watch();
  Future<List<Speaker>> speakers(String meetingId) =>
      (db.select(db.speakers)..where((s) => s.meetingId.equals(meetingId)))
          .get();
  Future<void> upsertSpeaker(
          String meetingId, int index, String name, int color) =>
      db.into(db.speakers).insertOnConflictUpdate(SpeakersCompanion.insert(
          meetingId: meetingId,
          speakerIndex: index,
          name: name,
          color: color));

  // Trabajos de transcripción
  Future<TranscriptionJob?> job(String meetingId) =>
      (db.select(db.transcriptionJobs)
            ..where((j) => j.meetingId.equals(meetingId)))
          .getSingleOrNull();
  Stream<TranscriptionJob?> watchJob(String meetingId) =>
      (db.select(db.transcriptionJobs)
            ..where((j) => j.meetingId.equals(meetingId)))
          .watchSingleOrNull();
  Future<void> saveJob(TranscriptionJobsCompanion j) => db
      .into(db.transcriptionJobs)
      .insertOnConflictUpdate(j.copyWith(updatedAt: Value(DateTime.now())));
  Future<List<TranscriptionJob>> unfinishedJobs() =>
      (db.select(db.transcriptionJobs)
            ..where((j) => j.status.isIn(['running', 'paused', 'failed'])))
          .get();

  // Análisis (versionados)
  Stream<List<Analyse>> watchAnalyses(String meetingId) =>
      (db.select(db.analyses)
            ..where((a) => a.meetingId.equals(meetingId))
            ..orderBy([(a) => OrderingTerm.desc(a.createdAt)]))
          .watch();
  Future<Analyse?> latestAnalysis(String meetingId) =>
      (db.select(db.analyses)
            ..where((a) => a.meetingId.equals(meetingId))
            ..orderBy([(a) => OrderingTerm.desc(a.createdAt)])
            ..limit(1))
          .getSingleOrNull();
  Future<String> saveAnalysis(String meetingId, String mode, String provider,
      String model, String json) async {
    final id = newId();
    await db.into(db.analyses).insert(AnalysesCompanion.insert(
        id: id,
        meetingId: meetingId,
        mode: mode,
        provider: provider,
        model: model,
        json: json,
        createdAt: DateTime.now()));
    return id;
  }

  Future<void> updateAnalysisJson(String id, String json) =>
      (db.update(db.analyses)..where((a) => a.id.equals(id)))
          .write(AnalysesCompanion(json: Value(json)));

  /// Búsqueda textual en títulos y transcripciones.
  Future<List<Meeting>> search(String q) async {
    final like = '%${q.replaceAll('%', '')}%';
    final ids = await (db.selectOnly(db.transcriptSegments, distinct: true)
          ..addColumns([db.transcriptSegments.meetingId])
          ..where(db.transcriptSegments.content.like(like)))
        .map((r) => r.read(db.transcriptSegments.meetingId)!)
        .get();
    return (db.select(db.meetings)
          ..where((m) =>
              m.deletedAt.isNull() &
              (m.title.like(like) |
                  m.objective.like(like) |
                  m.participants.like(like) |
                  m.id.isIn(ids))))
        .get();
  }
}

class NoteRepository {
  NoteRepository(this.db);
  final AppDatabase db;

  Stream<List<Note>> watchAll(
      {bool archived = false, bool trashed = false, String? meetingId}) {
    final q = db.select(db.notes)
      ..where((n) {
        Expression<bool> e =
            trashed ? n.deletedAt.isNotNull() : n.deletedAt.isNull();
        if (!trashed) e = e & n.archived.equals(archived);
        if (meetingId != null) e = e & n.meetingId.equals(meetingId);
        return e;
      })
      ..orderBy([
        (n) => OrderingTerm.desc(n.pinned),
        (n) => OrderingTerm.desc(n.updatedAt)
      ]);
    return q.watch();
  }

  Future<Note?> get(String id) =>
      (db.select(db.notes)..where((n) => n.id.equals(id))).getSingleOrNull();
  Stream<Note?> watch(String id) =>
      (db.select(db.notes)..where((n) => n.id.equals(id))).watchSingleOrNull();

  Future<String> create(
      {String title = '',
      String body = '',
      String? meetingId,
      int? positionMs}) async {
    final id = newId();
    final now = DateTime.now();
    await db.into(db.notes).insert(NotesCompanion.insert(
        id: id,
        title: title,
        body: Value(body),
        meetingId: Value(meetingId),
        positionMs: Value(positionMs),
        createdAt: now,
        updatedAt: now));
    return id;
  }

  Future<void> update(String id, NotesCompanion data) =>
      (db.update(db.notes)..where((n) => n.id.equals(id)))
          .write(data.copyWith(updatedAt: Value(DateTime.now())));

  Future<void> trash(String id) =>
      update(id, NotesCompanion(deletedAt: Value(DateTime.now())));
  Future<void> restore(String id) =>
      update(id, const NotesCompanion(deletedAt: Value(null)));
  Future<void> deleteForever(String id) =>
      (db.delete(db.notes)..where((n) => n.id.equals(id))).go();

  Future<List<Note>> search(String q) {
    final like = '%${q.replaceAll('%', '')}%';
    return (db.select(db.notes)
          ..where((n) =>
              n.deletedAt.isNull() & (n.title.like(like) | n.body.like(like))))
        .get();
  }
}

class TaskRepository {
  TaskRepository(this.db);
  final AppDatabase db;

  Stream<List<Task>> watchAll({bool? approved = true, String? meetingId}) {
    final q = db.select(db.tasks)
      ..where((t) {
        Expression<bool> e = t.deletedAt.isNull();
        if (approved != null) e = e & t.approved.equals(approved);
        if (meetingId != null) e = e & t.meetingId.equals(meetingId);
        return e;
      })
      ..orderBy([
        (t) => OrderingTerm.asc(t.dueDate, nulls: NullsOrder.last),
        (t) => OrderingTerm.desc(t.priority),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    return q.watch();
  }

  Future<List<Task>> all({String? meetingId}) => (db.select(db.tasks)
        ..where((t) {
          Expression<bool> e = t.deletedAt.isNull();
          if (meetingId != null) e = e & t.meetingId.equals(meetingId);
          return e;
        }))
      .get();

  Future<String> create(TasksCompanion data) async {
    final id = newId();
    final now = DateTime.now();
    await db.into(db.tasks).insert(data.copyWith(
        id: Value(id), createdAt: Value(now), updatedAt: Value(now)));
    return id;
  }

  Future<void> update(String id, TasksCompanion data) =>
      (db.update(db.tasks)..where((t) => t.id.equals(id)))
          .write(data.copyWith(updatedAt: Value(DateTime.now())));

  Future<void> setStatus(String id, String status) =>
      update(id, TasksCompanion(status: Value(status)));
  Future<void> approve(String id) =>
      update(id, const TasksCompanion(approved: Value(true)));
  Future<void> delete(String id) =>
      update(id, TasksCompanion(deletedAt: Value(DateTime.now())));
  Future<void> discardSuggestion(String id) =>
      (db.delete(db.tasks)..where((t) => t.id.equals(id))).go();
}

class ProjectRepository {
  ProjectRepository(this.db);
  final AppDatabase db;
  Stream<List<Project>> watchAll() => (db.select(db.projects)
        ..where((p) => p.deletedAt.isNull())
        ..orderBy([(p) => OrderingTerm.asc(p.name)]))
      .watch();
  Future<String> create(String name, int color) async {
    final id = newId();
    await db.into(db.projects).insert(ProjectsCompanion.insert(
        id: id, name: name, color: Value(color), createdAt: DateTime.now()));
    return id;
  }

  Future<void> rename(String id, String name) =>
      (db.update(db.projects)..where((p) => p.id.equals(id)))
          .write(ProjectsCompanion(name: Value(name)));
  Future<void> delete(String id) =>
      (db.update(db.projects)..where((p) => p.id.equals(id)))
          .write(ProjectsCompanion(deletedAt: Value(DateTime.now())));

  Stream<List<Folder>> watchFolders() => (db.select(db.folders)
        ..where((f) => f.deletedAt.isNull())
        ..orderBy([(f) => OrderingTerm.asc(f.name)]))
      .watch();
  Future<String> createFolder(String name, {String? parentId}) async {
    final id = newId();
    await db.into(db.folders).insert(FoldersCompanion.insert(
        id: id,
        name: name,
        parentId: Value(parentId),
        createdAt: DateTime.now()));
    return id;
  }

  Future<void> deleteFolder(String id) =>
      (db.update(db.folders)..where((p) => p.id.equals(id)))
          .write(FoldersCompanion(deletedAt: Value(DateTime.now())));
}

class DocumentRepository {
  DocumentRepository(this.db);
  final AppDatabase db;

  Stream<List<Document>> watchAll({String? meetingId, int? limit}) {
    final q = db.select(db.documents)
      ..where((d) {
        Expression<bool> e = d.deletedAt.isNull();
        if (meetingId != null) e = e & d.meetingId.equals(meetingId);
        return e;
      })
      ..orderBy([(d) => OrderingTerm.desc(d.createdAt)]);
    if (limit != null) q.limit(limit);
    return q.watch();
  }

  Future<int> nextVersion(String? meetingId, String docType) async {
    final q = db.selectOnly(db.documents)
      ..addColumns([db.documents.version.max()])
      ..where(db.documents.docType.equals(docType) &
          (meetingId == null
              ? db.documents.meetingId.isNull()
              : db.documents.meetingId.equals(meetingId)));
    final v = await q.map((r) => r.read(db.documents.version.max())).getSingle();
    return (v ?? 0) + 1;
  }

  Future<void> add(DocumentsCompanion d) => db.into(db.documents).insert(d);

  Future<void> delete(String id) =>
      (db.update(db.documents)..where((d) => d.id.equals(id)))
          .write(DocumentsCompanion(deletedAt: Value(DateTime.now())));
}
