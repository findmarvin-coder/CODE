import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/app_providers.dart';
import '../../providers/library_provider.dart';
import '../../providers/playback_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/track_list_tile.dart';

class SongsTab extends ConsumerWidget {
  const SongsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final lib = ref.watch(libraryProvider);
    final songs = ref.watch(filteredSongsProvider);
    final current = ref.watch(currentTrackProvider).valueOrNull;
    final handler = ref.watch(audioHandlerProvider);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.border, width: 1)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (q) =>
                      ref.read(libraryProvider.notifier).setSearchQuery(q),
                  decoration: InputDecoration(
                    hintText: 'Search songs, artists, albums, codecs...',
                    prefixIcon:
                        Icon(Icons.search_rounded, size: 19, color: c.textMuted),
                    isDense: true,
                  ),
                ),
              ),
              PopupMenuButton<SongSortOrder>(
                tooltip: 'Sort',
                icon: Icon(Icons.sort_rounded, size: 20, color: c.textSecondary),
                initialValue: lib.sortOrder,
                onSelected: (order) =>
                    ref.read(libraryProvider.notifier).setSortOrder(order),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: SongSortOrder.titleAsc,
                    child: Text('Title (A–Z)'),
                  ),
                  PopupMenuItem(
                    value: SongSortOrder.highestResolution,
                    child: Text('Sample Rate / Bit Depth'),
                  ),
                  PopupMenuItem(
                    value: SongSortOrder.recentAdded,
                    child: Text('Date Added'),
                  ),
                  PopupMenuItem(
                    value: SongSortOrder.durationDesc,
                    child: Text('Duration'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: songs.isEmpty
              ? Center(
                  child: Text(
                    lib.tracks.isEmpty
                        ? 'No songs found.'
                        : 'No results for "${lib.searchQuery}".',
                    style: TextStyle(color: c.textSecondary),
                  ),
                )
              : ListView.builder(
                  itemCount: songs.length,
                  itemBuilder: (context, index) {
                    final track = songs[index];
                    return TrackListTile(
                      track: track,
                      isActive: current?.id == track.id,
                      onTap: () => handler.playQueue(songs, initialIndex: index),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
