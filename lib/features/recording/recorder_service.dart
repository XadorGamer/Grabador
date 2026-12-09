import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';

import '../../core/ids.dart';
import '../../core/paths.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import 'wav.dart';

enum RecPhase { idle, starting, recording, paused, stopping }

class RecorderState {
  const RecorderState({
    this.phase = RecPhase.idle,
    this.meetingId,
    this.elapsed = Duration.zero,
    this.levels = const [],
    this.error,
  });
  final RecPhase phase;
  final String? meetingId;
  final Duration elapsed;

  /// Niveles RMS recientes (0..1) calculados del audio real.
  final List<double> levels;
  final String? error;

  bool get active =>
      phase == RecPhase.recording ||
      phase == RecPhase.paused ||
      phase == RecPhase.starting;

  RecorderState copyWith({
    RecPhase? phase,
    String? meetingId,
    Duration? elapsed,
    List<double>? levels,
    String? error,
  }) =>
      RecorderState(
        phase: phase ?? this.phase,
        meetingId: meetingId ?? this.meetingId,
        elapsed: elapsed ?? this.elapsed,
        levels: levels ?? this.levels,
        error: error,
      );
}

/// Canal hacia el servicio en primer plano de Android
/// (android/app/src/main/kotlin/.../RecordingService.kt).
class _ForegroundService {
  static const _ch = MethodChannel('ai.notelia/recording_service');
  static Future<void> start(String title, String text) async {
    if (!Platform.isAndroid) return;
    try {
      // Android 13+: sin este permiso la grabación funciona igual, pero la
      // notificación persistente no se mostraría.
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
    } catch (_) {}
    try {
      await _ch.invokeMethod('start', {'title': title, 'text': text});
    } catch (e) {
      debugPrint('Foreground service start failed: $e');
    }
  }

  static Future<void> update(String text) async {
    if (!Platform.isAndroid) return;
    try {
      await _ch.invokeMethod('update', {'text': text});
    } catch (_) {}
  }

  static Future<void> stop() async {
    if (!Platform.isAndroid) return;
    try {
      await _ch.invokeMethod('stop');
    } catch (_) {}
  }
}

final recorderProvider =
    NotifierProvider<RecorderNotifier, RecorderState>(RecorderNotifier.new);

final inputDevicesProvider = FutureProvider<List<InputDevice>>((ref) async {
  final r = AudioRecorder();
  try {
    return await r.listInputDevices();
  } finally {
    await r.dispose();
  }
});

class RecorderNotifier extends Notifier<RecorderState> {
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _sub;
  WavWriter? _wav;
  Timer? _ticker;
  int _lastDbSaveSec = 0;
  Future<void> _writeQueue = Future.value();
  static const _maxLevels = 120;

  @override
  RecorderState build() {
    ref.onDispose(() {
      _ticker?.cancel();
      _sub?.cancel();
      _recorder?.dispose();
    });
    return const RecorderState();
  }

  MeetingRepository get _repo => ref.read(meetingRepoProvider);

  Duration get _elapsed => _wav?.duration ?? Duration.zero;

  Future<bool> hasPermission() async {
    final r = AudioRecorder();
    try {
      return await r.hasPermission();
    } finally {
      await r.dispose();
    }
  }

  /// Crea la reunión (si no existe) y empieza a grabar.
  Future<String?> start({MeetingsCompanion? meta, String? resumeMeetingId}) async {
    if (state.active) return state.meetingId;
    state = const RecorderState(phase: RecPhase.starting);
    final settings = ref.read(settingsProvider);
    try {
      _recorder = AudioRecorder();
      if (!await _recorder!.hasPermission()) {
        state = const RecorderState(error: 'permission');
        await _recorder?.dispose();
        _recorder = null;
        return null;
      }
      final sampleRate = settings.sampleRate;
      String meetingId;
      if (resumeMeetingId != null) {
        meetingId = resumeMeetingId;
        final m = await _repo.get(meetingId);
        _wav = await WavWriter.append(AppPaths.instance.abs(m!.audioPath!));
        await _repo.update(meetingId,
            const MeetingsCompanion(status: Value(MeetingStatus.recording)));
      } else {
        meetingId = newId();
        final rel = p.join('audio', '$meetingId.wav');
        _wav = await WavWriter.create(AppPaths.instance.abs(rel),
            sampleRate: sampleRate);
        final now = DateTime.now();
        final base = meta ?? const MeetingsCompanion();
        await _repo.create(base.copyWith(
          id: Value(meetingId),
          title: base.title.present && base.title.value.trim().isNotEmpty
              ? base.title
              : Value(_defaultTitle(now)),
          startedAt: Value(now),
          audioPath: Value(rel),
          status: const Value(MeetingStatus.recording),
          mode: base.mode.present ? base.mode : Value(settings.defaultMode),
        ));
      }

      InputDevice? device;
      if (settings.inputDeviceId != null) {
        final devices = await _recorder!.listInputDevices();
        device = devices
            .where((d) => d.id == settings.inputDeviceId)
            .firstOrNull;
      }

      await _ForegroundService.start('Notelia AI', 'Grabando reunión…');

      final stream = await _recorder!.startStream(RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: _wav!.sampleRate,
        numChannels: 1,
        device: device,
        autoGain: true,
        noiseSuppress: false,
        echoCancel: false,
        androidConfig: const AndroidRecordConfig(
          audioSource: AndroidAudioSource.voiceRecognition,
          manageBluetooth: true,
        ),
      ));
      _sub = stream.listen(_onData, onError: (Object e) {
        state = state.copyWith(error: e.toString());
      });
      _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
      state = RecorderState(
          phase: RecPhase.recording, meetingId: meetingId, elapsed: _elapsed);
      return meetingId;
    } catch (e, st) {
      debugPrint('Recorder start error: $e\n$st');
      await _ForegroundService.stop();
      await _sub?.cancel();
      await _recorder?.dispose();
      _recorder = null;
      state = RecorderState(error: e.toString());
      return null;
    }
  }

  void _onData(Uint8List chunk) {
    if (state.phase != RecPhase.recording) return;
    final level = pcm16Rms(chunk);
    // Escritura serializada para no intercalar bloques.
    _writeQueue = _writeQueue.then((_) => _wav?.add(chunk));
    final levels = [...state.levels, level];
    if (levels.length > _maxLevels) {
      levels.removeRange(0, levels.length - _maxLevels);
    }
    state = state.copyWith(levels: levels);
  }

  void _tick() {
    final el = _elapsed;
    state = state.copyWith(elapsed: el);
    final sec = el.inSeconds;
    // Guardado automático del progreso en BD cada 10 s.
    if (sec - _lastDbSaveSec >= 10 && state.meetingId != null) {
      _lastDbSaveSec = sec;
      _repo.update(
          state.meetingId!,
          MeetingsCompanion(
              durationMs: Value(el.inMilliseconds),
              audioBytes: Value(_wav?.dataBytes ?? 0)));
      _ForegroundService.update('Grabando · ${_fmt(el)}');
    }
  }

  Future<void> pause() async {
    if (state.phase != RecPhase.recording) return;
    await _recorder?.pause();
    await _writeQueue;
    await _wav?.flush();
    state = state.copyWith(phase: RecPhase.paused);
    _ForegroundService.update('En pausa · ${_fmt(_elapsed)}');
  }

  Future<void> resume() async {
    if (state.phase != RecPhase.paused) return;
    await _recorder?.resume();
    state = state.copyWith(phase: RecPhase.recording);
  }

  Future<void> addMarker({String label = ''}) async {
    final id = state.meetingId;
    if (id == null) return;
    await _repo.addMarker(id, _elapsed.inMilliseconds, label: label);
  }

  int get positionMs => _elapsed.inMilliseconds;

  /// Detiene y guarda. Devuelve el id de la reunión.
  Future<String?> stop() async {
    final id = state.meetingId;
    if (!state.active || id == null) return null;
    state = state.copyWith(phase: RecPhase.stopping);
    _ticker?.cancel();
    try {
      await _recorder?.stop();
    } catch (_) {}
    await _sub?.cancel();
    _sub = null;
    await _writeQueue;
    final wav = _wav;
    await wav?.close();
    await _recorder?.dispose();
    _recorder = null;
    _wav = null;
    await _ForegroundService.stop();
    final size = wav == null ? 0 : await File(wav.path).length();
    await _repo.update(
        id,
        MeetingsCompanion(
          status: const Value(MeetingStatus.recorded),
          endedAt: Value(DateTime.now()),
          durationMs: Value(wav?.duration.inMilliseconds ?? 0),
          audioBytes: Value(size),
        ));
    state = const RecorderState();
    _lastDbSaveSec = 0;
    return id;
  }

  /// Descarta la grabación actual (con confirmación previa en la UI).
  Future<void> discard() async {
    final id = state.meetingId;
    await stop();
    if (id != null) await _repo.deleteForever(id);
  }

  static String _fmt(Duration d) =>
      '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  static String _defaultTitle(DateTime now) =>
      'Reunión ${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
}

/// Recupera grabaciones que quedaron en estado "recording" por un cierre
/// inesperado: repara la cabecera WAV y las marca como interrumpidas.
Future<int> recoverInterruptedRecordings(MeetingRepository repo) async {
  var n = 0;
  for (final m in await repo.byStatus(MeetingStatus.recording)) {
    if (m.audioPath == null) continue;
    final path = AppPaths.instance.abs(m.audioPath!);
    if (!await File(path).exists()) {
      await repo.update(m.id,
          const MeetingsCompanion(status: Value(MeetingStatus.interrupted)));
      continue;
    }
    try {
      final info = await repairWavHeader(path);
      await repo.update(
          m.id,
          MeetingsCompanion(
            status: const Value(MeetingStatus.interrupted),
            durationMs: Value(info.duration.inMilliseconds),
            audioBytes: Value(await File(path).length()),
            endedAt: Value(DateTime.now()),
          ));
      n++;
    } catch (e) {
      debugPrint('No se pudo recuperar ${m.id}: $e');
    }
  }
  return n;
}
