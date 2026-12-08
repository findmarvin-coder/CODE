import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/library_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/artwork_box.dart';
import '../collection_tracks_screen.dart';

class AlbumArtistTab extends ConsumerWidget {
  const AlbumArtistTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final artists = ref.watch(albumArtistsProvider);

    if (artists.isEmpty) {
      return Center(
        child: Text(
          'No album artists found.',
          style: TextStyle(color: c.textSecondary),
        ),
      );
    }

    return ListView.builder(
      itemCount: artists.length,
      itemBuilder: (context, index) {
        final artist = artists[index];
        final subtitle =
            '${artist.albumCount} ${artist.albumCount == 1 ? 'album' : 'albums'} · ${artist.tracks.length} ${artist.tracks.length == 1 ? 'song' : 'songs'}';

        return InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CollectionTracksScreen(
                  title: artist.name,
                  subtitle: subtitle,
                  tracks: artist.tracks,
                  coverPath: artist.coverPath,
                ),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border, width: 1)),
            ),
            child: Row(
              children: [
                ArtworkBox(
                  coverPath: artist.coverPath,
                  size: 44,
                  borderRadius: 22,
                  iconSize: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        artist.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
