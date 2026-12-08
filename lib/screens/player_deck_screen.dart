import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audio_track.dart';
import '../providers/app_providers.dart';
import '../providers/library_provider.dart';
import '../providers/playback_providers.dart';
import '../services/audiophile_audio_handler.dart';
import '../theme/app_theme.dart';
import '../widgets/ab_loop_controls.dart';
import '../widgets/artwork_box.dart';
import '../widgets/codec_telemetry_badge.dart';
import '../widgets/track_list_tile.dart';
import '../widgets/vinyl_artwork.dart';
import '../widgets/waveform_scrubber.dart';
import 'equalizer_screen.dart';
import 'export_sheet.dart';
import 'queue_screen.dart';

/// Nocturne Editorial Now Playing screen with spinning vinyl artwork.
class PlayerDeckScreen extends ConsumerStatefulWidget {
  const PlayerDeckScreen({super.key});

  @override
  ConsumerState<PlayerDeckScreen> createState() => _PlayerDeckScreenState();
}

class _PlayerDeckScreenState extends ConsumerState<PlayerDeckScreen> {
  bool _showAbBar = false;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final track = ref.watch(currentTrackProvider).valueOrNull;

    if (track == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Now Playing')),
        body: Center(
          child: Text(
            'Select a track to play.',
            style: TextStyle(color: c.textSecondary),
          ),
        ),
      );
    }

    final handler = ref.watch(audioHandlerProvider);
    final isPlaying = ref.watch(isPlayingProvider).valueOrNull ?? false;
    final pos = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final dur = ref.watch(durationProvider).valueOrNull ?? track.duration;
    final shuffle = ref.watch(shuffleEnabledProvider).valueOrNull ?? false;
    final repeat =
        ref.watch(repeatModeProvider).valueOrNull ?? RepeatModeOption.off;
    final abLoop =
        ref.watch(abLoopProvider).valueOrNull ?? handler.abLoopSubject.value;
    final outputDevice =
        ref.watch(outputDeviceProvider).valueOrNull ?? 'Device Speaker';
    final filterStatus =
        ref.watch(activeFilterStatusProvider).valueOrNull ?? 'DIRECT';
    final peaksAsync = ref.watch(waveformPeaksProvider(track));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('NOW PLAYING', style: AppTheme.eyebrow(c.textMuted, size: 9)),
            const SizedBox(height: 3),
            Text(
              track.effectiveAlbum,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.serif(
                color: c.textPrimary,
                size: 14.5,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () => setState(() => _showAbBar = !_showAbBar),
            child: Text(
              'A-B',
              style: AppTheme.mono(
                color: (_showAbBar || abLoop.isActive)
                    ? c.textPrimary
                    : c.textMuted,
                size: 11.5,
                weight: (_showAbBar || abLoop.isActive)
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Export 24-bit FLAC/WAV',
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => ExportSheet(track: track),
            ),
            icon: const Icon(Icons.file_download_outlined, size: 21),
          ),
          IconButton(
            tooltip: 'Queue',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const QueueScreen()),
            ),
            icon: const Icon(Icons.queue_music_rounded, size: 21),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              // Large Clean Album Artwork
              Expanded(
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final shortest = box.maxWidth < box.maxHeight
                          ? box.maxWidth
                          : box.maxHeight;
                      // Shrink with the available space so short screens never overflow.
                      final side = shortest > 330.0 ? 330.0 : shortest;
                      final hasCover = track.coverPath != null &&
                          track.coverPath!.isNotEmpty;
                      return GestureDetector(
                        onTap: () => _showArtworkPickerSheet(context, track),
                        onLongPress: () =>
                            _showArtworkPickerSheet(context, track),
                        child: VinylArtwork(
                          coverPath: track.coverPath,
                          size: side,
                          spinning: isPlaying,
                          badge: hasCover
                              ? null
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: c.chassis.withOpacity(0.78),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: c.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        size: 14,
                                        color: c.accent,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'ADD PICTURE',
                                        style: AppTheme.mono(
                                          color: c.textPrimary,
                                          size: 9.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Track Info + Single Clean Audio Info Line
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.serif(
                        color: c.textPrimary,
                        size: 31,
                        italic: true,
                        letterSpacing: -0.9,
                        height: 1.08,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${track.artist} · ${track.effectiveAlbum}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.serif(
                        color: c.textSecondary,
                        size: 14.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Flexible(
                          child: CodecTelemetryBadge(
                            telemetry: track.telemetry,
                            showFullDetails: true,
                            onTap: () => _showAudioInfoSheet(
                              context: context,
                              telemetry: track.telemetry.fullTelemetry,
                              filterStatus: filterStatus,
                              outputDevice: outputDevice,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const EqualizerScreen()),
                          ),
                          child: Text(
                            filterStatus == 'DIRECT' ? 'EQ' : 'EQ ON',
                            style: AppTheme.mono(
                              color: filterStatus == 'DIRECT'
                                  ? c.textMuted
                                  : c.accent,
                              size: 11,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (_showAbBar || abLoop.isActive) ...[
                const SizedBox(height: 12),
                AbLoopControls(
                  loopState: abLoop,
                  onSetA: () => handler.setLoopPointA(),
                  onSetB: () => handler.setLoopPointB(),
                  onToggle: () => handler.toggleAbLoop(),
                  onClear: () => handler.clearAbLoop(),
                ),
              ],

              const SizedBox(height: 18),

              // Minimal Poweramp Wave Seekbar
              WaveformScrubber(
                peaks: peaksAsync.valueOrNull ?? const [],
                position: pos,
                duration: dur,
                abLoop: abLoop,
                onSeek: (target) => handler.seek(target),
                height: 48,
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatDuration(pos),
                    style: AppTheme.mono(color: c.textMuted, size: 11.5),
                  ),
                  Text(
                    formatDuration(dur),
                    style: AppTheme.mono(color: c.textMuted, size: 11.5),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Clean Monochrome Transport Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Shuffle',
                    onPressed: () => handler.toggleShuffle(),
                    icon: Icon(
                      Icons.shuffle_rounded,
                      size: 20,
                      color: shuffle ? c.accent : c.textMuted,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Previous',
                    onPressed: () => handler.skipToPrevious(),
                    icon: Icon(
                      Icons.skip_previous_rounded,
                      size: 32,
                      color: c.textPrimary,
                    ),
                  ),
                  Tooltip(
                    message: isPlaying ? 'Pause' : 'Play',
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Nocturne.coralDeep.withOpacity(0.34),
                            blurRadius: 30,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Material(
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: Ink(
                          width: 74,
                          height: 74,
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
                              size: 36,
                              color: Nocturne.onCoral,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next',
                    onPressed: () => handler.skipToNext(),
                    icon: Icon(
                      Icons.skip_next_rounded,
                      size: 32,
                      color: c.textPrimary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Repeat',
                    onPressed: () => handler.cycleRepeatMode(),
                    icon: Icon(
                      repeat == RepeatModeOption.one
                          ? Icons.repeat_one_rounded
                          : Icons.repeat_rounded,
                      size: 20,
                      color: repeat != RepeatModeOption.off
                          ? c.accent
                          : c.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _UpNextCard(
                current: track,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const QueueScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showArtworkPickerSheet(BuildContext context, AudioTrack track) {
    final c = context.studio;
    final hasCover = track.coverPath != null && track.coverPath!.isNotEmpty;

    showModalBottomSheet(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.image_outlined, color: c.textPrimary),
              title: Text(hasCover
                  ? 'Change Picture (This Song)'
                  : 'Add Picture (This Song)'),
              onTap: () async {
                Navigator.of(sheetCtx).pop();
                await ref
                    .read(libraryProvider.notifier)
                    .pickCustomCoverForTrack(track);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: c.textPrimary),
              title: Text(hasCover
                  ? 'Change Picture (Whole Album)'
                  : 'Add Picture (Whole Album)'),
              subtitle: Text(
                track.effectiveAlbum,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.textSecondary),
              ),
              onTap: () async {
                Navigator.of(sheetCtx).pop();
                await ref.read(libraryProvider.notifier).pickCustomCoverForAlbum(
                      album: track.effectiveAlbum,
                      albumArtist: track.effectiveAlbumArtist,
                    );
              },
            ),
            if (hasCover)
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: c.clipRed),
                title: Text(
                  'Remove Picture (This Song)',
                  style: TextStyle(color: c.clipRed),
                ),
                onTap: () async {
                  Navigator.of(sheetCtx).pop();
                  await ref
                      .read(libraryProvider.notifier)
                      .removeCustomCoverForTrack(track);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showAudioInfoSheet({
    required BuildContext context,
    required String telemetry,
    required String filterStatus,
    required String outputDevice,
  }) {
    final c = context.studio;
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Audio Info',
              style: AppTheme.serif(
                color: c.textPrimary,
                size: 22,
                italic: true,
              ),
            ),
            const SizedBox(height: 14),
            _InfoRow(label: 'Source', value: telemetry),
            _InfoRow(label: 'Decoder', value: 'FFmpeg / libmpv'),
            _InfoRow(
              label: 'Equalizer',
              value: filterStatus == 'DIRECT' ? 'Off (Bypass)' : filterStatus,
            ),
            _InfoRow(label: 'Output', value: outputDevice),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: AppTheme.eyebrow(c.textMuted, size: 9.5),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTheme.mono(
                color: c.textPrimary,
                size: 12,
                weight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Peek card for the next queued track, styled like the web "Up next" row.
class _UpNextCard extends ConsumerWidget {
  const _UpNextCard({required this.current, required this.onTap});

  final AudioTrack current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final queue = ref.watch(trackQueueProvider).valueOrNull ?? const [];
    final index = queue.indexWhere((t) => t.id == current.id);
    final next = (index >= 0 && index + 1 < queue.length) ? queue[index + 1] : null;
    final radius = Nocturne.editorial(22, 3);

    return Material(
      color: c.accent.withOpacity(0.05),
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: c.accent, width: 2)),
          ),
          child: Row(
            children: [
              ArtworkBox(
                coverPath: next?.coverPath,
                size: 42,
                radius: Nocturne.editorial(12, 3),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('UP NEXT', style: AppTheme.eyebrow(c.textMuted, size: 9)),
                    const SizedBox(height: 4),
                    Text(
                      next == null ? 'End of queue' : next.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.serif(
                        color: c.textPrimary,
                        size: 15,
                        italic: next != null,
                      ),
                    ),
                  ],
                ),
              ),
              if (queue.isNotEmpty)
                Text(
                  '${index + 1}/${queue.length}',
                  style: AppTheme.mono(color: c.textMuted, size: 10),
                ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: c.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
