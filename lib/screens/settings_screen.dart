import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audiophile_settings.dart';
import '../models/export_job.dart';
import '../providers/library_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import 'music_folders_screen.dart';

/// Clean, flat Poweramp-style Audiophile Settings screen backed by SharedPreferences.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final themeMode = ref.watch(themeModeProvider);
    final showFormat = ref.watch(showFormatInLibraryProvider);
    final lib = ref.watch(libraryProvider);
    final settings = ref.watch(audiophileSettingsProvider);
    final notifier = ref.read(audiophileSettingsProvider.notifier);
    final cacheAsync = ref.watch(dspCacheSizeMbProvider);

    final body = SafeArea(
      bottom: !embedded,
      child: Column(
        children: [
          // Flat Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border, width: 1)),
            ),
            child: Row(
              children: [
                if (!embedded) ...[
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                // =========================================================
                // 0. APPEARANCE
                // =========================================================
                const _SectionLabel('APPEARANCE'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                        ),
                      ],
                      selected: {themeMode},
                      onSelectionChanged: (set) => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(set.first),
                    ),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Show Audio Format in Library'),
                  subtitle: Text(
                    'Display codec info (FLAC, ALAC, etc.) on song rows',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  value: showFormat,
                  onChanged: (v) => ref
                      .read(showFormatInLibraryProvider.notifier)
                      .setShowFormat(v),
                ),
                ListTile(
                  title: const Text('Default Missing Artwork'),
                  subtitle: Text(
                    lib.defaultCoverPath != null
                        ? 'Custom picture set for files without cover art'
                        : 'Choose a picture when songs/albums have no embedded art',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  trailing: lib.defaultCoverPath != null
                      ? IconButton(
                          tooltip: 'Clear default picture',
                          icon: Icon(Icons.close_rounded,
                              size: 18, color: c.textMuted),
                          onPressed: () => ref
                              .read(libraryProvider.notifier)
                              .clearDefaultMissingCover(),
                        )
                      : Icon(Icons.add_photo_alternate_outlined,
                          size: 20, color: c.textSecondary),
                  onTap: () => ref
                      .read(libraryProvider.notifier)
                      .pickDefaultMissingCover(),
                ),
                const Divider(),

                // =========================================================
                // 1. AUDIO ENGINE & RESAMPLING (FFMPEG)
                // =========================================================
                const _SectionLabel('AUDIO ENGINE & RESAMPLING (FFMPEG)'),
                _OptionTile(
                  title: 'Sample Rate Override',
                  value: settings.sampleRateOverride.label,
                  onTap: () => _pickOption<SampleRateOverride>(
                    context: context,
                    title: 'Sample Rate Override',
                    values: SampleRateOverride.values,
                    current: settings.sampleRateOverride,
                    labelOf: (v) => v.label,
                    onSelected: notifier.setSampleRateOverride,
                  ),
                ),
                _OptionTile(
                  title: 'Bit Depth',
                  value: settings.bitDepth.label,
                  onTap: () => _pickOption<OutputBitDepth>(
                    context: context,
                    title: 'Output Bit Depth',
                    values: OutputBitDepth.values,
                    current: settings.bitDepth,
                    labelOf: (v) => v.label,
                    onSelected: notifier.setBitDepth,
                  ),
                ),
                _OptionTile(
                  title: 'Dithering & Resampler Quality',
                  value: settings.ditherQuality.shortLabel,
                  subtitle: 'FFmpeg SWR resampler & quantization shaping',
                  onTap: () => _pickOption<DitherResamplerQuality>(
                    context: context,
                    title: 'Dithering & Resampler Quality',
                    values: DitherResamplerQuality.values,
                    current: settings.ditherQuality,
                    labelOf: (v) => v.label,
                    onSelected: notifier.setDitherQuality,
                  ),
                ),
                const Divider(),

                // =========================================================
                // 2. HEADROOM & HEADPHONE DSP
                // =========================================================
                const _SectionLabel('HEADROOM & HEADPHONE DSP'),
                _OptionTile(
                  title: 'ReplayGain Mode',
                  value: settings.replayGainMode.label,
                  subtitle: 'Normalize loudness from embedded ReplayGain tags',
                  onTap: () => _pickOption<ReplayGainMode>(
                    context: context,
                    title: 'ReplayGain Mode',
                    values: ReplayGainMode.values,
                    current: settings.replayGainMode,
                    labelOf: (v) => v.label,
                    onSelected: notifier.setReplayGainMode,
                  ),
                ),
                SwitchListTile(
                  title: const Text('Auto Anti-Clip Limiter'),
                  subtitle: Text(
                    'FFmpeg alimiter ceiling at -0.1 dBFS',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  value: settings.autoAntiClipLimiter,
                  onChanged: notifier.setAutoAntiClipLimiter,
                ),
                _OptionTile(
                  title: 'Headphone Crossfeed (bs2b)',
                  value: settings.crossfeedLevel.label,
                  subtitle: 'Bauer stereophonic-to-binaural natural staging',
                  onTap: () => _pickOption<CrossfeedLevel>(
                    context: context,
                    title: 'Headphone Crossfeed (bs2b)',
                    values: CrossfeedLevel.values,
                    current: settings.crossfeedLevel,
                    labelOf: (v) => v.label,
                    onSelected: notifier.setCrossfeedLevel,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Reference Pitch Tuning',
                              style: TextStyle(
                                fontSize: 15,
                                color: c.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Resamples A4 concert pitch via FFmpeg',
                              style: TextStyle(
                                fontSize: 12,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SegmentedButton<PitchTuning>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: PitchTuning.hz440,
                            label: Text('440 Hz'),
                          ),
                          ButtonSegment(
                            value: PitchTuning.hz432,
                            label: Text('432 Hz'),
                          ),
                        ],
                        selected: {settings.pitchTuning},
                        onSelectionChanged: (s) =>
                            notifier.setPitchTuning(s.first),
                      ),
                    ],
                  ),
                ),
                const Divider(),

                // =========================================================
                // 3. PLAYBACK & LIBRARY
                // =========================================================
                const _SectionLabel('PLAYBACK & LIBRARY'),
                SwitchListTile(
                  title: const Text('Gapless Playback'),
                  subtitle: Text(
                    'Zero-silence transitions between consecutive album tracks',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  value: settings.gaplessPlayback,
                  onChanged: notifier.setGaplessPlayback,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Crossfade',
                            style: TextStyle(fontSize: 15, color: c.textPrimary),
                          ),
                          const Spacer(),
                          Text(
                            settings.crossfadeSeconds <= 0.05
                                ? 'Off'
                                : '${settings.crossfadeSeconds.toStringAsFixed(settings.crossfadeSeconds == settings.crossfadeSeconds.roundToDouble() ? 0 : 1)} s',
                            style: AppTheme.mono(
                              color: c.textSecondary,
                              size: 12,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: settings.crossfadeSeconds,
                        min: 0.0,
                        max: 10.0,
                        divisions: 20,
                        onChanged: notifier.setCrossfadeSeconds,
                      ),
                    ],
                  ),
                ),
                SwitchListTile(
                  title: const Text('Ignore Tracks Under 30 Seconds'),
                  subtitle: Text(
                    'Hide short clips, ringtones, and voice notes from library',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  value: settings.ignoreTracksUnder30s,
                  onChanged: notifier.setIgnoreTracksUnder30s,
                ),
                ListTile(
                  title: const Text('Watched Music Folders'),
                  subtitle: Text(
                    lib.customFolders.isEmpty
                        ? 'All Android MediaStore audio folders'
                        : '${lib.customFolders.length} folder(s) selected',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded,
                      size: 20, color: c.textMuted),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const MusicFoldersScreen(),
                    ),
                  ),
                ),
                ListTile(
                  title: const Text('Rescan Library'),
                  subtitle: Text(
                    '${lib.tracks.length} total tracks indexed',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  trailing: lib.isScanning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(Icons.refresh_rounded,
                          size: 20, color: c.textSecondary),
                  onTap: lib.isScanning
                      ? null
                      : () => ref
                          .read(libraryProvider.notifier)
                          .scanLocalLibrary(),
                ),
                _OptionTile(
                  title: 'Default FFmpeg Export Format',
                  value: settings.defaultExportFormat.label,
                  onTap: () => _pickOption<ExportFormat>(
                    context: context,
                    title: 'Default FFmpeg Export Format',
                    values: ExportFormat.values,
                    current: settings.defaultExportFormat,
                    labelOf: (v) => v.label,
                    onSelected: notifier.setDefaultExportFormat,
                  ),
                ),
                ListTile(
                  title: const Text('Clear FFmpeg DSP Cache'),
                  subtitle: Text(
                    'Waveform PCM peaks, temp DSP buffers & extracted art cache',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  trailing: Text(
                    cacheAsync.when(
                      data: (mb) => '${mb.toStringAsFixed(1)} MB',
                      loading: () => '...',
                      error: (_, __) => '0.0 MB',
                    ),
                    style: AppTheme.mono(color: c.textSecondary, size: 12),
                  ),
                  onTap: () async {
                    final freedMb = await ref
                        .read(dspCacheSizeMbProvider.notifier)
                        .clearCache();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Cleared ${freedMb.toStringAsFixed(1)} MB of FFmpeg DSP cache.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (embedded) return body;
    return Scaffold(body: body);
  }

  Future<void> _pickOption<T>({
    required BuildContext context,
    required String title,
    required List<T> values,
    required T current,
    required String Function(T) labelOf,
    required Future<void> Function(T) onSelected,
  }) async {
    final c = context.studio;
    final picked = await showModalBottomSheet<T>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
            ),
            const Divider(),
            ...values.map(
              (v) => RadioListTile<T>(
                value: v,
                groupValue: current,
                title: Text(
                  labelOf(v),
                  style: TextStyle(fontSize: 14, color: c.textPrimary),
                ),
                onChanged: (val) => Navigator.of(ctx).pop(val),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (picked != null && picked != current) {
      await onSelected(picked);
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Text(
        text,
        style: AppTheme.mono(
          color: c.textMuted,
          size: 11,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.title,
    required this.value,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String value;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return ListTile(
      title: Text(title, style: TextStyle(fontSize: 15, color: c.textPrimary)),
      subtitle: subtitle != null
          ? Text(subtitle!,
              style: TextStyle(fontSize: 12, color: c.textSecondary))
          : null,
      trailing: Text(
        value,
        style: AppTheme.mono(color: c.textSecondary, size: 12),
      ),
      onTap: onTap,
    );
  }
}
