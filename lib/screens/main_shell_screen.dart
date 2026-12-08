import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../providers/library_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/artwork_box.dart';
import '../widgets/editorial_header.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/nocturne_cards.dart';
import 'collection_tracks_screen.dart';
import 'discover_screen.dart';
import 'equalizer_screen.dart';
import 'settings_screen.dart';
import 'tabs/album_artist_tab.dart';
import 'tabs/album_tab.dart';
import 'tabs/genre_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/songs_tab.dart';
import 'tabs/year_tab.dart';

/// Nocturne Editorial shell with a floating 4-destination navigation dock:
/// 1) Library (6 categories: Home, Album Artist, Album, Songs, Year, Genre)
/// 2) Equalizer (Create / Select / Delete custom 10-band EQs)
/// 3) Search (instant flat search)
/// 4) Settings (Appearance Light/Dark, Music Folders)
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;

    ref.listen<LibraryState>(libraryProvider, (prev, next) {
      final msg = next.statusMessage;
      if (msg != null && msg != prev?.statusMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
        );
      }
    });

    final Widget body = switch (_navIndex) {
      0 => const _PowerampLibraryIndex(),
      1 => const EqualizerScreen(embedded: true),
      2 => const DiscoverScreen(),
      _ => const SettingsScreen(embedded: true),
    };

    return Scaffold(
      body: Column(
        children: [
          Expanded(child: body),
          if (_navIndex != 1) const MiniPlayerBar(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
              child: Container(
                height: 66,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: c.surfaceElevated.withOpacity(0.94),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: c.border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x61000000),
                      blurRadius: 30,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _NavItem(
                      icon: Icons.album_outlined,
                      activeIcon: Icons.album_rounded,
                      label: 'Library',
                      active: _navIndex == 0,
                      onTap: () => setState(() => _navIndex = 0),
                    ),
                    _NavItem(
                      icon: Icons.tune_rounded,
                      activeIcon: Icons.tune_rounded,
                      label: 'Equalizer',
                      active: _navIndex == 1,
                      onTap: () => setState(() => _navIndex = 1),
                    ),
                    _NavItem(
                      icon: Icons.search_rounded,
                      activeIcon: Icons.manage_search_rounded,
                      label: 'Search',
                      active: _navIndex == 2,
                      onTap: () => setState(() => _navIndex = 2),
                    ),
                    _NavItem(
                      icon: Icons.settings_outlined,
                      activeIcon: Icons.settings_rounded,
                      label: 'Settings',
                      active: _navIndex == 3,
                      onTap: () => setState(() => _navIndex = 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final color = active ? c.accent : c.textMuted;
    return Expanded(
      child: Semantics(
        selected: active,
        button: true,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: active ? 52 : 36,
                height: 28,
                decoration: BoxDecoration(
                  color: active ? c.accent.withOpacity(0.13) : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(active ? activeIcon : icon, size: 21, color: color),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                style: AppTheme.mono(
                  color: color,
                  size: 9.5,
                  weight: active ? FontWeight.w700 : FontWeight.w400,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nocturne Editorial Library home: featured collection, category cards
/// (Home, Album Artist, Album, Songs, Year, Genre) and a song import card.
enum _LibraryFilter { all, albums, artists, songs }

class _PowerampLibraryIndex extends ConsumerStatefulWidget {
  const _PowerampLibraryIndex();

  @override
  ConsumerState<_PowerampLibraryIndex> createState() =>
      _PowerampLibraryIndexState();
}

class _PowerampLibraryIndexState extends ConsumerState<_PowerampLibraryIndex> {
  _LibraryFilter _filter = _LibraryFilter.all;

  void _openAlbum(BuildContext context, AlbumGroup album) {
    final meta = [
      album.albumArtist,
      if (album.year != null) '${album.year}',
    ].join(' · ');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CollectionTracksScreen(
          title: album.name,
          subtitle: '$meta · ${album.tracks.length} tracks',
          tracks: album.tracks,
          coverPath: album.coverPath,
          showTrackNumbers: true,
          albumNameForCover: album.name,
          albumArtistForCover: album.albumArtist,
        ),
      ),
    );
  }

  void _openArtist(BuildContext context, AlbumArtistGroup artist) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CollectionTracksScreen(
          title: artist.name,
          subtitle: '${artist.albumCount} albums · ${artist.tracks.length} tracks',
          tracks: artist.tracks,
          coverPath: artist.coverPath,
        ),
      ),
    );
  }

  void _openCategory(BuildContext context, String title, Widget child) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Column(
            children: [
              Expanded(child: child),
              const SafeArea(top: false, child: MiniPlayerBar()),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final lib = ref.watch(libraryProvider);
    final visible = ref.watch(visibleTracksProvider);
    final artists = ref.watch(albumArtistsProvider);
    final albums = ref.watch(albumsProvider);
    final artistCount = artists.length;
    final albumCount = albums.length;
    final yearCount = ref.watch(yearsProvider).length;
    final genreCount = ref.watch(genresProvider).length;
    final handler = ref.watch(audioHandlerProvider);

    final categories = [
      (
        icon: Icons.home_outlined,
        title: 'Home',
        trailing: lib.isScanning ? 'Scanning' : 'Recent',
        page: const HomeTab(),
      ),
      (
        icon: Icons.person_outline_rounded,
        title: 'Album Artist',
        trailing: '$artistCount',
        page: const AlbumArtistTab(),
      ),
      (
        icon: Icons.album_outlined,
        title: 'Album',
        trailing: '$albumCount',
        page: const AlbumTab(),
      ),
      (
        icon: Icons.music_note_outlined,
        title: 'Songs',
        trailing: '${visible.length}',
        page: const SongsTab(),
      ),
      (
        icon: Icons.calendar_today_outlined,
        title: 'Year',
        trailing: '$yearCount',
        page: const YearTab(),
      ),
      (
        icon: Icons.subject_rounded,
        title: 'Genre',
        trailing: '$genreCount',
        page: const GenreTab(),
      ),
    ];

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: EditorialHeader(
              eyebrow: 'Your collection',
              title: 'Library',
              trailing: OutlinedButton.icon(
                onPressed: lib.isScanning
                    ? null
                    : () => ref.read(libraryProvider.notifier).scanLocalLibrary(),
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 16,
                  color: lib.isScanning ? c.textMuted : c.accent,
                ),
                label: Text(
                  lib.isScanning ? 'Scanning…' : 'Rescan',
                  style: AppTheme.mono(color: c.textSecondary, size: 11),
                ),
              ),
            ),
          ),
          if (lib.isScanning && lib.scanProgress != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: lib.scanProgress!.ratio,
                    minHeight: 3,
                  ),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: _FilterChips(
              selected: _filter,
              onSelected: (f) => setState(() => _filter = f),
            ),
          ),
          if (_filter == _LibraryFilter.all) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
                child: _FeaturedCollectionCard(
                  coverPaths: visible.take(4).map((t) => t.coverPath).toList(),
                  trackCount: visible.length,
                  albumCount: albumCount,
                  onOpen: () => _openCategory(context, 'Songs', const SongsTab()),
                  onPlay: visible.isEmpty
                      ? null
                      : () => handler.playQueue(visible, initialIndex: 0),
                ),
              ),
            ),
            if (albums.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 24, 10, 6),
                sliver: SliverToBoxAdapter(
                  child: SectionTitle(
                    title: 'Saved albums',
                    action: 'View all',
                    onAction: () =>
                        setState(() => _filter = _LibraryFilter.albums),
                  ),
                ),
              ),
              _albumGrid(context, albums.take(4).toList()),
            ],
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 12),
                child: Text(
                  'Browse',
                  style: AppTheme.serif(
                    color: c.textPrimary,
                    size: 19,
                    italic: true,
                  ),
                ),
              ),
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
                    final item = categories[i];
                    return MoodCard(
                      index: i,
                      icon: item.icon,
                      title: item.title,
                      trailing: item.trailing,
                      onTap: () => _openCategory(context, item.title, item.page),
                    );
                  },
                  childCount: categories.length,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                child: _ImportSongsCard(
                  onTap: () =>
                      ref.read(libraryProvider.notifier).pickAndImportFiles(),
                ),
              ),
            ),
          ],
          if (_filter == _LibraryFilter.albums)
            albums.isEmpty
                ? const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _QuietState(label: 'No albums yet'),
                  )
                : _albumGrid(context, albums, topPadding: 8),
          if (_filter == _LibraryFilter.artists)
            artists.isEmpty
                ? const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _QuietState(label: 'No artists yet'),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) {
                          final a = artists[i];
                          return ArtistRow(
                            name: a.name,
                            detail:
                                '${a.albumCount} ALBUMS · ${a.tracks.length} TRACKS',
                            coverPath: a.coverPath,
                            onTap: () => _openArtist(context, a),
                          );
                        },
                        childCount: artists.length,
                      ),
                    ),
                  ),
          if (_filter == _LibraryFilter.songs)
            const SliverFillRemaining(child: SongsTab()),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }

  Widget _albumGrid(
    BuildContext context,
    List<AlbumGroup> albums, {
    double topPadding = 0,
  }) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(18, topPadding, 18, 0),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 18,
          crossAxisSpacing: 14,
          childAspectRatio: 0.76,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final album = albums[i];
            return AlbumCoverCard(
              index: i,
              title: album.name,
              subtitle: album.albumArtist,
              coverPath: album.coverPath,
              onTap: () => _openAlbum(context, album),
            );
          },
          childCount: albums.length,
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});

  final _LibraryFilter selected;
  final ValueChanged<_LibraryFilter> onSelected;

  static const _labels = {
    _LibraryFilter.all: 'All',
    _LibraryFilter.albums: 'Albums',
    _LibraryFilter.artists: 'Artists',
    _LibraryFilter.songs: 'Songs',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
        children: [
          for (final f in _LibraryFilter.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(_labels[f]!),
                selected: f == selected,
                onSelected: (_) => onSelected(f),
                labelStyle: AppTheme.serif(
                  color: f == selected ? c.accent : c.textSecondary,
                  size: 14,
                  weight: f == selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuietState extends StatelessWidget {
  const _QuietState({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return Center(
      child: Text(
        label,
        style: AppTheme.serif(color: c.textMuted, size: 18, italic: true),
      ),
    );
  }
}

class _FeaturedCollectionCard extends StatelessWidget {
  const _FeaturedCollectionCard({
    required this.coverPaths,
    required this.trackCount,
    required this.albumCount,
    required this.onOpen,
    required this.onPlay,
  });

  final List<String?> coverPaths;
  final int trackCount;
  final int albumCount;
  final VoidCallback onOpen;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final radius = Nocturne.editorial(28, 4);
    return Material(
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: c.border),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Nocturne.coralDeep.withOpacity(0.24),
              Nocturne.plum.withOpacity(0.22),
            ],
          ),
        ),
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Transform.rotate(
                  angle: -0.05,
                  child: Container(
                    width: 92,
                    height: 92,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Nocturne.ink.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: GridView.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      children: List.generate(4, (i) {
                        return ArtworkBox(
                          coverPath: i < coverPaths.length ? coverPaths[i] : null,
                          size: 39,
                          borderRadius: 8,
                          showBorder: false,
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AUTO COLLECTION',
                          style: AppTheme.eyebrow(c.accent, size: 9)),
                      const SizedBox(height: 6),
                      Text(
                        'Every frequency',
                        style: AppTheme.serif(
                          color: c.textPrimary,
                          size: 19,
                          italic: true,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '$trackCount tracks · $albumCount albums',
                        style: AppTheme.mono(color: c.textMuted, size: 10.5),
                      ),
                    ],
                  ),
                ),
                PlayDisc(onTap: onPlay, size: 44),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImportSongsCard extends StatelessWidget {
  const _ImportSongsCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final radius = BorderRadius.circular(20);
    return Material(
      color: c.accent.withOpacity(0.04),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: c.accent.withOpacity(0.24)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: c.accent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Import songs',
                      style: AppTheme.serif(
                        color: c.textPrimary,
                        size: 16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Embedded album art is read with FFprobe',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.serif(color: c.textMuted, size: 12.5),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
