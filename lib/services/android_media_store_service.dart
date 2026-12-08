import 'dart:io';

import 'package:flutter/services.dart';

class AudioFolderInfo {
  const AudioFolderInfo({
    required this.path,
    required this.name,
    required this.trackCount,
  });

  final String path;
  final String name;
  final int trackCount;

  factory AudioFolderInfo.fromMap(Map<dynamic, dynamic> map) {
    return AudioFolderInfo(
      path: (map['path'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      trackCount: (map['trackCount'] as int?) ?? 0,
    );
  }
}

/// Bridge to native Android MediaStore & Storage Access Framework (SAF)
/// implemented in `MainActivity.kt` so Music Folders work reliably on Android 10–15+.
class AndroidMediaStoreService {
  static const _channel = MethodChannel('com.musiclibrary.app/media_scanner');

  Future<List<AudioFolderInfo>> queryAudioFolders() async {
    if (!Platform.isAndroid) return const [];
    try {
      final raw = await _channel.invokeListMethod<dynamic>('queryAudioFolders');
      if (raw == null) return const [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map(AudioFolderInfo.fromMap)
          .where((f) => f.path.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<String>> queryAudioFiles({List<String> allowedFolders = const []}) async {
    if (!Platform.isAndroid) return const [];
    try {
      final raw = await _channel.invokeListMethod<String>(
        'queryAudioFiles',
        {'folders': allowedFolders},
      );
      return raw ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<String?> pickDirectoryTree() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('pickDirectoryTree');
    } catch (_) {
      return null;
    }
  }

  Future<void> scanMediaFile(String filePath) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('scanMediaFile', {'path': filePath});
    } catch (_) {}
  }
}
