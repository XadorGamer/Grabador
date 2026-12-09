/// Catálogo de modelos de transcripción locales.
///
/// Se usan los modelos Whisper de OpenAI (licencia MIT) exportados a ONNX
/// int8 por el proyecto sherpa-onnx (Apache-2.0). Se descargan archivo por
/// archivo desde Hugging Face, con reanudación.
class AsrModelInfo {
  const AsrModelInfo({
    required this.id,
    required this.name,
    required this.repo,
    required this.prefix,
    required this.encoderBytes,
    required this.decoderBytes,
    required this.minRamMb,
    required this.speed,
    required this.quality,
    this.desktopOnly = false,
  });

  final String id;
  final String name;
  final String repo;
  final String prefix;
  final int encoderBytes;
  final int decoderBytes;
  final int minRamMb;

  /// 1 (lento) .. 5 (rápido)
  final int speed;

  /// 1 (básica) .. 5 (excelente)
  final int quality;
  final bool desktopOnly;

  static const tokensBytes = 816730;
  int get totalBytes => encoderBytes + decoderBytes + tokensBytes;

  String get encoderFile => '$prefix-encoder.int8.onnx';
  String get decoderFile => '$prefix-decoder.int8.onnx';
  String get tokensFile => '$prefix-tokens.txt';
  List<String> get files => [encoderFile, decoderFile, tokensFile];

  String url(String file) =>
      'https://huggingface.co/$repo/resolve/main/$file';
}

const asrModels = <AsrModelInfo>[
  AsrModelInfo(
    id: 'whisper-tiny',
    name: 'Whisper Tiny',
    repo: 'csukuangfj/sherpa-onnx-whisper-tiny',
    prefix: 'tiny',
    encoderBytes: 12937772,
    decoderBytes: 89855401,
    minRamMb: 1500,
    speed: 5,
    quality: 2,
  ),
  AsrModelInfo(
    id: 'whisper-base',
    name: 'Whisper Base',
    repo: 'csukuangfj/sherpa-onnx-whisper-base',
    prefix: 'base',
    encoderBytes: 29120534,
    decoderBytes: 130672026,
    minRamMb: 2500,
    speed: 4,
    quality: 3,
  ),
  AsrModelInfo(
    id: 'whisper-small',
    name: 'Whisper Small',
    repo: 'csukuangfj/sherpa-onnx-whisper-small',
    prefix: 'small',
    encoderBytes: 112442483,
    decoderBytes: 262226114,
    minRamMb: 4000,
    speed: 3,
    quality: 4,
  ),
  AsrModelInfo(
    id: 'whisper-medium',
    name: 'Whisper Medium',
    repo: 'csukuangfj/sherpa-onnx-whisper-medium',
    prefix: 'medium',
    encoderBytes: 374196283,
    decoderBytes: 571059257,
    minRamMb: 6000,
    speed: 2,
    quality: 4,
  ),
  AsrModelInfo(
    id: 'whisper-turbo',
    name: 'Whisper Large v3 Turbo',
    repo: 'csukuangfj/sherpa-onnx-whisper-turbo',
    prefix: 'turbo',
    encoderBytes: 674716297,
    decoderBytes: 361080764,
    minRamMb: 8000,
    speed: 2,
    quality: 5,
    desktopOnly: true,
  ),
  AsrModelInfo(
    id: 'whisper-large-v3',
    name: 'Whisper Large v3',
    repo: 'csukuangfj/sherpa-onnx-whisper-large-v3',
    prefix: 'large-v3',
    encoderBytes: 766671985,
    decoderBytes: 1008265203,
    minRamMb: 12000,
    speed: 1,
    quality: 5,
    desktopOnly: true,
  ),
];

AsrModelInfo? asrModelById(String id) =>
    asrModels.where((m) => m.id == id).firstOrNull;

/// Modelo de detección de voz (Silero VAD, MIT) usado para segmentar audio.
const vadModelUrl =
    'https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/silero_vad.onnx';
const vadModelFile = 'silero_vad.onnx';
const vadModelBytes = 643854;

/// Recomendación según la memoria del dispositivo.
AsrModelInfo recommendModel({required int ramMb, required bool isMobile}) {
  final candidates = asrModels
      .where((m) => !(isMobile && m.desktopOnly))
      .where((m) => ramMb >= m.minRamMb * (isMobile ? 1.5 : 1.2))
      .toList();
  if (candidates.isEmpty) return asrModels.first;
  // En móvil se prioriza velocidad (batería); en escritorio, calidad.
  if (isMobile) {
    return candidates.lastWhere((m) => m.speed >= 3,
        orElse: () => candidates.first);
  }
  return candidates.lastWhere((m) => m.speed >= 2,
      orElse: () => candidates.last);
}
