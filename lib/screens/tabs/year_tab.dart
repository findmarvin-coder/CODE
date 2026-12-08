import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/library_provider.dart';
import '../../theme/app_theme.dart';
import '../collection_tracks_screen.dart';

class YearTab extends ConsumerWidget {
  const YearTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final years = ref.watch(yearsProvider);

    if (years.isEmpty) {
      return Center(
        child: Text(
          'No years found.',
          style: TextStyle(color: c.textSecondary),
        ),
      );
    }

    return ListView.builder(
      itemCount: years.length,
      itemBuilder: (context, index) {
        final group = years[index];
        final subtitle =
            '${group.tracks.length} ${group.tracks.length == 1 ? 'song' : 'songs'}';

        return InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => CollectionTracksScreen(
                  title: group.label,
                  subtitle: subtitle,
                  tracks: group.tracks,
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
                    group.label,
                    style: AppTheme.mono(
                      color: c.textPrimary,
                      size: 15,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  subtitle,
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
