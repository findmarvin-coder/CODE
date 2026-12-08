import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Handles picking and persisting user-chosen pictures for songs, albums,
/// or default missing artwork inside app documents (`custom_covers/`).
class CoverArtService {
  Future<Directory> _customCoverDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'custom_covers'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String?> pickAndStoreImage({required String key}) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return null;
    final sourcePath = result.files.single.path;
    if (sourcePath == null || sourcePath.isEmpty) return null;

    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) return null;

    final dir = await _customCoverDir();
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final hash = sha1.convert(utf8.encode(key)).toString();
    // Include timestamp so Flutter's ImageCache refreshes immediately on replace
    final ts = DateTime.now().millisecondsSinceEpoch;
    final destPath = p.join(dir.path, '${hash}_$ts$ext');

    // Clean up older custom covers for the same key
    await for (final entity in dir.list()) {
      if (entity is File && p.basename(entity.path).startsWith('${hash}_')) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }

    await sourceFile.copy(destPath);
    return destPath;
  }

  Future<void> deleteIfCustom(String? coverPath) async {
    if (coverPath == null || !coverPath.contains('custom_covers')) return;
    final f = File(coverPath);
    if (await f.exists()) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }
}
