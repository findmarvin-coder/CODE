import 'package:flutter/material.dart';

import '../models/stream_telemetry.dart';
import '../theme/app_theme.dart';

/// Minimal Poweramp-style technical audio info line (e.g., "FLAC  96 kHz  24 bit  2840 kbps").
class CodecTelemetryBadge extends StatelessWidget {
  const CodecTelemetryBadge({
    super.key,
    required this.telemetry,
    this.compact = false,
    this.showFullDetails = false,
    this.onTap,
  });

  final StreamTelemetry telemetry;
  final bool compact;
  final bool showFullDetails;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final parts = <String>[
      telemetry.displayCodec,
      telemetry.formattedSampleRate,
      if (telemetry.bitDepth > 0) '${telemetry.bitDepth} bit',
      if (showFullDetails && telemetry.bitrateKbps > 0)
        '${telemetry.bitrateKbps} kbps',
    ];
    final text = parts.join('  ');

    final chip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.mono(
          color: c.textSecondary,
          size: compact ? 10 : 11,
          weight: FontWeight.w500,
        ),
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: chip);
    }
    return chip;
  }
}
