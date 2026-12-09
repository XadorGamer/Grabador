// Genera un directorio de datos de demostración usando el código real de la
// app (transcripción Whisper local, análisis extractivo, documentos). Se usa
// para capturas de pantalla y pruebas manuales en escritorio.
//
//   NOTELIA_SEED_DIR=/ruta/datos  NOTELIA_TEST_MODELS=/ruta/modelos
//   NOTELIA_TEST_WAV=reunion.wav  NOTELIA_SHERPA_LIB=/ruta/sherpa_linux
//   flutter test test/seed_demo_test.dart
//
// Se omite si las variables no están definidas.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notelia_ai/core/paths.dart';
import 'package:notelia_ai/data/database.dart';
import 'package:notelia_ai/data/repositories.dart';
import 'package:notelia_ai/features/ai/analysis_service.dart';
import 'package:notelia_ai/features/documents/doc_model.dart';
import 'package:notelia_ai/features/documents/document_service.dart';
import 'package:notelia_ai/features/recording/wav.dart';
import 'package:notelia_ai/features/transcription/engine.dart';
import 'package:notelia_ai/features/transcription/model_catalog.dart';
import 'package:path/path.dart' as p;

void main() {
  final env = Platform.environment;
  final root = env['NOTELIA_SEED_DIR'];
  final models = env['NOTELIA_TEST_MODELS'];
  final wav = env['NOTELIA_TEST_WAV'];
  final lib = env['NOTELIA_SHERPA_LIB'];
  final skip = [root, models, wav, lib].contains(null);

  test('seed demo data', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await AppPaths.init(overrideRoot: root);
    final db = AppDatabase(NativeDatabase(File(p.join(root!, 'notelia.sqlite'))));
    final c = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
    final meetings = c.read(meetingRepoProvider);

    // Modelo instalado en la carpeta de la app.
    final m = asrModelById('whisper-base')!;
    final mdir = Directory(p.join(AppPaths.instance.modelsDir, m.id))..createSync(recursive: true);
    for (final f in m.files) {
      File(p.join(models!, 'sherpa-onnx-whisper-base', f)).copySync(p.join(mdir.path, f));
    }
    File(p.join(models!, 'silero_vad.onnx'))
        .copySync(p.join(AppPaths.instance.modelsDir, vadModelFile));

    final projectId =
        await c.read(projectRepoProvider).create('App móvil', 0xFF7C3AED);
    await c.read(projectRepoProvider).create('Investigación', 0xFF0F766E);

    final audio = p.join(AppPaths.instance.audioDir, 'demo.wav');
    File(wav!).copySync(audio);
    final info = await readWavInfo(audio);
    final durMs = info.duration.inMilliseconds;
    final started = DateTime.now().subtract(const Duration(hours: 3));
    final meeting = await meetings.create(MeetingsCompanion(
      title: const Value('Revisión de lanzamiento app móvil'),
      projectId: Value(projectId),
      participants: Value(Participant.listTo(
          [Participant('Laura', 'Diseño'), Participant('Carlos', 'Desarrollo')])),
      location: const Value('Sala 2 / videollamada'),
      objective: const Value('Revisar el lanzamiento y definir el plan de trabajo'),
      meetingType: const Value('Seguimiento'),
      startedAt: Value(started),
      endedAt: Value(started.add(Duration(milliseconds: durMs))),
      durationMs: Value(durMs),
      audioPath: Value(AppPaths.instance.rel(audio)),
      audioBytes: Value(File(audio).lengthSync()),
      status: const Value(MeetingStatus.recorded),
    ));
    await meetings.addMarker(meeting.id, 14000, label: 'Fecha de lanzamiento');

    final run = await TranscriptionRun.start(TranscribeRequest(
      wavPath: audio,
      modelDir: mdir.path,
      model: m,
      vadPath: p.join(AppPaths.instance.modelsDir, vadModelFile),
      language: 'es',
      nativeLibPath: lib,
    ));
    final segs = <({int startMs, int endMs, String text, int? speaker})>[];
    var turn = 0;
    await for (final e in run.events) {
      if (e is SegmentEvent) {
        // Alternancia de interlocutores del audio de demostración.
        segs.add((startMs: e.startMs, endMs: e.endMs, text: e.text, speaker: turn++ % 2));
      }
      if (e is ErrorEvent) fail(e.message);
    }
    await meetings.addSegments(meeting.id, segs);
    await meetings.upsertSpeaker(meeting.id, 0, 'Interlocutor 1', 0xFF7C3AED);
    await meetings.upsertSpeaker(meeting.id, 1, 'Interlocutor 2', 0xFF0EA5E9);
    await meetings.saveJob(TranscriptionJobsCompanion.insert(
        meetingId: meeting.id,
        modelId: m.id,
        processedMs: Value(durMs),
        totalMs: Value(durMs),
        status: 'done',
        updatedAt: DateTime.now()));
    await meetings.update(meeting.id,
        const MeetingsCompanion(status: Value(MeetingStatus.transcribed), language: Value('es')));

    await c.read(analysisProvider.notifier).analyze(meeting.id, forceExtractive: true);
    // Aprobar una sugerencia, como haría el usuario.
    final suggested = await c.read(taskRepoProvider).all(meetingId: meeting.id);
    if (suggested.isNotEmpty) await c.read(taskRepoProvider).approve(suggested.first.id);
    await c.read(taskRepoProvider).create(TasksCompanion(
      title: const Value('Enviar acta a los participantes'),
      assignee: const Value('Laura'),
      dueDate: Value(DateTime.now().add(const Duration(days: 2))),
      priority: const Value(2),
      meetingId: Value(meeting.id),
    ));

    await c.read(noteRepoProvider).create(
        title: 'Ideas para el onboarding',
        body: '## Pendiente\n- [ ] Revisar textos de bienvenida\n- [x] Definir colores\n\n'
            'La **prueba piloto** debe incluir usuarios *nuevos* y antiguos.');
    await c.read(noteRepoProvider).create(
        title: meeting.title,
        meetingId: meeting.id,
        body: '- [00:14] Fecha de lanzamiento confirmada');

    final svc = c.read(documentServiceProvider);
    final src = await svc.sourceFor(meeting.id);
    final doc = buildDocument(src, DocOptions(type: DocType.minutes, language: 'es'));
    await svc.saveToLibrary(meeting.id, doc, DocType.minutes, ExportFormat.pdf,
        project: src.projectName);
    await svc.saveToLibrary(meeting.id, doc, DocType.minutes, ExportFormat.docx,
        project: src.projectName);

    // ignore: avoid_print
    print('MEETING_ID=${meeting.id}');
    File(p.join(root, 'demo_meeting_id')).writeAsStringSync(meeting.id);
    c.dispose();
    await db.close();
  }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));
}
