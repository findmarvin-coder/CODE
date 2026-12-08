import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/app_providers.dart';
import '../../providers/library_provider.dart';
import '../../providers/playback_providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/track_list_tile.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final lib = ref.watch(libraryProvider);
    final recentPlayed = ref.watch(recentlyPlayedTracksProvider);
    final recentAdded = ref.watch(recentlyAddedTracksProvider);
    final current = ref.watch(currentTrackProvider).valueOrNull;
    final handler = ref.watch(audioHandlerProvider);

    return RefreshIndicator(
      onRefresh: () => ref.read(libraryProvider.notifier).scanLocalLibrary(),
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: lib.isScanning
                        ? null
                        : () => ref
                            .read(libraryProvider.notifier)
                            .scanLocalLibrary(),
                    child: Text(lib.isScanning ? 'Scanning...' : 'Scan Storage'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: lib.isScanning
                        ? null
                        : () => ref
                            .read(libraryProvider.notifier)
                            .pickAndImportFiles(),
                    child: const Text('Pick Files'),
                  ),
                ),
              ],
            ),
          ),
          if (lib.isScanning && lib.scanProgress != null) ...[
            LinearProgressIndicator(value: lib.scanProgress!.ratio, minHeight: 2),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: Text(
                '${lib.scanProgress!.scanned}/${lib.scanProgress!.total} · ${lib.scanProgress!.currentFile}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.mono(color: c.textMuted, size: 11),
              ),
            ),
          ],
          if (lib.permissionDenied)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Audio permission required to scan local storage.',
                      style: TextStyle(fontSize: 12.5, color: c.clipRed),
                    ),
                  ),
                  if (lib.permanentlyDenied)
                    TextButton(
                      onPressed: () => ref
                          .read(permissionServiceProvider)
                          .openSystemSettings(),
                      child: const Text('Settings'),
                    ),
                ],
              ),
            ),
          const Divider(),

          if (recentPlayed.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text(
                'RECENTLY PLAYED',
                style: AppTheme.mono(color: c.textMuted, size: 11),
              ),
            ),
            ...List.generate(recentPlayed.take(6).length, (i) {
              final track = recentPlayed[i];
              return TrackListTile(
                track: track,
                isActive: current?.id == track.id,
                onTap: () => handler.playQueue(recentPlayed, initialIndex: i),
              );
            }),
          ],

          if (recentAdded.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text(
                'RECENTLY ADDED',
                style: AppTheme.mono(color: c.textMuted, size: 11),
              ),
            ),
            ...List.generate(recentAdded.take(10).length, (i) {
              final track = recentAdded[i];
              return TrackListTile(
                track: track,
                isActive: current?.id == track.id,
                onTap: () => handler.playQueue(recentAdded, initialIndex: i),
              );
            }),
          ] else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
              child: Text(
                'No audio files yet.\nTap Scan Storage or Pick Files to add FLAC, ALAC, WAV, AIFF, APE, DSD, MP3, M4A, or OGG.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}
