import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Escritor WAV PCM 16 bits incremental.
///
/// Escribe una cabecera provisional y añade datos a medida que llegan; la
/// cabecera se actualiza periódicamente ([flush]) para que, si la app se
/// cierra de forma inesperada, el archivo siga siendo reproducible y
/// recuperable con [repairWavHeader].
class WavWriter {
  WavWriter._(this.path, this._raf, this.sampleRate, this.channels);

  final String path;
  final RandomAccessFile _raf;
  final int sampleRate;
  final int channels;
  int _dataBytes = 0;
  int _sinceHeader = 0;

  int get dataBytes => _dataBytes;
  Duration get duration => Duration(
      microseconds:
          (_dataBytes / (2 * channels) / sampleRate * 1e6).round());

  static Future<WavWriter> create(String path,
      {int sampleRate = 16000, int channels = 1}) async {
    final f = File(path);
    await f.parent.create(recursive: true);
    final raf = await f.open(mode: FileMode.write);
    await raf.writeFrom(wavHeader(0, sampleRate, channels));
    return WavWriter._(path, raf, sampleRate, channels);
  }

  /// Reabre un WAV existente para seguir añadiendo audio (recuperación).
  static Future<WavWriter> append(String path) async {
    final info = await repairWavHeader(path);
    final raf = await File(path).open(mode: FileMode.append);
    final w = WavWriter._(path, raf, info.sampleRate, info.channels);
    w._dataBytes = info.dataBytes;
    return w;
  }

  Future<void> add(Uint8List pcm16) async {
    // Mantener alineación a muestras completas.
    await _raf.writeFrom(pcm16);
    _dataBytes += pcm16.length;
    _sinceHeader += pcm16.length;
    // Actualizar cabecera ~cada 5 s de audio.
    if (_sinceHeader >= sampleRate * 2 * channels * 5) await flush();
  }

  Future<void> flush() async {
    _sinceHeader = 0;
    final pos = await _raf.position();
    await _raf.setPosition(0);
    await _raf.writeFrom(wavHeader(_dataBytes, sampleRate, channels));
    await _raf.setPosition(pos);
    await _raf.flush();
  }

  Future<void> close() async {
    await flush();
    await _raf.close();
  }
}

Uint8List wavHeader(int dataBytes, int sampleRate, int channels) {
  final b = ByteData(44);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  b.setUint32(4, 36 + dataBytes, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little); // PCM
  b.setUint16(22, channels, Endian.little);
  b.setUint32(24, sampleRate, Endian.little);
  b.setUint32(28, sampleRate * channels * 2, Endian.little);
  b.setUint16(32, channels * 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  str(36, 'data');
  b.setUint32(40, dataBytes, Endian.little);
  return b.buffer.asUint8List();
}

class WavInfo {
  WavInfo(this.sampleRate, this.channels, this.dataOffset, this.dataBytes);
  final int sampleRate;
  final int channels;
  final int dataOffset;
  final int dataBytes;
  Duration get duration => Duration(
      microseconds: (dataBytes / (2 * channels) / sampleRate * 1e6).round());
}

/// Lee la cabecera de un WAV PCM16 (recorre los chunks hasta "data").
Future<WavInfo> readWavInfo(String path) async {
  final raf = await File(path).open();
  try {
    final len = await raf.length();
    final head = await raf.read(math.min(len, 4096));
    final bd = ByteData.sublistView(head);
    String tag(int o) => String.fromCharCodes(head.sublist(o, o + 4));
    if (head.length < 12 || tag(0) != 'RIFF' || tag(8) != 'WAVE') {
      throw const FormatException('No es un archivo WAV válido');
    }
    var o = 12;
    int? sr, ch, bits, fmt;
    while (o + 8 <= head.length) {
      final id = tag(o);
      final size = bd.getUint32(o + 4, Endian.little);
      if (id == 'fmt ') {
        fmt = bd.getUint16(o + 8, Endian.little);
        ch = bd.getUint16(o + 10, Endian.little);
        sr = bd.getUint32(o + 12, Endian.little);
        bits = bd.getUint16(o + 22, Endian.little);
      } else if (id == 'data') {
        if (sr == null || ch == null) break;
        if (fmt != 1 && fmt != 0xFFFE || bits != 16) {
          throw const FormatException('Solo se admite WAV PCM de 16 bits');
        }
        final dataOffset = o + 8;
        // Si el tamaño declarado no es fiable (grabación interrumpida), usar
        // el tamaño real del archivo.
        var dataBytes = size;
        if (size == 0 || dataOffset + size > len) dataBytes = len - dataOffset;
        dataBytes -= dataBytes % (2 * ch);
        return WavInfo(sr, ch, dataOffset, dataBytes);
      }
      o += 8 + size + (size.isOdd ? 1 : 0);
    }
    throw const FormatException('Cabecera WAV incompleta');
  } finally {
    await raf.close();
  }
}

/// Corrige la cabecera de un WAV cuya grabación se interrumpió.
Future<WavInfo> repairWavHeader(String path) async {
  final info = await readWavInfo(path);
  if (info.dataOffset == 44) {
    final raf = await File(path).open(mode: FileMode.append);
    // Recortar bytes sueltos que no formen una muestra completa.
    await raf.truncate(44 + info.dataBytes);
    await raf.setPosition(0);
    await raf.writeFrom(wavHeader(info.dataBytes, info.sampleRate, info.channels));
    await raf.close();
  }
  return info;
}

/// Lee muestras PCM16 de un WAV como float32 normalizado, mezclando a mono,
/// desde [startSample] (por canal) hasta [count] muestras.
Future<Float32List> readWavSamples(String path, WavInfo info,
    {int startSample = 0, int? count}) async {
  final frameBytes = 2 * info.channels;
  final totalFrames = info.dataBytes ~/ frameBytes;
  final start = startSample.clamp(0, totalFrames);
  final n = math.min(count ?? totalFrames - start, totalFrames - start);
  final raf = await File(path).open();
  try {
    await raf.setPosition(info.dataOffset + start * frameBytes);
    final bytes = await raf.read(n * frameBytes);
    final bd = ByteData.sublistView(bytes);
    final frames = bytes.length ~/ frameBytes;
    final out = Float32List(frames);
    for (var i = 0; i < frames; i++) {
      var sum = 0;
      for (var c = 0; c < info.channels; c++) {
        sum += bd.getInt16((i * info.channels + c) * 2, Endian.little);
      }
      out[i] = sum / info.channels / 32768.0;
    }
    return out;
  } finally {
    await raf.close();
  }
}

/// Remuestreo lineal simple a [target] Hz (suficiente para voz/ASR).
Float32List resampleLinear(Float32List input, int from, int target) {
  if (from == target || input.isEmpty) return input;
  final ratio = from / target;
  final outLen = (input.length / ratio).floor();
  final out = Float32List(outLen);
  for (var i = 0; i < outLen; i++) {
    final pos = i * ratio;
    final i0 = pos.floor();
    final i1 = math.min(i0 + 1, input.length - 1);
    final frac = pos - i0;
    out[i] = input[i0] * (1 - frac) + input[i1] * frac;
  }
  return out;
}

/// Nivel RMS (0..1) de un bloque PCM16 little-endian.
double pcm16Rms(Uint8List pcm) {
  final bd = ByteData.sublistView(pcm);
  final n = pcm.length ~/ 2;
  if (n == 0) return 0;
  var sum = 0.0;
  for (var i = 0; i < n; i++) {
    final s = bd.getInt16(i * 2, Endian.little) / 32768.0;
    sum += s * s;
  }
  return math.sqrt(sum / n);
}
