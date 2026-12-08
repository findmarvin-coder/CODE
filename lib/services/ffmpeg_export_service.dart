import 'dart:async';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/audio_track.dart';
import '../models/audiophile_settings.dart';
import '../models/custom_eq.dart';
import '../models/export_job.dart';
import 'eq_filter_builder.dart';

class FfmpegExportService {
  Future<Directory> _resolveExportDirectory() async {
    final publicMusic =
        Directory('/storage/emulated/0/Music/Music Library Exports');
    try {
      if (!await publicMusic.exists()) {
        await publicMusic.create(recursive: true);
      }
      final probe = File(p.join(publicMusic.path, '.write_test'));
      await probe.writeAsString('ok');
      await probe.delete();
      return publicMusic;
    } catch (_) {
      final external = await getExternalStorageDirectory();
      final fallback = Directory(
        p.join(
          (external ?? await getApplicationDocumentsDirectory()).path,
          'Exports',
        ),
      );
      if (!await fallback.exists()) {
        await fallback.create(recursive: true);
      }
      return fallback;
    }
  }

  String _sanitizeFilename(String raw) {
    return raw
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Exports [track] with optional [customEq] and [settings] into FLAC 24-bit, WAV, or MP3 320k.
  Future<ExportJobState> exportLossless24Bit({
    required AudioTrack track,
    required ExportFormat format,
    CustomEq? customEq,
    AudiophileSettings? settings,
    void Function(ExportJobState update)? onUpdate,
  }) async {
    final exportDir = await _resolveExportDirectory();
    final eqSuffix = (customEq != null && !customEq.isFlat)
        ? ' [${_sanitizeFilename(customEq.name)}]'
        : ' [${format.label}]';
    final baseName = _sanitizeFilename(track.title);
    final outPath = p.join(
      exportDir.path,
      '$baseName$eqSuffix.${format.extension}',
    );

    final filtergraph = EqFilterBuilder.buildParametricFiltergraph(
      customEq,
      settings: settings,
      sourceSampleRateHz: track.telemetry.sampleRateHz,
      eqEnabled: customEq != null,
    );

    final escapedIn = track.filePath.replaceAll('"', r'\"');
    final escapedOut = outPath.replaceAll('"', r'\"');
    final afArg = filtergraph.isNotEmpty ? '-af "$filtergraph" ' : '';

    final String command;
    switch (format) {
      case ExportFormat.flac24:
        command =
            '-y -i "$escapedIn" -map 0:a:0 -map 0:v? -c:v copy $afArg'
            '-c:a flac -sample_fmt s32 -bits_per_raw_sample 24 -compression_level 8 '
            '-map_metadata 0 "$escapedOut"';
        break;
      case ExportFormat.wav24:
        final wavCodec = switch (settings?.bitDepth ?? OutputBitDepth.bit24) {
          OutputBitDepth.bit16 => 'pcm_s16le',
          OutputBitDepth.bit24 => 'pcm_s24le',
          OutputBitDepth.float32 => 'pcm_f32le',
        };
        command =
            '-y -i "$escapedIn" -map 0:a:0 $afArg'
            '-c:a $wavCodec -rf64 auto -map_metadata 0 "$escapedOut"';
        break;
      case ExportFormat.mp3320:
        command =
            '-y -i "$escapedIn" -map 0:a:0 -map 0:v? -c:v copy $afArg'
            '-c:a libmp3lame -b:a 320k -id3v2_version 3 '
            '-map_metadata 0 "$escapedOut"';
        break;
    }

    final completer = Completer<ExportJobState>();
    int? activeSessionId;

    onUpdate?.call(
      const ExportJobState(status: ExportStatus.running, progress: 0.0),
    );

    final session = await FFmpegKit.executeAsync(
      command,
      (completedSession) async {
        final rc = await completedSession.getReturnCode();
        if (ReturnCode.isSuccess(rc)) {
          final done = ExportJobState(
            status: ExportStatus.completed,
            progress: 1.0,
            outputPath: outPath,
            sessionId: activeSessionId,
          );
          onUpdate?.call(done);
          if (!completer.isCompleted) completer.complete(done);
        } else if (ReturnCode.isCancel(rc)) {
          final cancelled = ExportJobState(
            status: ExportStatus.cancelled,
            progress: 0.0,
            sessionId: activeSessionId,
          );
          onUpdate?.call(cancelled);
          if (!completer.isCompleted) completer.complete(cancelled);
        } else {
          final tailLog = await completedSession.getFailStackTrace() ??
              await completedSession.getOutput() ??
              'FFmpeg export failed';
          final failed = ExportJobState(
            status: ExportStatus.failed,
            progress: 0.0,
            errorMessage: tailLog,
            sessionId: activeSessionId,
          );
          onUpdate?.call(failed);
          if (!completer.isCompleted) completer.complete(failed);
        }
      },
      null,
      (statistics) {
        if (track.durationMs <= 0) return;
        final timeMs = statistics.getTime();
        final ratio = (timeMs / track.durationMs).clamp(0.0, 0.99);
        onUpdate?.call(
          ExportJobState(
            status: ExportStatus.running,
            progress: ratio,
            sessionId: activeSessionId,
          ),
        );
      },
    );

    activeSessionId = session.getSessionId();
    onUpdate?.call(
      ExportJobState(
        status: ExportStatus.running,
        progress: 0.02,
        sessionId: activeSessionId,
      ),
    );

    return completer.future;
  }

  Future<void> cancelExport(int? sessionId) async {
    if (sessionId != null) {
      await FFmpegKit.cancel(sessionId);
    } else {
      await FFmpegKit.cancel();
    }
  }
}
