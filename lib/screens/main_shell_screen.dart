import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/library_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/mini_player_bar.dart';
import 'equalizer_screen.dart';
import 'settings_screen.dart';
import 'tabs/album_artist_tab.dart';
import 'tabs/album_tab.dart';
import 'tabs/genre_tab.dart';
import 'tabs/home_tab.dart';
import 'tabs/songs_tab.dart';
import 'tabs/year_tab.dart';

/// Clean Poweramp-style 4-icon bottom navigation shell:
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
      2 => const _SearchPage(),
      _ => const SettingsScreen(embedded: true),
    };

    return Scaffold(
      body: Column(
        children: [
          Expanded(child: body),
          if (_navIndex != 1) const MiniPlayerBar(),
          Container(
            decoration: BoxDecoration(
              color: c.chassis,
              border: Border(top: BorderSide(color: c.border, width: 1)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 54,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _NavIcon(
                      icon: Icons.grid_view_rounded,
                      tooltip: 'Library',
                      active: _navIndex == 0,
                      onTap: () => setState(() => _navIndex = 0),
                    ),
                    _NavIcon(
                      icon: Icons.tune_rounded,
                      tooltip: 'Equalizer',
                      active: _navIndex == 1,
                      onTap: () => setState(() => _navIndex = 1),
                    ),
                    _NavIcon(
                      icon: Icons.search_rounded,
                      tooltip: 'Search',
                      active: _navIndex == 2,
                      onTap: () => setState(() => _navIndex = 2),
                    ),
                    _NavIcon(
                      icon: Icons.menu_rounded,
                      tooltip: 'Settings',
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

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(
        icon,
        size: 22,
        color: active ? c.textPrimary : c.textMuted,
      ),
    );
  }
}

/// Poweramp-style flat 6-category Library screen:
/// Home, Album Artist, Album, Songs, Year, Genre.
class _PowerampLibraryIndex extends ConsumerWidget {
  const _PowerampLibraryIndex();

  void _openCategory(BuildContext context, String title, Widget child) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Column(
            children: [
              Expanded(child: child),
              const MiniPlayerBar(),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final lib = ref.watch(libraryProvider);
    final visibleCount = ref.watch(visibleTracksProvider).length;
    final artistCount = ref.watch(albumArtistsProvider).length;
    final albumCount = ref.watch(albumsProvider).length;
    final yearCount = ref.watch(yearsProvider).length;
    final genreCount = ref.watch(genresProvider).length;

    final categories = [
      (
        icon: Icons.home_outlined,
        title: 'Home',
        trailing: lib.isScanning ? 'Scanning...' : '',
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
        trailing: '$visibleCount',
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
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border, width: 1)),
            ),
            child: Row(
              children: [
                Text(
                  'Music Library',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: lib.isScanning
                      ? null
                      : () => ref
                          .read(libraryProvider.notifier)
                          .scanLocalLibrary(),
                  child: Text(
                    lib.isScanning ? 'Scanning...' : 'Rescan',
                    style: TextStyle(color: c.textSecondary, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          if (lib.isScanning && lib.scanProgress != null)
            LinearProgressIndicator(
              value: lib.scanProgress!.ratio,
              minHeight: 2,
            ),
          Expanded(
            child: ListView.builder(
              itemCount: categories.length,
              itemBuilder: (context, i) {
                final item = categories[i];
                return InkWell(
                  onTap: () => _openCategory(context, item.title, item.page),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: c.border, width: 1),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon, size: 21, color: c.textSecondary),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w500,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        if (item.trailing.isNotEmpty)
                          Text(
                            item.trailing,
                            style: AppTheme.mono(
                              color: c.textMuted,
                              size: 12.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchPage extends StatelessWidget {
  const _SearchPage();

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      bottom: false,
      child: SongsTab(),
    );
  }
}
