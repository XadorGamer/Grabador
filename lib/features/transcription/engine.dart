import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

import '../recording/wav.dart';
import 'model_catalog.dart';

/// Petición de transcripción enviada al isolate de trabajo.
class TranscribeRequest {
  TranscribeRequest({
    required this.wavPath,
    required this.modelDir,
    required this.model,
    required this.vadPath,
    this.language = '',
    this.startMs = 0,
    this.numThreads = 2,
    this.nativeLibPath,
  });

  final String wavPath;
  final String modelDir;
  final AsrModelInfo model;
  final String vadPath;

  /// Código ISO ("es", "en"...) o vacío para detección automática.
  final String language;
  final int startMs;
  final int numThreads;

  /// Solo para pruebas fuera de Flutter: ruta a la biblioteca nativa.
  final String? nativeLibPath;
}

sealed class TranscribeEvent {}

class SegmentEvent extends TranscribeEvent {
  SegmentEvent(this.startMs, this.endMs, this.text, this.lang);
  final int startMs;
  final int endMs;
  final String text;
  final String lang;
}

class ProgressEvent extends TranscribeEvent {
  ProgressEvent(this.processedMs, this.totalMs);
  final int processedMs;
  final int totalMs;
}

class DoneEvent extends TranscribeEvent {}

class CancelledEvent extends TranscribeEvent {
  CancelledEvent(this.processedMs);
  final int processedMs;
}

class ErrorEvent extends TranscribeEvent {
  ErrorEvent(this.message);
  final String message;
}

/// Ejecuta la transcripción en un isolate en segundo plano para no bloquear
/// la interfaz. Procesa el archivo por bloques (apto para grabaciones de
/// varias horas), segmenta la voz con VAD y emite cada segmento en cuanto
/// se reconoce, lo que permite guardar el progreso y reanudar.
class TranscriptionRun {
  TranscriptionRun._(this._isolate, this.events, this._control);

  final Isolate _isolate;
  final Stream<TranscribeEvent> events;
  final SendPort _control;

  static Future<TranscriptionRun> start(TranscribeRequest req) async {
    final rp = ReceivePort();
    final ready = Completer<SendPort>();
    final controller = StreamController<TranscribeEvent>();
    rp.listen((msg) {
      if (msg is SendPort) {
        ready.complete(msg);
      } else if (msg is List) {
        // Error no controlado del isolate.
        if (!controller.isClosed) {
          controller.add(ErrorEvent(msg.isNotEmpty ? '${msg.first}' : 'error'));
          controller.close();
        }
        rp.close();
      } else if (msg is TranscribeEvent) {
        controller.add(msg);
        if (msg is DoneEvent || msg is CancelledEvent || msg is ErrorEvent) {
          controller.close();
          rp.close();
        }
      }
    });
    final iso = await Isolate.spawn(_worker, (rp.sendPort, req),
        errorsAreFatal: true, debugName: 'notelia-asr');
    iso.addErrorListener(rp.sendPort);
    final ctrl = await ready.future;
    return TranscriptionRun._(iso, controller.stream, ctrl);
  }

  /// Cancelación cooperativa: el isolate termina tras el segmento en curso.
  void cancel() => _control.send('cancel');

  void kill() => _isolate.kill(priority: Isolate.immediate);
}

/// Frases que Whisper suele "alucinar" en silencios o ruido.
const _hallucinations = [
  'subtítulos realizados por la comunidad de amara.org',
  'subtitulado por la comunidad de amara.org',
  'gracias por ver el video',
  '¡gracias por ver!',
  'thanks for watching',
  'thank you for watching',
  'subscribe to my channel',
  'suscríbete al canal',
];

/// Elimina bucles de repetición típicos de Whisper ("de la industria de la
/// industria de la industria…"), conservando una sola aparición.
String collapseRepetitions(String text) {
  final words = text.split(RegExp(r'\s+'));
  if (words.length < 8) return text;
  for (var n = 1; n <= 6; n++) {
    var i = 0;
    final out = <String>[];
    while (i < words.length) {
      out.add(words[i]);
      // ¿Se repite el n-grama que termina aquí al menos 3 veces seguidas?
      if (out.length >= n) {
        final gram = out.sublist(out.length - n).join(' ').toLowerCase();
        var j = i + 1;
        var reps = 0;
        while (j + n <= words.length &&
            words.sublist(j, j + n).join(' ').toLowerCase() == gram) {
          reps++;
          j += n;
        }
        if (reps >= 2) {
          i = j;
          continue;
        }
      }
      i++;
    }
    if (out.length < words.length) return collapseRepetitions(out.join(' '));
  }
  return text;
}

bool isLikelyHallucination(String text) {
  final t = text.trim().toLowerCase();
  if (t.isEmpty) return true;
  if (RegExp(r'^[\s\.\,\!\?…\-]*$').hasMatch(t)) return true;
  return _hallucinations.any((h) => t == h || t == '$h.');
}

Future<void> _worker((SendPort, TranscribeRequest) args) async {
  final (out, req) = args;
  final control = ReceivePort();
  out.send(control.sendPort);
  var cancelled = false;
  control.listen((m) {
    if (m == 'cancel') cancelled = true;
  });

  so.OfflineRecognizer? recognizer;
  so.VoiceActivityDetector? vad;
  try {
    so.initBindings(req.nativeLibPath);
    final info = await readWavInfo(req.wavPath);
    final totalMs = info.duration.inMilliseconds;
    const sr = 16000;

    final m = req.model;
    recognizer = so.OfflineRecognizer(so.OfflineRecognizerConfig(
      model: so.OfflineModelConfig(
        whisper: so.OfflineWhisperModelConfig(
          encoder: p.join(req.modelDir, m.encoderFile),
          decoder: p.join(req.modelDir, m.decoderFile),
          language: req.language,
          task: 'transcribe',
          tailPaddings: -1,
        ),
        tokens: p.join(req.modelDir, m.tokensFile),
        modelType: 'whisper',
        numThreads: req.numThreads,
        debug: false,
      ),
    ));

    vad = so.VoiceActivityDetector(
      config: so.VadModelConfig(
        sileroVad: so.SileroVadModelConfig(
          model: req.vadPath,
          threshold: 0.45,
          minSilenceDuration: 0.6,
          minSpeechDuration: 0.25,
          maxSpeechDuration: 18,
          windowSize: 512,
        ),
        sampleRate: sr,
        numThreads: 1,
        debug: false,
      ),
      bufferSizeInSeconds: 60,
    );

    final startFrame = (req.startMs / 1000 * info.sampleRate).floor();
    final totalFrames = info.dataBytes ~/ (2 * info.channels);
    const chunkSeconds = 10;
    final chunkFrames = info.sampleRate * chunkSeconds;
    var frame = startFrame;
    // Desplazamiento (en muestras a 16 kHz) del audio alimentado al VAD.
    final baseSample16k = (req.startMs / 1000 * sr).round();
    var lastProgressMs = req.startMs;

    Future<bool> drain() async {
      while (!vad!.isEmpty()) {
        final seg = vad.front();
        vad.pop();
        final startMs = ((baseSample16k + seg.start) / sr * 1000).round();
        final endMs = startMs + (seg.samples.length / sr * 1000).round();
        final stream = recognizer!.createStream();
        stream.setOption(key: 'max_tokens_per_second', value: '9');
        stream.acceptWaveform(samples: seg.samples, sampleRate: sr);
        recognizer.decode(stream);
        final r = recognizer.getResult(stream);
        stream.free();
        final text = collapseRepetitions(r.text.trim());
        if (!isLikelyHallucination(text)) {
          out.send(SegmentEvent(startMs, endMs, text, r.lang));
        }
        lastProgressMs = math.max(lastProgressMs, endMs);
        out.send(ProgressEvent(lastProgressMs, totalMs));
        // Permite procesar mensajes de cancelación.
        await Future<void>.delayed(Duration.zero);
        if (cancelled) return false;
      }
      return true;
    }

    while (frame < totalFrames) {
      final n = math.min(chunkFrames, totalFrames - frame);
      var samples = await readWavSamples(req.wavPath, info,
          startSample: frame, count: n);
      samples = resampleLinear(samples, info.sampleRate, sr);
      for (var i = 0; i < samples.length; i += 512) {
        final end = math.min(i + 512, samples.length);
        vad.acceptWaveform(Float32List.sublistView(samples, i, end));
      }
      frame += n;
      if (!await drain()) {
        out.send(CancelledEvent(lastProgressMs));
        return;
      }
      final posMs = (frame / info.sampleRate * 1000).round();
      // Progreso por audio leído (aunque no haya voz).
      out.send(ProgressEvent(
          math.max(lastProgressMs, posMs - 30000).clamp(0, totalMs), totalMs));
      await Future<void>.delayed(Duration.zero);
      if (cancelled) {
        out.send(CancelledEvent(lastProgressMs));
        return;
      }
    }
    vad.flush();
    if (!await drain()) {
      out.send(CancelledEvent(lastProgressMs));
      return;
    }
    out.send(ProgressEvent(totalMs, totalMs));
    out.send(DoneEvent());
  } catch (e) {
    out.send(ErrorEvent(e.toString()));
  } finally {
    vad?.free();
    recognizer?.free();
    control.close();
  }
}

/// Comprueba que existan todos los archivos del modelo.
bool modelFilesPresent(String modelDir, AsrModelInfo m) =>
    m.files.every((f) => File(p.join(modelDir, f)).existsSync());
