import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/library_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/artwork_box.dart';
import '../collection_tracks_screen.dart';

class AlbumTab extends ConsumerWidget {
  const AlbumTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final albums = ref.watch(albumsProvider);

    if (albums.isEmpty) {
      return Center(
        child: Text(
          'No albums found.',
          style: TextStyle(color: c.textSecondary),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(14),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 16,
        childAspectRatio: 0.78,
      ),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final album = albums[index];
        final meta = [
          album.albumArtist,
          if (album.year != null) '${album.year}',
        ].join(' · ');

        return GestureDetector(
          onTap: () {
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
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (_, box) => ArtworkBox(
                    coverPath: album.coverPath,
                    size: box.maxWidth,
                    borderRadius: 8,
                    iconSize: 36,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                album.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: c.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }
}
