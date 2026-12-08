import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../providers/playback_providers.dart';
import '../screens/player_deck_screen.dart';
import '../theme/app_theme.dart';
import 'artwork_box.dart';

/// Floating Nocturne mini-player card shown above the navigation dock.
class MiniPlayerBar extends ConsumerWidget {
  const MiniPlayerBar({super.key, this.onTapOverride});

  final VoidCallback? onTapOverride;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(currentTrackProvider).valueOrNull;
    if (track == null) return const SizedBox.shrink();

    final c = context.studio;
    final isPlaying = ref.watch(isPlayingProvider).valueOrNull ?? false;
    final pos = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final dur = ref.watch(durationProvider).valueOrNull ?? track.duration;
    final handler = ref.watch(audioHandlerProvider);

    final progress = dur.inMilliseconds > 0
        ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      child: Material(
        color: c.surfaceElevated,
        borderRadius: Nocturne.editorial(22, 4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTapOverride ??
              () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PlayerDeckScreen()),
                  ),
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: c.accent, width: 2)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 9, 6, 7),
                  child: Row(
                    children: [
                      ArtworkBox(
                        coverPath: track.coverPath,
                        size: 42,
                        radius: Nocturne.editorial(12, 3),
                        iconSize: 18,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.serif(
                                color: c.textPrimary,
                                size: 15.5,
                                italic: true,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.serif(
                                color: c.textSecondary,
                                size: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Tooltip(
                          message: isPlaying ? 'Pause' : 'Play',
                          child: Material(
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: Ink(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                gradient: Nocturne.playGradient,
                              ),
                              child: InkWell(
                                onTap: () =>
                                    isPlaying ? handler.pause() : handler.play(),
                                child: Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Nocturne.onCoral,
                                  size: 23,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 2,
                  backgroundColor: c.waveformUnplayed,
                  valueColor: AlwaysStoppedAnimation(c.accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
