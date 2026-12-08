import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/audio_track.dart';
import '../models/export_job.dart';
import '../providers/app_providers.dart';
import '../providers/equalizer_provider.dart';
import '../providers/library_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';

class ExportSheet extends ConsumerStatefulWidget {
  const ExportSheet({super.key, required this.track});

  final AudioTrack track;

  @override
  ConsumerState<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<ExportSheet> {
  late ExportFormat _format;
  bool _applyActiveEq = true;
  ExportJobState _job = const ExportJobState();

  @override
  void initState() {
    super.initState();
    _format = ref.read(audiophileSettingsProvider).defaultExportFormat;
  }

  Future<void> _startExport() async {
    final eqState = ref.read(equalizerProvider);
    final settings = ref.read(audiophileSettingsProvider);
    final eqToApply =
        (_applyActiveEq && eqState.eqEnabled) ? eqState.workingEq : null;

    final result = await ref.read(exportServiceProvider).exportLossless24Bit(
          track: widget.track,
          format: _format,
          customEq: eqToApply,
          settings: settings,
          onUpdate: (u) {
            if (mounted) setState(() => _job = u);
          },
        );

    if (result.status == ExportStatus.completed && result.outputPath != null) {
      // Notify Android MediaStore so exported files appear immediately across the OS
      await ref
          .read(androidMediaStoreServiceProvider)
          .scanMediaFile(result.outputPath!);
      // Auto-index the newly mastered file into Music Library
      final probed =
          await ref.read(telemetryServiceProvider).probeTrack(result.outputPath!);
      if (probed != null) {
        await ref.read(databaseServiceProvider).upsertTrack(probed);
        await ref.read(libraryProvider.notifier).reloadFromDatabase();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final eqState = ref.watch(equalizerProvider);
    final isRunning = _job.status == ExportStatus.running;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'LOSSLESS 24-BIT FFmpeg EXPORT',
            style: AppTheme.mono(color: c.accent, size: 12),
          ),
          const SizedBox(height: 6),
          Text(
            widget.track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          Text(
            'Native sample rate preserved (${widget.track.telemetry.formattedSampleRate})',
            style: TextStyle(fontSize: 12.5, color: c.textSecondary),
          ),
          const SizedBox(height: 16),

          // Format Selector
          SegmentedButton<ExportFormat>(
            segments: const [
              ButtonSegment(
                value: ExportFormat.flac24,
                label: Text('FLAC 24'),
              ),
              ButtonSegment(
                value: ExportFormat.wav24,
                label: Text('WAV'),
              ),
              ButtonSegment(
                value: ExportFormat.mp3320,
                label: Text('MP3 320k'),
              ),
            ],
            selected: {_format},
            onSelectionChanged: isRunning
                ? null
                : (set) => setState(() => _format = set.first),
          ),
          const SizedBox(height: 8),
          Text(
            _format.description,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          const SizedBox(height: 12),

          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text('Bake Active Custom EQ into Export'),
            subtitle: Text(
              eqState.eqEnabled && !eqState.workingEq.isFlat
                  ? 'Applies "${eqState.workingEq.name}" + Clip Protection'
                  : 'EQ is currently off/flat (direct 24-bit lossless transcode)',
              style: TextStyle(fontSize: 12, color: c.textSecondary),
            ),
            value: _applyActiveEq,
            onChanged: isRunning
                ? null
                : (v) => setState(() => _applyActiveEq = v),
          ),
          const SizedBox(height: 14),

          if (isRunning) ...[
            LinearProgressIndicator(
              value: _job.progress,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Mastering ${(_job.progress * 100).round()}%',
                  style: AppTheme.mono(color: c.accent, size: 12),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => ref
                      .read(exportServiceProvider)
                      .cancelExport(_job.sessionId),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ] else if (_job.status == ExportStatus.completed) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.losslessGreen.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.losslessGreen.withOpacity(0.5)),
              ),
              child: Text(
                'Exported & added to library:\n${_job.outputPath}',
                style: AppTheme.mono(color: c.losslessGreen, size: 11),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
          ] else ...[
            if (_job.status == ExportStatus.failed &&
                _job.errorMessage != null) ...[
              Text(
                _job.errorMessage!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.clipRed),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _startExport,
                icon: const Icon(Icons.bolt_rounded),
                label: Text('Export ${_format.label}'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
