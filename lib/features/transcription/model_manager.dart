import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../core/paths.dart';
import 'engine.dart';
import 'model_catalog.dart';

class DownloadProgress {
  const DownloadProgress(this.received, this.total, {this.error});
  final int received;
  final int total;
  final String? error;
  double get fraction => total == 0 ? 0 : received / total;
}

/// Estado de las descargas: id de modelo -> progreso.
final modelDownloadsProvider =
    NotifierProvider<ModelManager, Map<String, DownloadProgress>>(
        ModelManager.new);

/// Fuerza el refresco de "modelos instalados".
final installedModelsProvider = FutureProvider<Set<String>>((ref) async {
  ref.watch(modelDownloadsProvider);
  return ModelManager.installedIds();
});

final deviceRamMbProvider = FutureProvider<int>((ref) async {
  final info = DeviceInfoPlugin();
  try {
    if (Platform.isAndroid) {
      return (await info.androidInfo).physicalRamSize;
    }
    if (Platform.isWindows) {
      return (await info.windowsInfo).systemMemoryInMegabytes;
    }
    if (Platform.isLinux) {
      final mem = await File('/proc/meminfo').readAsLines();
      final kb = int.parse(
          RegExp(r'\d+').firstMatch(mem.first)!.group(0)!);
      return kb ~/ 1024;
    }
  } catch (_) {}
  return 4096;
});

class ModelManager extends Notifier<Map<String, DownloadProgress>> {
  final _cancelled = <String>{};

  @override
  Map<String, DownloadProgress> build() => const {};

  static String modelDir(AsrModelInfo m) =>
      p.join(AppPaths.instance.modelsDir, m.id);
  static String get vadPath =>
      p.join(AppPaths.instance.modelsDir, vadModelFile);

  static bool isInstalled(AsrModelInfo m) =>
      modelFilesPresent(modelDir(m), m) && File(vadPath).existsSync();

  static Set<String> installedIds() =>
      asrModels.where(isInstalled).map((m) => m.id).toSet();

  bool isDownloading(String id) => state.containsKey(id);

  void cancel(String id) => _cancelled.add(id);

  /// Descarga el modelo (y el VAD si falta) con reanudación por Range.
  Future<void> download(AsrModelInfo m) async {
    if (isDownloading(m.id)) return;
    _cancelled.remove(m.id);
    final dir = modelDir(m);
    await Directory(dir).create(recursive: true);
    final jobs = <(String url, String dest, int size)>[
      if (!File(vadPath).existsSync())
        (vadModelUrl, vadPath, vadModelBytes),
      for (final f in m.files)
        (
          m.url(f),
          p.join(dir, f),
          f == m.encoderFile
              ? m.encoderBytes
              : f == m.decoderFile
                  ? m.decoderBytes
                  : AsrModelInfo.tokensBytes
        ),
    ];
    final total = jobs.fold<int>(0, (a, j) => a + j.$3);
    var done = 0;
    _set(m.id, DownloadProgress(0, total));
    final client = http.Client();
    try {
      for (final (url, dest, size) in jobs) {
        if (File(dest).existsSync() && File(dest).lengthSync() == size) {
          done += size;
          continue;
        }
        await _downloadFile(client, url, dest, (r) {
          _set(m.id, DownloadProgress(done + r, total));
        }, m.id);
        done += size;
      }
      _remove(m.id);
    } catch (e) {
      _set(m.id, DownloadProgress(done, total, error: e.toString()));
      await Future<void>.delayed(const Duration(seconds: 4));
      _remove(m.id);
      rethrow;
    } finally {
      client.close();
    }
  }

  Future<void> _downloadFile(http.Client client, String url, String dest,
      void Function(int received) onProgress, String id) async {
    final part = File('$dest.part');
    var have = part.existsSync() ? part.lengthSync() : 0;
    final req = http.Request('GET', Uri.parse(url));
    if (have > 0) req.headers['Range'] = 'bytes=$have-';
    final res = await client.send(req);
    if (res.statusCode == 200) {
      have = 0; // el servidor ignoró Range
    } else if (res.statusCode != 206) {
      throw HttpException('HTTP ${res.statusCode} al descargar $url');
    }
    final sink = part.openWrite(mode: have > 0 ? FileMode.append : FileMode.write);
    var received = have;
    var lastReport = 0;
    try {
      await for (final chunk in res.stream) {
        if (_cancelled.contains(id)) {
          throw const HttpException('Descarga cancelada');
        }
        sink.add(chunk);
        received += chunk.length;
        if (received - lastReport > 512 * 1024) {
          lastReport = received;
          onProgress(received);
        }
      }
    } finally {
      await sink.flush();
      await sink.close();
    }
    await part.rename(dest);
  }

  Future<void> delete(AsrModelInfo m) async {
    final d = Directory(modelDir(m));
    if (await d.exists()) await d.delete(recursive: true);
    state = {...state};
  }

  void _set(String id, DownloadProgress p) => state = {...state, id: p};
  void _remove(String id) => state = {...state}..remove(id);
}
