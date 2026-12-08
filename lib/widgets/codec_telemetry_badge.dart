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

    final dot = telemetry.isLossless ? c.losslessGreen : c.textMuted;
    final chip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 11,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: c.surfaceElevated.withOpacity(0.72),
        borderRadius: BorderRadius.circular(compact ? 8 : 14),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 4 : 5,
            height: compact ? 4 : 5,
            decoration: BoxDecoration(
              color: dot,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: dot.withOpacity(0.7), blurRadius: 6)],
            ),
          ),
          SizedBox(width: compact ? 5 : 7),
          Flexible(
            child: Text(
              text.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono(
                color: c.telemetryCyan,
                size: compact ? 9.5 : 10.5,
                weight: FontWeight.w400,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: chip);
    }
    return chip;
  }
}
