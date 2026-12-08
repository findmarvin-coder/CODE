import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audio_track.dart';
import '../providers/app_providers.dart';
import '../providers/library_provider.dart';
import '../providers/playback_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/track_list_tile.dart';

class CollectionTracksScreen extends ConsumerWidget {
  const CollectionTracksScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tracks,
    this.coverPath,
    this.showTrackNumbers = false,
    this.albumNameForCover,
    this.albumArtistForCover,
  });

  final String title;
  final String subtitle;
  final List<AudioTrack> tracks;
  final String? coverPath;
  final bool showTrackNumbers;
  final String? albumNameForCover;
  final String? albumArtistForCover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final current = ref.watch(currentTrackProvider).valueOrNull;
    final handler = ref.watch(audioHandlerProvider);

    // Resolve live tracks from libraryProvider so updated covers appear immediately
    final allTracks = ref.watch(libraryProvider).tracks;
    final byId = {for (final t in allTracks) t.id: t};
    final liveTracks = tracks.map((t) => byId[t.id] ?? t).toList();

    final isAlbumView =
        albumNameForCover != null && albumArtistForCover != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (isAlbumView)
            IconButton(
              tooltip: 'Set Album Picture',
              onPressed: () => ref
                  .read(libraryProvider.notifier)
                  .pickCustomCoverForAlbum(
                    album: albumNameForCover!,
                    albumArtist: albumArtistForCover!,
                  ),
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 21),
            ),
          IconButton(
            tooltip: 'Shuffle',
            onPressed: liveTracks.isEmpty
                ? null
                : () {
                    final shuffled = List<AudioTrack>.from(liveTracks)
                      ..shuffle();
                    handler.playQueue(shuffled);
                  },
            icon: const Icon(Icons.shuffle_rounded, size: 20),
          ),
          IconButton(
            tooltip: 'Play All',
            onPressed:
                liveTracks.isEmpty ? null : () => handler.playQueue(liveTracks),
            icon: const Icon(Icons.play_arrow_rounded, size: 24),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border, width: 1)),
            ),
            child: Text(
              subtitle,
              style: TextStyle(fontSize: 12.5, color: c.textSecondary),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: liveTracks.length,
              itemBuilder: (context, index) {
                final track = liveTracks[index];
                return TrackListTile(
                  track: track,
                  isActive: current?.id == track.id,
                  showTrackNumber: showTrackNumbers,
                  onTap: () =>
                      handler.playQueue(liveTracks, initialIndex: index),
                );
              },
            ),
          ),
          const MiniPlayerBar(),
        ],
      ),
    );
  }
}
