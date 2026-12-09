// Prueba real del motor de transcripción con modelos locales.
// Requiere NOTELIA_TEST_MODELS con sherpa-onnx-whisper-tiny/ y silero_vad.onnx
// y NOTELIA_TEST_WAV (WAV PCM16). Se omite si no existen.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notelia_ai/features/transcription/engine.dart';
import 'package:notelia_ai/features/transcription/model_catalog.dart';
import 'package:path/path.dart' as p;

void main() {
  final models = Platform.environment['NOTELIA_TEST_MODELS'];
  final wav = Platform.environment['NOTELIA_TEST_WAV'];
  final lib = Platform.environment['NOTELIA_SHERPA_LIB'];
  final modelId = Platform.environment['NOTELIA_TEST_MODEL'] ?? 'whisper-tiny';
  final skip = models == null || wav == null || lib == null;

  test('transcribe WAV with whisper + VAD', () async {
    final m = asrModelById(modelId)!;
    final run = await TranscriptionRun.start(TranscribeRequest(
      wavPath: wav!,
      modelDir: p.join(models!, 'sherpa-onnx-whisper-${m.prefix}'),
      model: m,
      vadPath: p.join(models, 'silero_vad.onnx'),
      language: Platform.environment['NOTELIA_TEST_LANG'] ?? '',
      nativeLibPath: lib,
    ));
    final segs = <SegmentEvent>[];
    String? error;
    final sw = Stopwatch()..start();
    await for (final e in run.events) {
      if (e is SegmentEvent) {
        segs.add(e);
        // ignore: avoid_print
        print('[${e.startMs}-${e.endMs}] (${e.lang}) ${e.text}');
      }
      if (e is ErrorEvent) error = e.message;
    }
    // ignore: avoid_print
    print('elapsed ${sw.elapsedMilliseconds} ms');
    expect(error, isNull);
    expect(segs, isNotEmpty);
  }, skip: skip, timeout: const Timeout(Duration(minutes: 10)));
}
