import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audio_track.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import 'artwork_box.dart';

String formatDuration(Duration d) {
  final totalSeconds = d.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(hours > 0 ? 2 : 1, '0');
  final ss = seconds.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
}

/// Clean, dense Poweramp-style song row.
class TrackListTile extends ConsumerWidget {
  const TrackListTile({
    super.key,
    required this.track,
    required this.onTap,
    this.isActive = false,
    this.showTrackNumber = false,
    this.trailing,
  });

  final AudioTrack track;
  final VoidCallback onTap;
  final bool isActive;
  final bool showTrackNumber;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final showFormat = ref.watch(showFormatInLibraryProvider);
    final subtitle = showFormat
        ? '${track.artist} · ${track.telemetry.displayCodec} ${track.telemetry.bitDepth}bit/${track.telemetry.formattedSampleRate}'
        : track.artist;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.border, width: 1)),
        ),
        child: Row(
          children: [
            if (showTrackNumber && track.trackNumber > 0) ...[
              SizedBox(
                width: 26,
                child: Text(
                  track.trackNumber.toString(),
                  textAlign: TextAlign.center,
                  style: AppTheme.mono(
                    color: isActive ? c.textPrimary : c.textMuted,
                    size: 12,
                    weight: isActive ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ] else ...[
              ArtworkBox(
                coverPath: track.coverPath,
                size: 44,
                borderRadius: 6,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (trailing != null)
              trailing!
            else
              Text(
                formatDuration(track.duration),
                style: AppTheme.mono(
                  color: c.textMuted,
                  size: 11.5,
                  weight: FontWeight.w400,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
