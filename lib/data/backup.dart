import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../core/paths.dart';
import 'database.dart';

/// Nombre del archivo SQLite dentro de [AppPaths.root].
const dbFileName = 'notelia.sqlite';

/// Carpetas de datos del usuario incluidas en las copias. Los modelos se
/// excluyen (se pueden volver a descargar) igual que los temporales.
const _dataDirs = ['audio', 'documents', 'imports', 'attachments'];

const _manifestName = 'notelia-backup.json';
const _pendingDir = 'restore_pending';

class BackupException implements Exception {
  BackupException(this.code);
  final String code;
  @override
  String toString() => code;
}

/// Copias de seguridad locales en un único .zip (base de datos + archivos).
/// Nada se envía a internet: el usuario decide dónde guardar el archivo.
class BackupService {
  BackupService(this.db);
  final AppDatabase db;

  /// Crea la copia y devuelve la ruta del .zip (en la carpeta de copias).
  Future<String> create({void Function(double)? onProgress}) async {
    final paths = AppPaths.instance;
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(DateTime.now());
    final snapshot = p.join(paths.tempDir, 'snapshot_$stamp.sqlite');
    final snapFile = File(snapshot);
    if (await snapFile.exists()) await snapFile.delete();
    // Instantánea coherente aunque la base esté en uso (modo WAL).
    await db.customStatement('VACUUM INTO ?', [snapshot]);

    final zipPath = p.join(paths.backupsDir, 'Notelia_Backup_$stamp.zip');
    final enc = ZipFileEncoder();
    enc.create(zipPath);
    try {
      final manifest = {
        'app': 'Notelia AI',
        'format': 1,
        'schemaVersion': db.schemaVersion,
        'createdAt': DateTime.now().toIso8601String(),
        'platform': Platform.operatingSystem,
      };
      enc.addArchiveFile(ArchiveFile.string(_manifestName, jsonEncode(manifest)));
      await enc.addFile(snapFile, dbFileName);
      for (var i = 0; i < _dataDirs.length; i++) {
        final d = Directory(p.join(paths.root, _dataDirs[i]));
        if (await d.exists()) await enc.addDirectory(d, includeDirName: true);
        onProgress?.call((i + 1) / _dataDirs.length);
      }
    } finally {
      await enc.close();
      if (await snapFile.exists()) await snapFile.delete();
    }
    return zipPath;
  }

  /// Valida y prepara la restauración. Se aplica al reiniciar la app (antes
  /// de abrir la base de datos) para no reemplazar archivos en uso.
  Future<void> stageRestore(String zipPath) async {
    final paths = AppPaths.instance;
    final staging = Directory(p.join(paths.root, _pendingDir));
    if (await staging.exists()) await staging.delete(recursive: true);
    await staging.create(recursive: true);
    try {
      await extractFileToDisk(zipPath, staging.path);
      final manifest = File(p.join(staging.path, _manifestName));
      if (!await manifest.exists() ||
          !await File(p.join(staging.path, dbFileName)).exists()) {
        throw BackupException('invalid_backup');
      }
      final m = jsonDecode(await manifest.readAsString()) as Map<String, dynamic>;
      final v = (m['schemaVersion'] as num?)?.toInt() ?? 0;
      if (v > db.schemaVersion) throw BackupException('newer_version');
    } catch (e) {
      if (await staging.exists()) await staging.delete(recursive: true);
      rethrow;
    }
  }
}

/// Se llama en main() antes de abrir la base de datos. Los datos actuales
/// NO se borran: se mueven a `backups/before_restore_FECHA`.
Future<bool> applyPendingRestore() async {
  final paths = AppPaths.instance;
  final staging = Directory(p.join(paths.root, _pendingDir));
  if (!await staging.exists()) return false;
  final stamp = DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now());
  final keep = Directory(p.join(paths.backupsDir, 'before_restore_$stamp'));
  await keep.create(recursive: true);

  Future<void> moveIfExists(String from, String to) async {
    final type = await FileSystemEntity.type(from);
    if (type == FileSystemEntityType.notFound) return;
    await Directory(p.dirname(to)).create(recursive: true);
    if (type == FileSystemEntityType.directory) {
      await Directory(from).rename(to);
    } else {
      await File(from).rename(to);
    }
  }

  for (final f in [dbFileName, '$dbFileName-wal', '$dbFileName-shm']) {
    await moveIfExists(p.join(paths.root, f), p.join(keep.path, f));
  }
  for (final d in _dataDirs) {
    await moveIfExists(p.join(paths.root, d), p.join(keep.path, d));
  }
  await moveIfExists(p.join(staging.path, dbFileName), p.join(paths.root, dbFileName));
  for (final d in _dataDirs) {
    final src = p.join(staging.path, d);
    if (await Directory(src).exists()) {
      await moveIfExists(src, p.join(paths.root, d));
    } else {
      await Directory(p.join(paths.root, d)).create(recursive: true);
    }
  }
  await staging.delete(recursive: true);
  return true;
}

/// Borra todos los datos del usuario (con confirmación explícita en la UI).
Future<void> deleteAllUserData(AppDatabase db) async {
  await db.transaction(() async {
    for (final t in db.allTables) {
      await db.delete(t).go();
    }
  });
  final paths = AppPaths.instance;
  for (final d in [..._dataDirs, 'tmp']) {
    final dir = Directory(p.join(paths.root, d));
    if (await dir.exists()) {
      await dir.delete(recursive: true);
      await dir.create(recursive: true);
    }
  }
}
