import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/paths.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import 'engine.dart';
import 'model_catalog.dart';
import 'model_manager.dart';

class TranscriptionProgress {
  const TranscriptionProgress(this.processedMs, this.totalMs,
      {this.error, this.running = true});
  final int processedMs;
  final int totalMs;
  final String? error;
  final bool running;
  double get fraction =>
      totalMs == 0 ? 0 : (processedMs / totalMs).clamp(0.0, 1.0);
}

final transcriptionProvider = NotifierProvider<TranscriptionService,
    Map<String, TranscriptionProgress>>(TranscriptionService.new);

class TranscriptionException implements Exception {
  TranscriptionException(this.code);

  /// no_model | no_audio | busy
  final String code;
  @override
  String toString() => 'TranscriptionException($code)';
}

class TranscriptionService
    extends Notifier<Map<String, TranscriptionProgress>> {
  final _runs = <String, TranscriptionRun>{};

  @override
  Map<String, TranscriptionProgress> build() {
    ref.onDispose(() {
      for (final r in _runs.values) {
        r.kill();
      }
    });
    return const {};
  }

  MeetingRepository get _repo => ref.read(meetingRepoProvider);

  bool isRunning(String meetingId) => _runs.containsKey(meetingId);

  /// Inicia o reanuda la transcripción de una reunión.
  /// Con [restart] se borra la transcripción anterior.
  Future<void> start(String meetingId, {bool restart = false}) async {
    if (_runs.containsKey(meetingId)) throw TranscriptionException('busy');
    final settings = ref.read(settingsProvider);
    final model =
        asrModelById(settings.asrModelId) ?? asrModels.first;
    if (!ModelManager.isInstalled(model)) {
      throw TranscriptionException('no_model');
    }
    final meeting = await _repo.get(meetingId);
    if (meeting?.audioPath == null ||
        !File(AppPaths.instance.abs(meeting!.audioPath!)).existsSync()) {
      throw TranscriptionException('no_audio');
    }

    var startMs = 0;
    final job = await _repo.job(meetingId);
    if (restart || job == null || job.status == 'done') {
      await _repo.clearSegments(meetingId);
    } else {
      startMs = job.processedMs;
    }

    final total = meeting.durationMs;
    await _repo.saveJob(TranscriptionJobsCompanion.insert(
        meetingId: meetingId,
        modelId: model.id,
        processedMs: Value(startMs),
        totalMs: Value(total),
        status: 'running',
        updatedAt: DateTime.now()));
    await _repo.update(meetingId,
        const MeetingsCompanion(status: Value(MeetingStatus.transcribing)));

    _set(meetingId, TranscriptionProgress(startMs, total));

    final cores = Platform.numberOfProcessors;
    final run = await TranscriptionRun.start(TranscribeRequest(
      wavPath: AppPaths.instance.abs(meeting.audioPath!),
      modelDir: ModelManager.modelDir(model),
      model: model,
      vadPath: ModelManager.vadPath,
      language: settings.asrLanguage == 'auto' ? '' : settings.asrLanguage,
      startMs: startMs,
      numThreads: math.max(1, math.min(4, cores - 1)),
    ));
    _runs[meetingId] = run;

    var safeMs = startMs;
    final langs = <String, int>{};
    unawaited(() async {
      try {
        await for (final e in run.events) {
          switch (e) {
            case SegmentEvent():
              await _repo.addSegments(meetingId, [
                (startMs: e.startMs, endMs: e.endMs, text: e.text, speaker: null)
              ]);
              if (e.lang.isNotEmpty) langs[e.lang] = (langs[e.lang] ?? 0) + 1;
              safeMs = e.endMs;
              // Guardar punto de reanudación.
              await _repo.saveJob(TranscriptionJobsCompanion(
                  meetingId: Value(meetingId),
                  modelId: Value(model.id),
                  processedMs: Value(safeMs),
                  totalMs: Value(total),
                  status: const Value('running')));
            case ProgressEvent():
              _set(meetingId,
                  TranscriptionProgress(e.processedMs, e.totalMs));
            case DoneEvent():
              await _finish(meetingId, model.id, total, langs);
            case CancelledEvent():
              await _repo.saveJob(TranscriptionJobsCompanion(
                  meetingId: Value(meetingId),
                  modelId: Value(model.id),
                  processedMs: Value(safeMs),
                  totalMs: Value(total),
                  status: const Value('paused')));
              await _repo.update(meetingId,
                  const MeetingsCompanion(status: Value(MeetingStatus.recorded)));
              _remove(meetingId);
            case ErrorEvent():
              debugPrint('ASR error: ${e.message}');
              await _repo.saveJob(TranscriptionJobsCompanion(
                  meetingId: Value(meetingId),
                  modelId: Value(model.id),
                  processedMs: Value(safeMs),
                  totalMs: Value(total),
                  status: const Value('failed'),
                  error: Value(e.message)));
              await _repo.update(meetingId,
                  const MeetingsCompanion(status: Value(MeetingStatus.recorded)));
              _set(
                  meetingId,
                  TranscriptionProgress(safeMs, total,
                      error: e.message, running: false));
          }
        }
      } finally {
        _runs.remove(meetingId);
      }
    }());
  }

  Future<void> _finish(String meetingId, String modelId, int total,
      Map<String, int> langs) async {
    String? lang;
    if (langs.isNotEmpty) {
      lang = (langs.entries.toList()..sort((a, b) => b.value - a.value))
          .first
          .key;
    }
    await _repo.saveJob(TranscriptionJobsCompanion(
        meetingId: Value(meetingId),
        modelId: Value(modelId),
        processedMs: Value(total),
        totalMs: Value(total),
        status: const Value('done')));
    await _repo.update(
        meetingId,
        MeetingsCompanion(
            status: const Value(MeetingStatus.transcribed),
            language: Value(lang)));
    _remove(meetingId);
  }

  void cancel(String meetingId) => _runs[meetingId]?.cancel();

  void _set(String id, TranscriptionProgress p) => state = {...state, id: p};
  void _remove(String id) => state = {...state}..remove(id);
}

/// Al iniciar la app: los trabajos que quedaron "running" por un cierre
/// inesperado pasan a "paused" para poder reanudarse.
Future<void> recoverTranscriptionJobs(MeetingRepository repo) async {
  for (final j in await repo.unfinishedJobs()) {
    if (j.status == 'running') {
      await repo.saveJob(TranscriptionJobsCompanion(
          meetingId: Value(j.meetingId),
          modelId: Value(j.modelId),
          processedMs: Value(j.processedMs),
          totalMs: Value(j.totalMs),
          status: const Value('paused')));
      final m = await repo.get(j.meetingId);
      if (m?.status == MeetingStatus.transcribing) {
        await repo.update(j.meetingId,
            const MeetingsCompanion(status: Value(MeetingStatus.recorded)));
      }
    }
  }
}
