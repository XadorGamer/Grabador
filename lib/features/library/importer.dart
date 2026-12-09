import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/ids.dart';
import '../../core/paths.dart';
import '../../data/database.dart';
import '../../data/repositories.dart';
import '../recording/wav.dart';

const importAudioExtensions = ['wav', 'mp3', 'm4a', 'aac', 'flac', 'ogg', 'opus', 'wma', 'webm'];
const importVideoExtensions = ['mp4', 'mov', 'mkv', 'avi', 'webm', '3gp'];
const importDocExtensions = ['txt', 'md', 'pdf', 'docx'];

/// Tamaño máximo de importación (4 GB).
const maxImportBytes = 4 * 1024 * 1024 * 1024;

class ImportException implements Exception {
  ImportException(this.code, [this.detail = '']);

  /// unsupported | too_large | corrupt | decoder_missing | empty
  final String code;
  final String detail;
  @override
  String toString() => 'ImportException($code${detail.isEmpty ? '' : ': $detail'})';
}

final importerProvider = Provider((ref) => Importer(ref));

/// Decodificación de audio/vídeo a WAV PCM 16 kHz mono:
/// - Android: MediaExtractor + MediaCodec nativos (MainActivity.kt).
/// - Windows/Linux: ffmpeg si está instalado en el sistema (PATH).
class AudioDecoder {
  static const _ch = MethodChannel('ai.notelia/media');

  static Future<String?> _ffmpeg() async {
    final exe = Platform.isWindows ? 'ffmpeg.exe' : 'ffmpeg';
    try {
      final r = await Process.run(exe, ['-version']);
      if (r.exitCode == 0) return exe;
    } catch (_) {}
    if (Platform.isWindows) {
      // Ubicación junto al ejecutable de la app (opcional).
      final local = p.join(p.dirname(Platform.resolvedExecutable), 'ffmpeg.exe');
      if (File(local).existsSync()) return local;
    }
    return null;
  }

  static Future<bool> available() async =>
      Platform.isAndroid || await _ffmpeg() != null;

  static Future<void> toWav16k(String input, String output) async {
    if (Platform.isAndroid) {
      try {
        await _ch.invokeMethod('decodeToWav', {'input': input, 'output': output});
      } on PlatformException catch (e) {
        throw ImportException('corrupt', e.message ?? e.code);
      }
      return;
    }
    final ff = await _ffmpeg();
    if (ff == null) throw ImportException('decoder_missing');
    final r = await Process.run(ff, [
      '-y', '-hide_banner', '-loglevel', 'error',
      '-i', input,
      '-vn', '-ac', '1', '-ar', '16000', '-c:a', 'pcm_s16le',
      output,
    ]);
    if (r.exitCode != 0) {
      throw ImportException('corrupt', r.stderr.toString());
    }
  }
}

class Importer {
  Importer(this.ref);
  final Ref ref;

  /// Importa un archivo de audio o vídeo como una nueva reunión.
  Future<String> importMedia(String path, {String? title}) async {
    final f = File(path);
    if (!await f.exists()) throw ImportException('corrupt', 'not found');
    final size = await f.length();
    if (size == 0) throw ImportException('empty');
    if (size > maxImportBytes) throw ImportException('too_large');
    final ext = p.extension(path).toLowerCase().replaceFirst('.', '');
    if (!importAudioExtensions.contains(ext) &&
        !importVideoExtensions.contains(ext)) {
      throw ImportException('unsupported', ext);
    }

    final id = newId();
    final rel = p.join('audio', '$id.wav');
    final dest = AppPaths.instance.abs(rel);
    WavInfo info;
    if (ext == 'wav') {
      try {
        info = await readWavInfo(path);
        await f.copy(dest);
      } on FormatException {
        // WAV no PCM16 (p. ej. float o comprimido): decodificar.
        await AudioDecoder.toWav16k(path, dest);
        info = await readWavInfo(dest);
      }
    } else {
      await AudioDecoder.toWav16k(path, dest);
      info = await readWavInfo(dest);
    }
    if (info.dataBytes == 0) {
      await File(dest).delete();
      throw ImportException('empty');
    }
    final stat = await f.stat();
    await ref.read(meetingRepoProvider).create(MeetingsCompanion(
          id: Value(id),
          title: Value(title ?? p.basenameWithoutExtension(path)),
          startedAt: Value(stat.modified),
          endedAt: Value(stat.modified.add(info.duration)),
          durationMs: Value(info.duration.inMilliseconds),
          audioPath: Value(rel),
          audioBytes: Value(await File(dest).length()),
          status: const Value(MeetingStatus.recorded),
          meetingType: const Value('import'),
        ));
    return id;
  }

  /// Importa un documento de texto como nota (fuente para el asistente).
  Future<String> importDocument(String path) async {
    final ext = p.extension(path).toLowerCase().replaceFirst('.', '');
    final f = File(path);
    if (!importDocExtensions.contains(ext)) {
      throw ImportException('unsupported', ext);
    }
    String text;
    switch (ext) {
      case 'txt':
      case 'md':
        text = await f.readAsString();
      case 'docx':
        text = await docxToText(await f.readAsBytes());
      case 'pdf':
        text = await pdfToText(path);
      default:
        throw ImportException('unsupported', ext);
    }
    if (text.trim().isEmpty) throw ImportException('empty');
    // Conservar una copia del original como adjunto.
    final copy = p.join(AppPaths.instance.attachmentsDir, '${newId()}.$ext');
    await f.copy(copy);
    return ref.read(noteRepoProvider).create(
        title: p.basenameWithoutExtension(path),
        body: '$text\n\n[${p.basename(path)}](${AppPaths.instance.rel(copy)})');
  }
}

/// Extrae el texto de un DOCX (word/document.xml).
Future<String> docxToText(List<int> bytes) async {
  final archive = ZipDecoder().decodeBytes(bytes);
  final doc = archive.findFile('word/document.xml');
  if (doc == null) throw ImportException('corrupt', 'docx');
  final xml = utf8.decode(doc.content);
  final paras = RegExp(r'<w:p[ >][\s\S]*?</w:p>').allMatches(xml);
  final sb = StringBuffer();
  for (final m in paras) {
    final texts = RegExp(r'<w:t[^>]*>([^<]*)</w:t>')
        .allMatches(m.group(0)!)
        .map((t) => t.group(1)!)
        .join();
    sb.writeln(_unescape(texts));
  }
  return sb.toString();
}

String _unescape(String s) => s
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&amp;', '&');

/// Extracción de texto de PDF: usa pdftotext (poppler) si está instalado.
/// En Android el PDF se guarda como adjunto sin texto (ver TASKS.md).
Future<String> pdfToText(String path) async {
  try {
    final r = await Process.run('pdftotext', ['-layout', '-enc', 'UTF-8', path, '-'],
        stdoutEncoding: utf8);
    if (r.exitCode == 0) return r.stdout.toString();
  } catch (_) {}
  throw ImportException('decoder_missing', 'pdf');
}
