import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/audio_track.dart';
import '../models/stream_telemetry.dart';
import '../services/android_media_store_service.dart';
import '../services/audiophile_audio_handler.dart';
import '../services/cover_art_service.dart';
import '../services/database_service.dart';
import '../services/library_scanner_service.dart';
import '../services/permission_service.dart';
import 'app_providers.dart';
import 'settings_provider.dart';

enum SongSortOrder {
  titleAsc,
  recentAdded,
  highestResolution,
  durationDesc,
}

class AlbumGroup {
  const AlbumGroup({
    required this.key,
    required this.name,
    required this.albumArtist,
    required this.tracks,
    this.year,
    this.coverPath,
  });

  final String key;
  final String name;
  final String albumArtist;
  final List<AudioTrack> tracks;
  final int? year;
  final String? coverPath;

  bool get hasHiRes => tracks
      .any((t) => t.telemetry.qualityTier == AudioQualityTier.hiRes);
}

class AlbumArtistGroup {
  const AlbumArtistGroup({
    required this.name,
    required this.tracks,
    required this.albumCount,
    this.coverPath,
  });

  final String name;
  final List<AudioTrack> tracks;
  final int albumCount;
  final String? coverPath;
}

class YearGroup {
  const YearGroup({
    required this.year,
    required this.tracks,
  });

  /// Null indicates tracks without a release year tag ("Unknown Year").
  final int? year;
  final List<AudioTrack> tracks;

  String get label => year?.toString() ?? 'Unknown Year';
}

class GenreGroup {
  const GenreGroup({
    required this.name,
    required this.tracks,
  });

  final String name;
  final List<AudioTrack> tracks;
}

class LibraryState {
  const LibraryState({
    this.tracks = const [],
    this.isScanning = false,
    this.scanProgress,
    this.permissionDenied = false,
    this.permanentlyDenied = false,
    this.customFolders = const [],
    this.searchQuery = '',
    this.sortOrder = SongSortOrder.titleAsc,
    this.statusMessage,
    this.defaultCoverPath,
  });

  final List<AudioTrack> tracks;
  final bool isScanning;
  final ScanProgress? scanProgress;
  final bool permissionDenied;
  final bool permanentlyDenied;
  final List<String> customFolders;
  final String searchQuery;
  final SongSortOrder sortOrder;
  final String? statusMessage;
  final String? defaultCoverPath;

  int get hiResCount => tracks
      .where((t) => t.telemetry.qualityTier == AudioQualityTier.hiRes)
      .length;

  int get losslessCount =>
      tracks.where((t) => t.telemetry.isLossless).length;

  LibraryState copyWith({
    List<AudioTrack>? tracks,
    bool? isScanning,
    ScanProgress? scanProgress,
    bool clearProgress = false,
    bool? permissionDenied,
    bool? permanentlyDenied,
    List<String>? customFolders,
    String? searchQuery,
    SongSortOrder? sortOrder,
    String? statusMessage,
    bool clearStatus = false,
    String? defaultCoverPath,
    bool clearDefaultCover = false,
  }) {
    return LibraryState(
      tracks: tracks ?? this.tracks,
      isScanning: isScanning ?? this.isScanning,
      scanProgress: clearProgress ? null : (scanProgress ?? this.scanProgress),
      permissionDenied: permissionDenied ?? this.permissionDenied,
      permanentlyDenied: permanentlyDenied ?? this.permanentlyDenied,
      customFolders: customFolders ?? this.customFolders,
      searchQuery: searchQuery ?? this.searchQuery,
      sortOrder: sortOrder ?? this.sortOrder,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      defaultCoverPath: clearDefaultCover
          ? null
          : (defaultCoverPath ?? this.defaultCoverPath),
    );
  }
}

class LibraryNotifier extends StateNotifier<LibraryState> {
  LibraryNotifier({
    required DatabaseService db,
    required LibraryScannerService scanner,
    required PermissionService permissions,
    required CoverArtService coverArt,
    required AudiophileAudioHandler audioHandler,
  })  : _db = db,
        _scanner = scanner,
        _permissions = permissions,
        _coverArt = coverArt,
        _audioHandler = audioHandler,
        super(const LibraryState()) {
    _bootstrap();
  }

  static const _foldersPrefKey = 'music_library_custom_folders';
  static const _defaultCoverPrefKey = 'music_library_default_cover_path';

  final DatabaseService _db;
  final LibraryScannerService _scanner;
  final PermissionService _permissions;
  final CoverArtService _coverArt;
  final AudiophileAudioHandler _audioHandler;

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final savedFolders = prefs.getStringList(_foldersPrefKey) ?? const [];
    final defaultCover = prefs.getString(_defaultCoverPrefKey);
    final cachedTracks = await _db.getAllTracks();
    state = state.copyWith(
      tracks: cachedTracks,
      customFolders: savedFolders,
      defaultCoverPath: defaultCover,
    );
  }

  Future<void> reloadFromDatabase() async {
    final tracks = await _db.getAllTracks();
    state = state.copyWith(tracks: tracks);
  }

  Future<void> scanLocalLibrary() async {
    if (state.isScanning) return;

    final perm = await _permissions.requestAudioLibraryPermissions();
    if (!perm.granted) {
      state = state.copyWith(
        permissionDenied: true,
        permanentlyDenied: perm.permanentlyDenied,
      );
      return;
    }

    state = state.copyWith(
      isScanning: true,
      permissionDenied: false,
      permanentlyDenied: false,
      clearStatus: true,
    );

    try {
      // Empty customFolders means scan all MediaStore audio folders on Android
      final indexedCount = await _scanner.scanDirectories(
        directories: state.customFolders,
        pruneMissing: state.customFolders.isNotEmpty,
        onProgress: (p) {
          state = state.copyWith(scanProgress: p);
        },
      );
      final tracks = await _db.getAllTracks();
      state = state.copyWith(
        tracks: tracks,
        isScanning: false,
        clearProgress: true,
        statusMessage: indexedCount > 0
            ? 'Indexed $indexedCount new/updated audio files.'
            : 'Library is up to date (${tracks.length} tracks).',
      );
    } catch (e) {
      state = state.copyWith(
        isScanning: false,
        clearProgress: true,
        statusMessage: 'Scan error: $e',
      );
    }
  }

  Future<void> pickAndImportFiles() async {
    if (state.isScanning) return;
    state = state.copyWith(isScanning: true, clearStatus: true);
    try {
      final count = await _scanner.pickAndImportAudioFiles(
        onProgress: (p) => state = state.copyWith(scanProgress: p),
      );
      final tracks = await _db.getAllTracks();
      state = state.copyWith(
        tracks: tracks,
        isScanning: false,
        clearProgress: true,
        statusMessage:
            count > 0 ? 'Imported $count audio file(s).' : null,
      );
    } catch (e) {
      state = state.copyWith(
        isScanning: false,
        clearProgress: true,
        statusMessage: 'Import error: $e',
      );
    }
  }

  Future<List<AudioFolderInfo>> discoverDeviceFolders() async {
    final perm = await _permissions.requestAudioLibraryPermissions();
    if (!perm.granted) {
      state = state.copyWith(
        permissionDenied: true,
        permanentlyDenied: perm.permanentlyDenied,
      );
      return const [];
    }
    return _scanner.discoverAudioFolders();
  }

  Future<String?> pickAdditionalFolder() async {
    return _scanner.pickFolderToScan();
  }

  Future<void> saveSelectedFoldersAndScan(List<String> selectedFolders) async {
    final normalized = selectedFolders
        .map((f) => f.trim().replaceAll(RegExp(r'/+$'), ''))
        .where((f) => f.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_foldersPrefKey, normalized);
    state = state.copyWith(customFolders: normalized);
    await scanLocalLibrary();
  }

  Future<void> addCustomFolderAndScan() async {
    final folder = await _scanner.pickFolderToScan();
    if (folder == null || folder.isEmpty) return;

    final updated = {...state.customFolders, folder}.toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_foldersPrefKey, updated);

    state = state.copyWith(customFolders: updated);
    await scanLocalLibrary();
  }

  Future<void> removeCustomFolder(String folder) async {
    final updated = state.customFolders.where((f) => f != folder).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_foldersPrefKey, updated);
    state = state.copyWith(customFolders: updated);
  }

  Future<void> markTrackPlayed(String trackId) async {
    await _db.recordPlayback(trackId);
    await reloadFromDatabase();
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setSortOrder(SongSortOrder order) {
    state = state.copyWith(sortOrder: order);
  }

  // ---------------- CUSTOM ALBUM / SONG ARTWORK PICKERS ----------------

  Future<bool> pickCustomCoverForTrack(AudioTrack track) async {
    final savedPath =
        await _coverArt.pickAndStoreImage(key: 'track_${track.id}');
    if (savedPath == null) return false;
    await _db.updateTrackCover(track.id, savedPath);
    final updated = await _db.getAllTracks();
    state = state.copyWith(
      tracks: updated,
      statusMessage: 'Updated picture for "${track.title}".',
    );
    _audioHandler.refreshTracksMetadata(updated);
    return true;
  }

  Future<bool> pickCustomCoverForAlbum({
    required String album,
    required String albumArtist,
  }) async {
    final savedPath = await _coverArt.pickAndStoreImage(
      key: 'album_${album.toLowerCase()}_${albumArtist.toLowerCase()}',
    );
    if (savedPath == null) return false;
    await _db.updateAlbumCover(
      album: album,
      albumArtist: albumArtist,
      coverPath: savedPath,
    );
    final updated = await _db.getAllTracks();
    state = state.copyWith(
      tracks: updated,
      statusMessage: 'Updated picture for album "$album".',
    );
    _audioHandler.refreshTracksMetadata(updated);
    return true;
  }

  Future<void> removeCustomCoverForTrack(AudioTrack track) async {
    await _coverArt.deleteIfCustom(track.coverPath);
    await _db.updateTrackCover(track.id, null);
    final updated = await _db.getAllTracks();
    state = state.copyWith(
      tracks: updated,
      statusMessage: 'Removed picture for "${track.title}".',
    );
    _audioHandler.refreshTracksMetadata(updated);
  }

  Future<void> removeCustomCoverForAlbum({
    required String album,
    required String albumArtist,
    String? existingCoverPath,
  }) async {
    await _coverArt.deleteIfCustom(existingCoverPath);
    await _db.updateAlbumCover(
      album: album,
      albumArtist: albumArtist,
      coverPath: null,
    );
    final updated = await _db.getAllTracks();
    state = state.copyWith(
      tracks: updated,
      statusMessage: 'Removed picture for album "$album".',
    );
    _audioHandler.refreshTracksMetadata(updated);
  }

  Future<bool> pickDefaultMissingCover() async {
    final savedPath =
        await _coverArt.pickAndStoreImage(key: 'default_missing_cover');
    if (savedPath == null) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_defaultCoverPrefKey, savedPath);
    state = state.copyWith(
      defaultCoverPath: savedPath,
      statusMessage: 'Set default picture for tracks without artwork.',
    );
    return true;
  }

  Future<void> clearDefaultMissingCover() async {
    await _coverArt.deleteIfCustom(state.defaultCoverPath);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_defaultCoverPrefKey);
    state = state.copyWith(
      clearDefaultCover: true,
      statusMessage: 'Cleared default missing-artwork picture.',
    );
  }
}

final libraryProvider =
    StateNotifierProvider<LibraryNotifier, LibraryState>((ref) {
  return LibraryNotifier(
    db: ref.watch(databaseServiceProvider),
    scanner: ref.watch(scannerServiceProvider),
    permissions: ref.watch(permissionServiceProvider),
    coverArt: ref.watch(coverArtServiceProvider),
    audioHandler: ref.watch(audioHandlerProvider),
  );
});

/// Respects the Settings toggle "Ignore tracks under 30 seconds" across all 6 library views.
final visibleTracksProvider = Provider<List<AudioTrack>>((ref) {
  final tracks = ref.watch(libraryProvider).tracks;
  final ignoreShort = ref.watch(
    audiophileSettingsProvider.select((s) => s.ignoreTracksUnder30s),
  );
  if (!ignoreShort) return tracks;
  return tracks
      .where((t) => t.durationMs == 0 || t.durationMs >= 30000)
      .toList();
});

/// 1. HOME — Recently Played & Recently Added
final recentlyPlayedTracksProvider = Provider<List<AudioTrack>>((ref) {
  final tracks = ref.watch(visibleTracksProvider);
  final played = tracks.where((t) => t.lastPlayedAtMs != null).toList()
    ..sort((a, b) => (b.lastPlayedAtMs ?? 0).compareTo(a.lastPlayedAtMs ?? 0));
  return played.take(15).toList();
});

final recentlyAddedTracksProvider = Provider<List<AudioTrack>>((ref) {
  final tracks = List<AudioTrack>.from(ref.watch(visibleTracksProvider))
    ..sort((a, b) => b.addedAtMs.compareTo(a.addedAtMs));
  return tracks.take(15).toList();
});

/// 2. ALBUM ARTIST
final albumArtistsProvider = Provider<List<AlbumArtistGroup>>((ref) {
  final tracks = ref.watch(visibleTracksProvider);
  final grouped = <String, List<AudioTrack>>{};
  for (final t in tracks) {
    final key = t.effectiveAlbumArtist;
    grouped.putIfAbsent(key, () => []).add(t);
  }

  final groups = grouped.entries.map((entry) {
    final artistTracks = List<AudioTrack>.from(entry.value)
      ..sort(_compareAlbumTrackOrder);
    final albumSet = artistTracks.map((t) => t.effectiveAlbum).toSet();
    final covers = artistTracks.map((t) => t.coverPath).whereType<String>();
    final cover = covers.isNotEmpty ? covers.first : null;
    return AlbumArtistGroup(
      name: entry.key,
      tracks: artistTracks,
      albumCount: albumSet.length,
      coverPath: cover,
    );
  }).toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  return groups;
});

/// 3. ALBUM
final albumsProvider = Provider<List<AlbumGroup>>((ref) {
  final tracks = ref.watch(visibleTracksProvider);
  final grouped = <String, List<AudioTrack>>{};
  for (final t in tracks) {
    final key = '${t.effectiveAlbum.toLowerCase()}||${t.effectiveAlbumArtist.toLowerCase()}';
    grouped.putIfAbsent(key, () => []).add(t);
  }

  final groups = grouped.entries.map((entry) {
    final albumTracks = List<AudioTrack>.from(entry.value)
      ..sort(_compareAlbumTrackOrder);
    final first = albumTracks.first;
    final covers = albumTracks.map((t) => t.coverPath).whereType<String>();
    final cover = covers.isNotEmpty ? covers.first : null;
    final years = albumTracks.map((t) => t.year).whereType<int>();
    final year = years.isNotEmpty ? years.first : null;
    return AlbumGroup(
      key: entry.key,
      name: first.effectiveAlbum,
      albumArtist: first.effectiveAlbumArtist,
      tracks: albumTracks,
      year: year,
      coverPath: cover,
    );
  }).toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  return groups;
});

/// 4. SONGS (filtered + sorted)
final filteredSongsProvider = Provider<List<AudioTrack>>((ref) {
  final state = ref.watch(libraryProvider);
  final visible = ref.watch(visibleTracksProvider);
  final query = state.searchQuery.trim().toLowerCase();

  var list = visible.where((t) {
    if (query.isEmpty) return true;
    return t.title.toLowerCase().contains(query) ||
        t.artist.toLowerCase().contains(query) ||
        t.effectiveAlbumArtist.toLowerCase().contains(query) ||
        t.effectiveAlbum.toLowerCase().contains(query) ||
        t.effectiveGenre.toLowerCase().contains(query) ||
        t.telemetry.displayCodec.toLowerCase().contains(query);
  }).toList();

  switch (state.sortOrder) {
    case SongSortOrder.titleAsc:
      list.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      break;
    case SongSortOrder.recentAdded:
      list.sort((a, b) => b.addedAtMs.compareTo(a.addedAtMs));
      break;
    case SongSortOrder.highestResolution:
      list.sort((a, b) {
        final rateCmp = b.telemetry.sampleRateHz
            .compareTo(a.telemetry.sampleRateHz);
        if (rateCmp != 0) return rateCmp;
        return b.telemetry.bitDepth.compareTo(a.telemetry.bitDepth);
      });
      break;
    case SongSortOrder.durationDesc:
      list.sort((a, b) => b.durationMs.compareTo(a.durationMs));
      break;
  }

  return list;
});

/// 5. YEAR
final yearsProvider = Provider<List<YearGroup>>((ref) {
  final tracks = ref.watch(visibleTracksProvider);
  final grouped = <int?, List<AudioTrack>>{};
  for (final t in tracks) {
    grouped.putIfAbsent(t.year, () => []).add(t);
  }

  final groups = grouped.entries.map((entry) {
    final yearTracks = List<AudioTrack>.from(entry.value)
      ..sort(_compareAlbumTrackOrder);
    return YearGroup(year: entry.key, tracks: yearTracks);
  }).toList()
    ..sort((a, b) {
      if (a.year == null && b.year == null) return 0;
      if (a.year == null) return 1;
      if (b.year == null) return -1;
      return b.year!.compareTo(a.year!); // Newest years first
    });

  return groups;
});

/// 6. GENRE
final genresProvider = Provider<List<GenreGroup>>((ref) {
  final tracks = ref.watch(visibleTracksProvider);
  final grouped = <String, List<AudioTrack>>{};
  for (final t in tracks) {
    for (final g in t.splitGenres) {
      grouped.putIfAbsent(g, () => []).add(t);
    }
  }

  final groups = grouped.entries.map((entry) {
    final genreTracks = List<AudioTrack>.from(entry.value)
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return GenreGroup(name: entry.key, tracks: genreTracks);
  }).toList()
    ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  return groups;
});

int _compareAlbumTrackOrder(AudioTrack a, AudioTrack b) {
  final albumCmp =
      a.effectiveAlbum.toLowerCase().compareTo(b.effectiveAlbum.toLowerCase());
  if (albumCmp != 0) return albumCmp;
  final discCmp = a.discNumber.compareTo(b.discNumber);
  if (discCmp != 0) return discCmp;
  final trackCmp = a.trackNumber.compareTo(b.trackNumber);
  if (trackCmp != 0) return trackCmp;
  return a.title.toLowerCase().compareTo(b.title.toLowerCase());
}
