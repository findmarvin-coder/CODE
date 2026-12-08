import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/audio_track.dart';
import '../models/custom_eq.dart';

class DatabaseService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, 'music_library.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tracks (
            id TEXT PRIMARY KEY,
            file_path TEXT UNIQUE NOT NULL,
            title TEXT NOT NULL,
            artist TEXT NOT NULL,
            album_artist TEXT NOT NULL,
            album TEXT NOT NULL,
            year INTEGER,
            genre TEXT NOT NULL,
            track_number INTEGER NOT NULL DEFAULT 0,
            disc_number INTEGER NOT NULL DEFAULT 1,
            duration_ms INTEGER NOT NULL DEFAULT 0,
            file_size_bytes INTEGER NOT NULL DEFAULT 0,
            last_modified_ms INTEGER NOT NULL DEFAULT 0,
            added_at_ms INTEGER NOT NULL DEFAULT 0,
            last_played_at_ms INTEGER,
            play_count INTEGER NOT NULL DEFAULT 0,
            cover_path TEXT,
            waveform_peaks TEXT,
            codec TEXT NOT NULL,
            sample_rate_hz INTEGER NOT NULL DEFAULT 44100,
            bit_depth INTEGER NOT NULL DEFAULT 16,
            bitrate_kbps INTEGER NOT NULL DEFAULT 0,
            channels INTEGER NOT NULL DEFAULT 2,
            channel_layout TEXT NOT NULL DEFAULT 'stereo'
          );
        ''');

        await db.execute(
            'CREATE INDEX idx_tracks_album_artist ON tracks(album_artist);');
        await db.execute('CREATE INDEX idx_tracks_album ON tracks(album);');
        await db.execute('CREATE INDEX idx_tracks_year ON tracks(year);');
        await db.execute('CREATE INDEX idx_tracks_genre ON tracks(genre);');
        await db.execute('CREATE INDEX idx_tracks_title ON tracks(title);');
        await db.execute(
            'CREATE INDEX idx_tracks_recent_played ON tracks(last_played_at_ms);');

        await db.execute('''
          CREATE TABLE custom_eqs (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            bands_json TEXT NOT NULL,
            manual_preamp_db REAL NOT NULL DEFAULT 0.0,
            auto_preamp_enabled INTEGER NOT NULL DEFAULT 1,
            limiter_enabled INTEGER NOT NULL DEFAULT 1,
            created_at_ms INTEGER NOT NULL,
            updated_at_ms INTEGER NOT NULL
          );
        ''');
      },
    );
    return _db!;
  }

  // ---------------- TRACKS ----------------

  Future<List<AudioTrack>> getAllTracks() async {
    final db = await database;
    final rows = await db.query(
      'tracks',
      orderBy: 'LOWER(title) ASC',
    );
    return rows.map(AudioTrack.fromMap).toList();
  }

  Future<Map<String, int>> getIndexedFileTimestamps() async {
    final db = await database;
    final rows = await db.query(
      'tracks',
      columns: ['file_path', 'last_modified_ms'],
    );
    return {
      for (final r in rows)
        r['file_path'] as String: (r['last_modified_ms'] as int?) ?? 0,
    };
  }

  Future<void> upsertTrack(AudioTrack track) async {
    final db = await database;
    await db.insert(
      'tracks',
      track.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertTracksBatch(List<AudioTrack> tracks) async {
    if (tracks.isEmpty) return;
    final db = await database;

    // Preserve user-assigned custom covers across library rescans
    final existing = await db.query(
      'tracks',
      columns: ['id', 'cover_path'],
      where: "cover_path LIKE '%custom_covers%'",
    );
    final preservedCovers = <String, String>{
      for (final r in existing)
        if (r['cover_path'] is String)
          r['id'] as String: r['cover_path'] as String,
    };

    final batch = db.batch();
    for (final t in tracks) {
      final preserved = preservedCovers[t.id];
      final toSave =
          preserved != null ? t.copyWith(coverPath: preserved) : t;
      batch.insert(
        'tracks',
        toSave.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> updateTrackCover(String trackId, String? coverPath) async {
    final db = await database;
    await db.update(
      'tracks',
      {'cover_path': coverPath},
      where: 'id = ?',
      whereArgs: [trackId],
    );
  }

  Future<void> updateAlbumCover({
    required String album,
    required String albumArtist,
    required String? coverPath,
  }) async {
    final db = await database;
    await db.update(
      'tracks',
      {'cover_path': coverPath},
      where: 'LOWER(album) = ? AND LOWER(album_artist) = ?',
      whereArgs: [album.toLowerCase(), albumArtist.toLowerCase()],
    );
  }

  Future<void> removeMissingPaths(Set<String> validPaths) async {
    final db = await database;
    final existing = await db.query('tracks', columns: ['file_path']);
    final batch = db.batch();
    for (final row in existing) {
      final path = row['file_path'] as String;
      if (!validPaths.contains(path)) {
        batch.delete('tracks', where: 'file_path = ?', whereArgs: [path]);
      }
    }
    await batch.commit(noResult: true);
  }

  Future<void> recordPlayback(String trackId) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.rawUpdate(
      '''
      UPDATE tracks
      SET play_count = play_count + 1,
          last_played_at_ms = ?
      WHERE id = ?
      ''',
      [now, trackId],
    );
  }

  Future<void> updateWaveformPeaks(String trackId, String peaksJson) async {
    final db = await database;
    await db.update(
      'tracks',
      {'waveform_peaks': peaksJson},
      where: 'id = ?',
      whereArgs: [trackId],
    );
  }

  // ---------------- CUSTOM EQS (User Create / Update / Delete) ----------------

  Future<List<CustomEq>> getAllCustomEqs() async {
    final db = await database;
    final rows = await db.query(
      'custom_eqs',
      orderBy: 'updated_at_ms DESC',
    );
    return rows.map(CustomEq.fromMap).toList();
  }

  Future<void> saveCustomEq(CustomEq eq) async {
    final db = await database;
    await db.insert(
      'custom_eqs',
      eq.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCustomEq(String id) async {
    final db = await database;
    await db.delete(
      'custom_eqs',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
