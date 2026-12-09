import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Directorios de datos de la aplicación. Los archivos grandes (audio,
/// documentos, modelos) se guardan en disco y en la base de datos solo se
/// almacenan rutas relativas a [root].
class AppPaths {
  AppPaths._(this.root);

  final String root;

  static AppPaths? _instance;
  static AppPaths get instance =>
      _instance ?? (throw StateError('AppPaths.init() no fue llamado'));

  static Future<AppPaths> init({String? overrideRoot}) async {
    final base = overrideRoot ??
        p.join((await getApplicationSupportDirectory()).path, 'notelia');
    final paths = AppPaths._(base);
    for (final d in [
      paths.audioDir,
      paths.documentsDir,
      paths.modelsDir,
      paths.importsDir,
      paths.attachmentsDir,
      paths.backupsDir,
      paths.tempDir,
    ]) {
      await Directory(d).create(recursive: true);
    }
    _instance = paths;
    return paths;
  }

  String get audioDir => p.join(root, 'audio');
  String get documentsDir => p.join(root, 'documents');
  String get modelsDir => p.join(root, 'models');
  String get importsDir => p.join(root, 'imports');
  String get attachmentsDir => p.join(root, 'attachments');
  String get backupsDir => p.join(root, 'backups');
  String get tempDir => p.join(root, 'tmp');

  String abs(String relative) =>
      p.isAbsolute(relative) ? relative : p.join(root, relative);
  String rel(String absolute) => p.relative(absolute, from: root);

  /// Bytes usados por los datos del usuario (sin modelos).
  Future<Map<String, int>> usage() async {
    Future<int> size(String dir) async {
      var total = 0;
      final d = Directory(dir);
      if (!await d.exists()) return 0;
      await for (final e in d.list(recursive: true, followLinks: false)) {
        if (e is File) total += await e.length();
      }
      return total;
    }

    return {
      'audio': await size(audioDir),
      'documents': await size(documentsDir),
      'models': await size(modelsDir),
      'imports': await size(importsDir),
      'attachments': await size(attachmentsDir),
      'backups': await size(backupsDir),
    };
  }
}
