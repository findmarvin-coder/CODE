import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../models/audio_track.dart';
import 'android_media_store_service.dart';
import 'audio_telemetry_service.dart';
import 'database_service.dart';

class ScanProgress {
  const ScanProgress({
    required this.scanned,
    required this.total,
    required this.currentFile,
  });

  final int scanned;
  final int total;
  final String currentFile;

  double get ratio => total <= 0 ? 0.0 : (scanned / total).clamp(0.0, 1.0);
}

class LibraryScannerService {
  LibraryScannerService({
    required DatabaseService db,
    required AudioTelemetryService telemetry,
    required AndroidMediaStoreService mediaStore,
  })  : _db = db,
        _telemetry = telemetry,
        _mediaStore = mediaStore;

  final DatabaseService _db;
  final AudioTelemetryService _telemetry;
  final AndroidMediaStoreService _mediaStore;

  static const Set<String> supportedExtensions = {
    '.flac',
    '.alac',
    '.wav',
    '.aiff',
    '.aif',
    '.ape',
    '.wv',
    '.dsf',
    '.dff',
    '.mp3',
    '.m4a',
    '.ogg',
    '.opus',
  };

  static const List<String> defaultAndroidDirectories = [
    '/storage/emulated/0/Music',
    '/storage/emulated/0/Download',
    '/storage/emulated/0/Audiobooks',
  ];

  bool _isSupportedAudio(String path) {
    final ext = p.extension(path).toLowerCase();
    return supportedExtensions.contains(ext);
  }

  /// Combines Android native MediaStore discovery (Scoped Storage compliant on API 29–35+)
  /// with direct directory traversal so both standard and exotic lossless files are found.
  Future<List<String>> _collectAudioFiles(List<String> selectedFolders) async {
    final found = <String>{};

    // 1. Native Android MediaStore query (reliable under Scoped Storage)
    if (Platform.isAndroid) {
      final mediaStoreFiles = await _mediaStore.queryAudioFiles(
        allowedFolders: selectedFolders,
      );
      for (final path in mediaStoreFiles) {
        if (_isSupportedAudio(path)) found.add(path);
      }
    }

    // 2. Direct filesystem walk on chosen folders (or defaults if none chosen)
    final roots =
        selectedFolders.isEmpty ? defaultAndroidDirectories : selectedFolders;
    for (final root in roots) {
      final dir = Directory(root);
      if (!await dir.exists()) continue;
      try {
        await for (final entity in dir.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is File && _isSupportedAudio(entity.path)) {
            found.add(entity.path);
          }
        }
      } catch (_) {
        // Ignore restricted OEM folders gracefully
      }
    }

    return found.toList()..sort();
  }

  Future<List<AudioFolderInfo>> discoverAudioFolders() async {
    return _mediaStore.queryAudioFolders();
  }

  /// Scans selected folders (or all Android MediaStore folders if [directories] is empty),
  /// skipping already-indexed unmodified files.
  Future<int> scanDirectories({
    List<String>? directories,
    bool pruneMissing = true,
    void Function(ScanProgress progress)? onProgress,
  }) async {
    final selectedFolders = directories ?? const [];
    final audioPaths = await _collectAudioFiles(selectedFolders);
    final cachedTimestamps = await _db.getIndexedFileTimestamps();

    final toProbe = <String>[];
    for (final path in audioPaths) {
      final file = File(path);
      if (!await file.exists()) continue;
      final stat = await file.stat();
      final modMs = stat.modified.millisecondsSinceEpoch;
      if (cachedTimestamps[path] != modMs) {
        toProbe.add(path);
      }
    }

    int scanned = 0;
    final batchBuffer = <AudioTrack>[];

    const concurrency = 4;
    for (int i = 0; i < toProbe.length; i += concurrency) {
      final chunk = toProbe.sublist(
        i,
        (i + concurrency).clamp(0, toProbe.length),
      );
      final results = await Future.wait(
        chunk.map((path) async {
          final track = await _telemetry.probeTrack(path);
          scanned++;
          onProgress?.call(
            ScanProgress(
              scanned: scanned,
              total: toProbe.length,
              currentFile: p.basename(path),
            ),
          );
          return track;
        }),
      );

      for (final track in results) {
        if (track != null) batchBuffer.add(track);
      }

      if (batchBuffer.length >= 16) {
        await _db.upsertTracksBatch(batchBuffer);
        batchBuffer.clear();
      }
    }

    if (batchBuffer.isNotEmpty) {
      await _db.upsertTracksBatch(batchBuffer);
    }

    if (pruneMissing) {
      await _db.removeMissingPaths(audioPaths.toSet());
    }

    return toProbe.length;
  }

  Future<int> pickAndImportAudioFiles({
    void Function(ScanProgress progress)? onProgress,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions:
          supportedExtensions.map((e) => e.replaceFirst('.', '')).toList(),
    );

    if (result == null || result.files.isEmpty) return 0;

    final paths = result.files
        .map((f) => f.path)
        .whereType<String>()
        .where(_isSupportedAudio)
        .toList();

    final imported = <AudioTrack>[];
    for (int i = 0; i < paths.length; i++) {
      final path = paths[i];
      onProgress?.call(
        ScanProgress(
          scanned: i + 1,
          total: paths.length,
          currentFile: p.basename(path),
        ),
      );
      final track = await _telemetry.probeTrack(path);
      if (track != null) imported.add(track);
    }

    await _db.upsertTracksBatch(imported);
    return imported.length;
  }

  /// Uses native Android SAF `ACTION_OPEN_DOCUMENT_TREE` on Android (resolving primary & SD card paths),
  /// falling back to `FilePicker.getDirectoryPath` on desktop/other platforms.
  Future<String?> pickFolderToScan() async {
    if (Platform.isAndroid) {
      final safPath = await _mediaStore.pickDirectoryTree();
      if (safPath != null && safPath.isNotEmpty) {
        return safPath;
      }
    }
    return FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select Music Folder',
    );
  }
}
