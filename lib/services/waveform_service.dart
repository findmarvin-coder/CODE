import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/audio_track.dart';
import 'database_service.dart';

class _PeakArgs {
  const _PeakArgs(this.bytes, this.bucketCount);
  final Uint8List bytes;
  final int bucketCount;
}

List<double> _computePeaksIsolate(_PeakArgs args) {
  final sampleCount = args.bytes.length ~/ 2;
  if (sampleCount <= 0) return List<double>.filled(args.bucketCount, 0.15);

  final data = ByteData.sublistView(args.bytes);
  final samplesPerBucket = math.max(1, sampleCount ~/ args.bucketCount);
  final raw = List<double>.filled(args.bucketCount, 0.0);

  double globalMax = 0.001;
  for (int b = 0; b < args.bucketCount; b++) {
    final start = b * samplesPerBucket;
    final end = math.min(sampleCount, start + samplesPerBucket);
    double peak = 0.0;
    for (int i = start; i < end; i++) {
      final v = data.getInt16(i * 2, Endian.little).abs() / 32768.0;
      if (v > peak) peak = v;
    }
    raw[b] = peak;
    if (peak > globalMax) globalMax = peak;
  }

  return raw
      .map((v) => ((v / globalMax) * 0.92 + 0.08).clamp(0.08, 1.0))
      .toList();
}

class WaveformService {
  WaveformService(this._db);

  final DatabaseService _db;
  final Map<String, List<double>> _memoryCache = {};

  /// Extracts [bucketCount] normalized amplitude peaks via FFmpegKit (downsampled mono PCM)
  /// and caches them in SQLite for zero-jank waveform scrubbing.
  Future<List<double>> getOrExtractPeaks(
    AudioTrack track, {
    int bucketCount = 140,
  }) async {
    if (track.waveformPeaks.isNotEmpty) {
      return track.waveformPeaks;
    }
    if (_memoryCache.containsKey(track.id)) {
      return _memoryCache[track.id]!;
    }

    final tempDir = await getTemporaryDirectory();
    final pcmPath = p.join(tempDir.path, 'wf_${track.id}.pcm');
    final pcmFile = File(pcmPath);

    try {
      final escapedIn = track.filePath.replaceAll('"', r'\"');
      final escapedOut = pcmPath.replaceAll('"', r'\"');

      // Fast mono 160 Hz downsample: ~12 KB for a 4-minute lossless track
      final session = await FFmpegKit.execute(
        '-y -i "$escapedIn" -vn -ac 1 -ar 160 -f s16le "$escapedOut"',
      );
      final rc = await session.getReturnCode();

      if (ReturnCode.isSuccess(rc) && await pcmFile.exists()) {
        final bytes = await pcmFile.readAsBytes();
        final peaks = await compute(
          _computePeaksIsolate,
          _PeakArgs(bytes, bucketCount),
        );
        _memoryCache[track.id] = peaks;
        await _db.updateWaveformPeaks(track.id, jsonEncode(peaks));
        return peaks;
      }
    } catch (_) {
      // Fall back to deterministic studio bars if extraction fails
    } finally {
      if (await pcmFile.exists()) {
        await pcmFile.delete();
      }
    }

    final fallback = _deterministicPlaceholder(track.id, bucketCount);
    _memoryCache[track.id] = fallback;
    return fallback;
  }

  List<double> _deterministicPlaceholder(String seed, int count) {
    final rng = math.Random(seed.hashCode);
    return List<double>.generate(
      count,
      (i) {
        final wave = (math.sin(i * 0.25) + 1) * 0.25;
        return (0.18 + wave + rng.nextDouble() * 0.35).clamp(0.1, 0.95);
      },
    );
  }
}
