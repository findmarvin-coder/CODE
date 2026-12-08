import 'dart:convert';

import 'stream_telemetry.dart';

class AudioTrack {
  const AudioTrack({
    required this.id,
    required this.filePath,
    required this.title,
    required this.artist,
    required this.albumArtist,
    required this.album,
    this.year,
    required this.genre,
    required this.trackNumber,
    required this.discNumber,
    required this.durationMs,
    required this.fileSizeBytes,
    required this.lastModifiedMs,
    required this.addedAtMs,
    this.lastPlayedAtMs,
    this.playCount = 0,
    this.coverPath,
    this.waveformPeaks = const [],
    required this.telemetry,
  });

  final String id;
  final String filePath;
  final String title;
  final String artist;
  final String albumArtist;
  final String album;
  final int? year;
  final String genre;
  final int trackNumber;
  final int discNumber;
  final int durationMs;
  final int fileSizeBytes;
  final int lastModifiedMs;
  final int addedAtMs;
  final int? lastPlayedAtMs;
  final int playCount;
  final String? coverPath;
  final List<double> waveformPeaks;
  final StreamTelemetry telemetry;

  Duration get duration => Duration(milliseconds: durationMs);

  String get effectiveAlbumArtist =>
      albumArtist.trim().isNotEmpty ? albumArtist.trim() : artist.trim();

  String get effectiveAlbum =>
      album.trim().isNotEmpty ? album.trim() : 'Unknown Album';

  String get effectiveGenre =>
      genre.trim().isNotEmpty ? genre.trim() : 'Unknown Genre';

  List<String> get splitGenres {
    final raw = effectiveGenre;
    return raw
        .split(RegExp(r'[;,/]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  AudioTrack copyWith({
    String? title,
    String? artist,
    String? albumArtist,
    String? album,
    int? year,
    String? genre,
    int? trackNumber,
    int? discNumber,
    int? durationMs,
    int? lastPlayedAtMs,
    int? playCount,
    String? coverPath,
    List<double>? waveformPeaks,
    StreamTelemetry? telemetry,
  }) {
    return AudioTrack(
      id: id,
      filePath: filePath,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      albumArtist: albumArtist ?? this.albumArtist,
      album: album ?? this.album,
      year: year ?? this.year,
      genre: genre ?? this.genre,
      trackNumber: trackNumber ?? this.trackNumber,
      discNumber: discNumber ?? this.discNumber,
      durationMs: durationMs ?? this.durationMs,
      fileSizeBytes: fileSizeBytes,
      lastModifiedMs: lastModifiedMs,
      addedAtMs: addedAtMs,
      lastPlayedAtMs: lastPlayedAtMs ?? this.lastPlayedAtMs,
      playCount: playCount ?? this.playCount,
      coverPath: coverPath ?? this.coverPath,
      waveformPeaks: waveformPeaks ?? this.waveformPeaks,
      telemetry: telemetry ?? this.telemetry,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'file_path': filePath,
      'title': title,
      'artist': artist,
      'album_artist': albumArtist,
      'album': album,
      'year': year,
      'genre': genre,
      'track_number': trackNumber,
      'disc_number': discNumber,
      'duration_ms': durationMs,
      'file_size_bytes': fileSizeBytes,
      'last_modified_ms': lastModifiedMs,
      'added_at_ms': addedAtMs,
      'last_played_at_ms': lastPlayedAtMs,
      'play_count': playCount,
      'cover_path': coverPath,
      'waveform_peaks':
          waveformPeaks.isEmpty ? null : jsonEncode(waveformPeaks),
      'codec': telemetry.codec,
      'sample_rate_hz': telemetry.sampleRateHz,
      'bit_depth': telemetry.bitDepth,
      'bitrate_kbps': telemetry.bitrateKbps,
      'channels': telemetry.channels,
      'channel_layout': telemetry.channelLayout,
    };
  }

  factory AudioTrack.fromMap(Map<String, Object?> map) {
    List<double> peaks = const [];
    final rawPeaks = map['waveform_peaks'] as String?;
    if (rawPeaks != null && rawPeaks.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPeaks) as List<dynamic>;
        peaks = decoded.map((e) => (e as num).toDouble()).toList();
      } catch (_) {}
    }

    return AudioTrack(
      id: map['id'] as String,
      filePath: map['file_path'] as String,
      title: (map['title'] as String?) ?? 'Untitled',
      artist: (map['artist'] as String?) ?? 'Unknown Artist',
      albumArtist: (map['album_artist'] as String?) ??
          (map['artist'] as String?) ??
          'Unknown Artist',
      album: (map['album'] as String?) ?? 'Unknown Album',
      year: map['year'] as int?,
      genre: (map['genre'] as String?) ?? 'Unknown Genre',
      trackNumber: (map['track_number'] as int?) ?? 0,
      discNumber: (map['disc_number'] as int?) ?? 1,
      durationMs: (map['duration_ms'] as int?) ?? 0,
      fileSizeBytes: (map['file_size_bytes'] as int?) ?? 0,
      lastModifiedMs: (map['last_modified_ms'] as int?) ?? 0,
      addedAtMs: (map['added_at_ms'] as int?) ?? 0,
      lastPlayedAtMs: map['last_played_at_ms'] as int?,
      playCount: (map['play_count'] as int?) ?? 0,
      coverPath: map['cover_path'] as String?,
      waveformPeaks: peaks,
      telemetry: StreamTelemetry(
        codec: (map['codec'] as String?) ?? 'unknown',
        sampleRateHz: (map['sample_rate_hz'] as int?) ?? 44100,
        bitDepth: (map['bit_depth'] as int?) ?? 16,
        bitrateKbps: (map['bitrate_kbps'] as int?) ?? 0,
        channels: (map['channels'] as int?) ?? 2,
        channelLayout: (map['channel_layout'] as String?) ?? 'stereo',
      ),
    );
  }
}
