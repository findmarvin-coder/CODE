import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/library_provider.dart';
import '../../theme/app_theme.dart';
import '../collection_tracks_screen.dart';

class GenreTab extends ConsumerWidget {
  const GenreTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final genres = ref.watch(genresProvider);

    if (genres.isEmpty) {
      return Center(
        child: Text(
          'No genres found.',
          style: TextStyle(color: c.textSecondary),
        ),
      );
    }

    return ListView.builder(
      itemCount: genres.length,
      itemBuilder: (context, index) {
        final genre = genres[index];
        final subtitle =
            '${genre.tracks.length} ${genre.tracks.length == 1 ? 'song' : 'songs'}';

        return InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CollectionTracksScreen(
                  title: genre.name,
                  subtitle: subtitle,
                  tracks: genre.tracks,
                ),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    genre.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${genre.tracks.length}',
                  style: AppTheme.mono(color: c.textMuted, size: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
