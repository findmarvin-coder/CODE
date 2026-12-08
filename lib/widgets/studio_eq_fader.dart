import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/eq_band.dart';
import '../theme/app_theme.dart';

/// Clean Poweramp-style vertical EQ fader (thin rail, solid thumb, 0 dB center tick).
class StudioEqFader extends StatefulWidget {
  const StudioEqFader({
    super.key,
    required this.band,
    required this.enabled,
    required this.onChanged,
  });

  final EqBand band;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  State<StudioEqFader> createState() => _StudioEqFaderState();
}

class _StudioEqFaderState extends State<StudioEqFader> {
  bool _wasSnappedZero = false;

  void _handleInput(double localDy, double height) {
    if (!widget.enabled || height <= 0) return;
    final ratio = 1.0 - (localDy / height).clamp(0.0, 1.0);
    double gain =
        EqBand.minGainDb + ratio * (EqBand.maxGainDb - EqBand.minGainDb);

    if (gain.abs() < 0.45) {
      gain = 0.0;
      if (!_wasSnappedZero) {
        HapticFeedback.selectionClick();
        _wasSnappedZero = true;
      }
    } else {
      _wasSnappedZero = false;
      gain = (gain * 2).round() / 2.0;
    }

    if ((gain - widget.band.gainDb).abs() >= 0.05) {
      widget.onChanged(gain);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final gain = widget.band.gainDb;
    final norm =
        (gain - EqBand.minGainDb) / (EqBand.maxGainDb - EqBand.minGainDb);
    final activeCol = widget.enabled ? c.accent : c.textMuted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          gain == 0
              ? '0'
              : '${gain > 0 ? '+' : ''}${gain.toStringAsFixed(gain == gain.roundToDouble() ? 0 : 1)}',
          style: AppTheme.mono(
            color: (widget.enabled && gain != 0) ? c.textPrimary : c.textMuted,
            size: 9.5,
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final h = constraints.maxHeight;
              final thumbY = (1.0 - norm) * (h - 16) + 8;
              final zeroY = h / 2;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onDoubleTap: () {
                  if (!widget.enabled) return;
                  HapticFeedback.selectionClick();
                  widget.onChanged(0.0);
                },
                onVerticalDragStart: (d) => _handleInput(d.localPosition.dy, h),
                onVerticalDragUpdate: (d) =>
                    _handleInput(d.localPosition.dy, h),
                onTapDown: (d) => _handleInput(d.localPosition.dy, h),
                child: SizedBox(
                  width: 30,
                  height: h,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Rail
                      Container(
                        width: 2.5,
                        height: h - 12,
                        color: c.waveformUnplayed,
                      ),
                      // Center 0 dB hairline
                      Positioned(
                        top: zeroY - 0.5,
                        child: Container(
                          width: 12,
                          height: 1,
                          color: c.textMuted.withOpacity(0.6),
                        ),
                      ),
                      // Active bar segment
                      Positioned(
                        top: thumbY < zeroY ? thumbY : zeroY,
                        height: (thumbY - zeroY).abs(),
                        child: Container(
                          width: 2.5,
                          color: activeCol,
                        ),
                      ),
                      // Minimal circular thumb
                      Positioned(
                        top: thumbY - 7,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: activeCol,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.band.shortLabel,
          style: AppTheme.mono(
            color: c.textSecondary,
            size: 9.5,
          ),
        ),
      ],
    );
  }
}
