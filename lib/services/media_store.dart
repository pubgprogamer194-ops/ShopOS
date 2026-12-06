import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Chat attachments and CCTV clips live as real files in the app's private
/// support folder, not inside the settings blob.
class MediaStore {
  static Directory? _dir;

  static Future<Directory> ensure() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/shopos_media');
    if (!await dir.exists()) await dir.create(recursive: true);
    return _dir = dir;
  }

  static Future<String> saveBytes(List<int> bytes, String extension) async {
    final dir = await ensure();
    final clean = extension.replaceAll('.', '');
    final file = File('${dir.path}/${DateTime.now().microsecondsSinceEpoch}_${_tick()}.$clean');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  static Future<String> adopt(String sourcePath, String extension) async {
    final source = File(sourcePath);
    if (!await source.exists()) return sourcePath;
    final dir = await ensure();
    final clean = extension.replaceAll('.', '');
    final target = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}_${_tick()}.$clean';
    await source.copy(target);
    return target;
  }

  static Future<void> delete(String path) async {
    if (path.isEmpty || path.startsWith('http')) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // A missing clip is not worth surfacing.
    }
  }

  static Future<int> usedBytes() async {
    try {
      final dir = await ensure();
      var total = 0;
      await for (final entity in dir.list(recursive: true)) {
        if (entity is File) {
          total += await entity.length();
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  static int _tick() => DateTime.now().millisecond;
}
