import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/android_media_store_service.dart';
import '../services/audio_telemetry_service.dart';
import '../services/audiophile_audio_handler.dart';
import '../services/cover_art_service.dart';
import '../services/database_service.dart';
import '../services/ffmpeg_export_service.dart';
import '../services/library_scanner_service.dart';
import '../services/permission_service.dart';
import '../services/waveform_service.dart';

/// Overridden in `main.dart` after `AudioService.init(...)`.
final audioHandlerProvider = Provider<AudiophileAudioHandler>((ref) {
  throw UnimplementedError('audioHandlerProvider must be overridden in main()');
});

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

final permissionServiceProvider = Provider<PermissionService>((ref) {
  return PermissionService();
});

final telemetryServiceProvider = Provider<AudioTelemetryService>((ref) {
  return AudioTelemetryService();
});

final androidMediaStoreServiceProvider =
    Provider<AndroidMediaStoreService>((ref) {
  return AndroidMediaStoreService();
});

final scannerServiceProvider = Provider<LibraryScannerService>((ref) {
  return LibraryScannerService(
    db: ref.watch(databaseServiceProvider),
    telemetry: ref.watch(telemetryServiceProvider),
    mediaStore: ref.watch(androidMediaStoreServiceProvider),
  );
});

final waveformServiceProvider = Provider<WaveformService>((ref) {
  return WaveformService(ref.watch(databaseServiceProvider));
});

final exportServiceProvider = Provider<FfmpegExportService>((ref) {
  return FfmpegExportService();
});

final coverArtServiceProvider = Provider<CoverArtService>((ref) {
  return CoverArtService();
});
