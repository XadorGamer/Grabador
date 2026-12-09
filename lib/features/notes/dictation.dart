import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:path/path.dart' as p;
import 'package:record/record.dart';

import '../../core/ids.dart';
import '../../core/paths.dart';
import '../../data/settings.dart';
import '../transcription/engine.dart';
import '../transcription/model_catalog.dart';
import '../transcription/model_manager.dart';

class DictationException implements Exception {
  DictationException(this.code);
  final String code;
  @override
  String toString() => code;
}

/// Dictado: graba un WAV corto y lo transcribe en el dispositivo con el
/// modelo Whisper seleccionado. Nada sale del dispositivo.
class Dictation {
  final _rec = AudioRecorder();
  String? _path;
  final levels = StreamController<double>.broadcast();
  StreamSubscription<Amplitude>? _amp;

  bool get isRecording => _path != null;

  Future<void> start({String? deviceId}) async {
    if (!await _rec.hasPermission()) throw DictationException('mic_permission');
    final path = p.join(AppPaths.instance.tempDir, 'dictation_${newId()}.wav');
    InputDevice? device;
    if (deviceId != null) {
      final list = await _rec.listInputDevices();
      device = list.where((d) => d.id == deviceId).firstOrNull;
    }
    await _rec.start(
      RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          device: device,
          noiseSuppress: true,
          autoGain: true),
      path: path,
    );
    _path = path;
    _amp = _rec
        .onAmplitudeChanged(const Duration(milliseconds: 100))
        .listen((a) => levels.add(math.pow(10, a.current / 20).toDouble()));
  }

  Future<void> cancel() async {
    await _amp?.cancel();
    await _rec.cancel();
    _path = null;
  }

  /// Detiene la grabación y devuelve el texto reconocido.
  Future<String> stopAndTranscribe(Settings settings) async {
    await _amp?.cancel();
    final out = await _rec.stop();
    final path = out ?? _path;
    _path = null;
    if (path == null || !File(path).existsSync()) return '';
    try {
      return await transcribeWavFile(settings, path);
    } finally {
      try {
        await File(path).delete();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    await _amp?.cancel();
    await levels.close();
    await _rec.dispose();
  }
}

/// Transcribe un archivo WAV completo y devuelve el texto.
Future<String> transcribeWavFile(Settings settings, String wavPath) async {
  final model = asrModelById(settings.asrModelId) ?? asrModels.first;
  if (!ModelManager.isInstalled(model)) throw DictationException('no_model');
  final run = await TranscriptionRun.start(TranscribeRequest(
    wavPath: wavPath,
    modelDir: ModelManager.modelDir(model),
    model: model,
    vadPath: ModelManager.vadPath,
    language: settings.asrLanguage == 'auto' ? '' : settings.asrLanguage,
    numThreads: math.max(1, math.min(4, Platform.numberOfProcessors - 1)),
  ));
  final parts = <String>[];
  await for (final e in run.events) {
    switch (e) {
      case SegmentEvent():
        parts.add(e.text.trim());
      case ErrorEvent():
        throw DictationException(e.message);
      default:
        break;
    }
  }
  return parts.where((t) => t.isNotEmpty).join(' ');
}
