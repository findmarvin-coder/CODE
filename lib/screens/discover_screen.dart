import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audio_track.dart';
import '../providers/app_providers.dart';
import '../providers/library_provider.dart';
import '../providers/playback_providers.dart';
import '../services/audiophile_audio_handler.dart';
import '../theme/app_theme.dart';
import '../widgets/artwork_box.dart';
import '../widgets/editorial_header.dart';
import '../widgets/nocturne_cards.dart';
import '../widgets/track_list_tile.dart';
import 'collection_tracks_screen.dart';

/// Nocturne "Discover" search: mood cards (top genres) and trending songs
/// when idle, live results with play discs while typing.
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  late final TextEditingController _query = TextEditingController(
    text: ref.read(libraryProvider).searchQuery,
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    ref.read(libraryProvider.notifier).setSearchQuery(value);
  }

  void _clear() {
    _query.clear();
    _setQuery('');
    setState(() {});
  }

  void _openCollection(String title, List<AudioTrack> tracks) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CollectionTracksScreen(
          title: title,
          subtitle: '${tracks.length} tracks',
          tracks: tracks,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final lib = ref.watch(libraryProvider);
    final query = lib.searchQuery.trim();
    final handler = ref.watch(audioHandlerProvider);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          const SliverToBoxAdapter(
            child: EditorialHeader(
              eyebrow: 'Find your frequency',
              title: 'Discover',
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 10, 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _query,
                      onChanged: (v) {
                        _setQuery(v);
                        setState(() {});
                      },
                      textInputAction: TextInputAction.search,
                      style: AppTheme.serif(color: c.textPrimary, size: 16),
                      decoration: InputDecoration(
                        hintText: 'Artists, tracks, albums, codecs',
                        prefixIcon: Icon(Icons.search_rounded, color: c.accent),
                        suffixIcon: _query.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: _clear,
                                icon: Icon(Icons.close_rounded,
                                    size: 19, color: c.textMuted),
                              ),
                      ),
                    ),
                  ),
                  PopupMenuButton<SongSortOrder>(
                    tooltip: 'Sort',
                    icon: Icon(Icons.sort_rounded, color: c.textSecondary),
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
          ),
          if (query.isEmpty)
            ..._idleSlivers(context, lib)
          else
            ..._resultSlivers(context, query, handler),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  List<Widget> _idleSlivers(BuildContext context, LibraryState lib) {
    final genres = List<GenreGroup>.from(ref.watch(genresProvider))
      ..sort((a, b) => b.tracks.length.compareTo(a.tracks.length));
    final played = ref.watch(recentlyPlayedTracksProvider);
    final trending = (played.isNotEmpty
            ? played
            : ref.watch(recentlyAddedTracksProvider))
        .take(10)
        .toList();
    final handler = ref.watch(audioHandlerProvider);

    if (lib.tracks.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _EmptyState(
            title: 'Your library is quiet',
            message: 'Import songs to start discovering.',
            actionLabel: 'Import songs',
            onAction: () =>
                ref.read(libraryProvider.notifier).pickAndImportFiles(),
          ),
        ),
      ];
    }

    return [
      if (genres.isNotEmpty) ...[
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(22, 22, 12, 8),
          sliver: SliverToBoxAdapter(child: SectionTitle(title: 'Browse by mood')),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.42,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, i) {
                final g = genres[i];
                return MoodCard(
                  index: i,
                  icon: Icons.graphic_eq_rounded,
                  title: g.name,
                  trailing: '${g.tracks.length} tracks',
                  onTap: () => _openCollection(g.name, g.tracks),
                );
              },
              childCount: genres.length < 4 ? genres.length : 4,
            ),
          ),
        ),
      ],
      if (trending.isNotEmpty) ...[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 22, 12, 8),
          sliver: SliverToBoxAdapter(
            child: SectionTitle(
              title: played.isNotEmpty ? 'Trending now' : 'Fresh arrivals',
              action: 'Play all',
              onAction: () => handler.playQueue(trending, initialIndex: 0),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 176,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: trending.length,
              separatorBuilder: (_, __) => const SizedBox(width: 13),
              itemBuilder: (context, i) {
                final t = trending[i];
                return SizedBox(
                  width: 120,
                  child: InkWell(
                    borderRadius: Nocturne.editorial(18, 4),
                    onTap: () => handler.playQueue(trending, initialIndex: i),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ArtworkBox(
                          coverPath: t.coverPath,
                          size: 120,
                          radius: Nocturne.editorial(18, 4),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.serif(
                            color: context.studio.textPrimary,
                            size: 14,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          t.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.serif(
                            color: context.studio.textMuted,
                            size: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    ];
  }

  List<Widget> _resultSlivers(
    BuildContext context,
    String query,
    AudiophileAudioHandler handler,
  ) {
    final c = context.studio;
    final songs = ref.watch(filteredSongsProvider);
    final current = ref.watch(currentTrackProvider).valueOrNull;

    if (songs.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _EmptyState(
            title: 'No signals found',
            message: 'Nothing matches “$query”. Try a different artist, album or codec.',
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              const Expanded(child: SectionTitle(title: 'Top results')),
              Text(
                '${songs.length} FOUND',
                style: AppTheme.eyebrow(c.textMuted, size: 9.5),
              ),
            ],
          ),
        ),
      ),
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final t = songs[i];
            return TrackListTile(
              track: t,
              isActive: current?.id == t.id,
              onTap: () => handler.playQueue(songs, initialIndex: i),
              trailing: PlayDisc(
                size: 34,
                onTap: () => handler.playQueue(songs, initialIndex: i),
              ),
            );
          },
          childCount: songs.length,
        ),
      ),
    ];
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.accent.withOpacity(0.25)),
            ),
            padding: const EdgeInsets.all(6),
            child: ClipOval(
              child: CustomPaint(painter: NocturneFallbackArtPainter()),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTheme.serif(color: c.textPrimary, size: 22, italic: true),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTheme.serif(color: c.textMuted, size: 14, height: 1.35),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
