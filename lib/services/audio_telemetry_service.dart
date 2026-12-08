import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_audio/return_code.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/audio_track.dart';
import '../models/stream_telemetry.dart';

class AudioTelemetryService {
  String _hashPath(String filePath) =>
      sha1.convert(utf8.encode(filePath)).toString();

  Future<Directory> _coverCacheDir() async {
    final cacheDir = await getTemporaryDirectory();
    final dir = Directory(p.join(cacheDir.path, 'covers'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Extracts real stream telemetry, normalized ID3/Vorbis/MP4 tags,
  /// and embedded album artwork using FFprobeKit + FFmpegKit.
  Future<AudioTrack?> probeTrack(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return null;

    final stat = await file.stat();
    final id = _hashPath(filePath);
    final fallbackTitle = p.basenameWithoutExtension(filePath);

    final session = await FFprobeKit.getMediaInformation(filePath);
    final returnCode = await session.getReturnCode();
    final info = session.getMediaInformation();

    if (!ReturnCode.isSuccess(returnCode) || info == null) {
      // Fallback track if FFprobe couldn't inspect container
      final ext = p.extension(filePath).replaceFirst('.', '').toLowerCase();
      return AudioTrack(
        id: id,
        filePath: filePath,
        title: fallbackTitle,
        artist: 'Unknown Artist',
        albumArtist: 'Unknown Artist',
        album: 'Unknown Album',
        year: null,
        genre: 'Unknown Genre',
        trackNumber: 0,
        discNumber: 1,
        durationMs: 0,
        fileSizeBytes: stat.size,
        lastModifiedMs: stat.modified.millisecondsSinceEpoch,
        addedAtMs: DateTime.now().millisecondsSinceEpoch,
        telemetry: StreamTelemetry(
          codec: ext.isEmpty ? 'unknown' : ext,
          sampleRateHz: 44100,
          bitDepth: 16,
          bitrateKbps: 0,
          channels: 2,
          channelLayout: 'stereo',
        ),
      );
    }

    // Merge container-level and audio-stream-level tags (case-insensitive)
    final mergedTags = <String, String>{};
    final formatTags = info.getTags();
    if (formatTags != null) {
      formatTags.forEach((k, v) {
        if (k != null && v != null) {
          mergedTags[k.toString().toLowerCase().trim()] = v.toString().trim();
        }
      });
    }

    final streams = info.getStreams();
    dynamic audioStream;
    bool hasEmbeddedCover = false;

    for (final s in streams) {
      final type = s.getType()?.toLowerCase();
      if (type == 'audio' && audioStream == null) {
        audioStream = s;
      } else if (type == 'video') {
        final codec = s.getCodec()?.toLowerCase() ?? '';
        final props = s.getAllProperties();
        final attachedPic = props?['disposition']?['attached_pic'];
        if (attachedPic == 1 ||
            codec == 'mjpeg' ||
            codec == 'png' ||
            codec == 'webp') {
          hasEmbeddedCover = true;
        }
      }
    }

    if (audioStream != null) {
      final streamTags = audioStream.getTags() as Map<dynamic, dynamic>?;
      streamTags?.forEach((k, v) {
        if (k != null && v != null) {
          mergedTags.putIfAbsent(
            k.toString().toLowerCase().trim(),
            () => v.toString().trim(),
          );
        }
      });
    }

    final codec = (audioStream?.getCodec() as String?) ??
        p.extension(filePath).replaceFirst('.', '').toLowerCase();
    final sampleRateHz =
        int.tryParse((audioStream?.getSampleRate() as String?) ?? '') ?? 44100;

    final audioProps =
        audioStream?.getAllProperties() as Map<dynamic, dynamic>?;
    final rawBits = int.tryParse('${audioProps?['bits_per_raw_sample'] ?? ''}');
    final sampleBits = int.tryParse('${audioProps?['bits_per_sample'] ?? ''}');
    final bitDepth = _resolveBitDepth(
      codec: codec,
      bitsPerRawSample: rawBits,
      bitsPerSample: sampleBits,
    );

    final streamBitrateRaw =
        int.tryParse((audioStream?.getBitrate() as String?) ?? '') ??
            int.tryParse(info.getBitrate() ?? '') ??
            0;
    final bitrateKbps = (streamBitrateRaw / 1000).round();

    final channels = int.tryParse('${audioProps?['channels'] ?? ''}') ?? 2;
    final channelLayout =
        (audioProps?['channel_layout'] as String?) ??
            (channels == 1 ? 'mono' : 'stereo');

    final durationSec = double.tryParse(info.getDuration() ?? '') ?? 0.0;
    final durationMs = (durationSec * 1000).round();

    final title = _firstTag(mergedTags, ['title']) ?? fallbackTitle;
    final artist =
        _firstTag(mergedTags, ['artist', 'performer']) ?? 'Unknown Artist';
    final albumArtist = _firstTag(
          mergedTags,
          ['album_artist', 'albumartist', 'tpe2', 'band'],
        ) ??
        artist;
    final album = _firstTag(mergedTags, ['album']) ?? 'Unknown Album';
    final genre = _firstTag(mergedTags, ['genre']) ?? 'Unknown Genre';
    final year = _parseYear(
      _firstTag(
        mergedTags,
        ['date', 'year', 'tdrc', 'tyer', 'originaldate', 'creation_time'],
      ),
    );
    final trackNumber = _parseLeadingInt(
      _firstTag(mergedTags, ['track', 'tracknumber', 'trck']),
    );
    final discNumber = _parseLeadingInt(
      _firstTag(mergedTags, ['disc', 'discnumber', 'tpos']),
      fallback: 1,
    );

    String? coverPath;
    if (hasEmbeddedCover) {
      coverPath = await _extractCoverArt(filePath, id);
    } else {
      coverPath = await _findFolderCover(filePath);
    }

    return AudioTrack(
      id: id,
      filePath: filePath,
      title: title,
      artist: artist,
      albumArtist: albumArtist,
      album: album,
      year: year,
      genre: genre,
      trackNumber: trackNumber,
      discNumber: discNumber,
      durationMs: durationMs,
      fileSizeBytes: stat.size,
      lastModifiedMs: stat.modified.millisecondsSinceEpoch,
      addedAtMs: DateTime.now().millisecondsSinceEpoch,
      coverPath: coverPath,
      telemetry: StreamTelemetry(
        codec: codec,
        sampleRateHz: sampleRateHz,
        bitDepth: bitDepth,
        bitrateKbps: bitrateKbps,
        channels: channels,
        channelLayout: channelLayout,
      ),
    );
  }

  int _resolveBitDepth({
    required String codec,
    int? bitsPerRawSample,
    int? bitsPerSample,
  }) {
    if (bitsPerRawSample != null && bitsPerRawSample > 0) {
      return bitsPerRawSample;
    }
    if (bitsPerSample != null && bitsPerSample > 0) {
      return bitsPerSample;
    }
    final lower = codec.toLowerCase();
    if (lower.contains('24')) return 24;
    if (lower.contains('32')) return 32;
    if (lower.startsWith('dsd')) return 1;
    return 16;
  }

  String? _firstTag(Map<String, String> tags, List<String> keys) {
    for (final k in keys) {
      final val = tags[k];
      if (val != null && val.trim().isNotEmpty) return val.trim();
    }
    return null;
  }

  int? _parseYear(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final match = RegExp(r'\b(19|20)\d{2}\b').firstMatch(raw);
    if (match != null) {
      return int.tryParse(match.group(0)!);
    }
    return null;
  }

  int _parseLeadingInt(String? raw, {int fallback = 0}) {
    if (raw == null || raw.isEmpty) return fallback;
    final match = RegExp(r'^\d+').firstMatch(raw.trim());
    if (match == null) return fallback;
    return int.tryParse(match.group(0)!) ?? fallback;
  }

  Future<String?> _extractCoverArt(String filePath, String id) async {
    final dir = await _coverCacheDir();
    final outPath = p.join(dir.path, '$id.jpg');
    final outFile = File(outPath);
    if (await outFile.exists() && await outFile.length() > 0) {
      return outPath;
    }

    final escapedIn = filePath.replaceAll('"', r'\"');
    final escapedOut = outPath.replaceAll('"', r'\"');

    final session = await FFmpegKit.execute(
      '-y -i "$escapedIn" -an -map 0:v:0 -frames:v 1 -vf "scale=600:-1" "$escapedOut"',
    );
    final rc = await session.getReturnCode();
    if (ReturnCode.isSuccess(rc) &&
        await outFile.exists() &&
        await outFile.length() > 0) {
      return outPath;
    }
    return null;
  }

  /// Checks sibling folder for standard audiophile cover filenames (cover.jpg, folder.png, etc.).
  Future<String?> _findFolderCover(String audioPath) async {
    final parent = Directory(p.dirname(audioPath));
    const candidates = [
      'cover.jpg',
      'cover.jpeg',
      'cover.png',
      'folder.jpg',
      'folder.png',
      'front.jpg',
      'front.png',
    ];
    for (final name in candidates) {
      final candidate = File(p.join(parent.path, name));
      if (await candidate.exists()) {
        return candidate.path;
      }
    }
    return null;
  }
}
