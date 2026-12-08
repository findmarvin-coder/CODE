import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Studio spectrum analyzer bar synchronized with live playback state & track energy.
class SpectrumBar extends StatefulWidget {
  const SpectrumBar({
    super.key,
    required this.isPlaying,
    required this.positionMs,
    this.bandCount = 24,
    this.height = 34,
  });

  final bool isPlaying;
  final int positionMs;
  final int bandCount;
  final double height;

  @override
  State<SpectrumBar> createState() => _SpectrumBarState();
}

class _SpectrumBarState extends State<SpectrumBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isPlaying) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant SpectrumBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          height: widget.height,
          width: double.infinity,
          child: CustomPaint(
            painter: _SpectrumPainter(
              phase: _controller.value * math.pi * 2,
              isPlaying: widget.isPlaying,
              seed: widget.positionMs / 180.0,
              bandCount: widget.bandCount,
              lowColor: c.accent,
              highColor: c.telemetryCyan,
              idleColor: c.border,
            ),
          ),
        );
      },
    );
  }
}

class _SpectrumPainter extends CustomPainter {
  _SpectrumPainter({
    required this.phase,
    required this.isPlaying,
    required this.seed,
    required this.bandCount,
    required this.lowColor,
    required this.highColor,
    required this.idleColor,
  });

  final double phase;
  final bool isPlaying;
  final double seed;
  final int bandCount;
  final Color lowColor;
  final Color highColor;
  final Color idleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / bandCount;
    final barW = math.max(3.0, step * 0.62);

    for (int i = 0; i < bandCount; i++) {
      final norm = i / math.max(1, bandCount - 1);
      double level;
      if (!isPlaying) {
        level = 0.12;
      } else {
        final bassBias = 1.0 - norm * 0.35;
        final wave1 = math.sin(phase + i * 0.55 + seed * 0.35);
        final wave2 = math.cos(phase * 1.7 - i * 0.85 + seed * 0.2);
        level = (((wave1 + wave2) * 0.25 + 0.52) * bassBias).clamp(0.14, 0.96);
      }

      final barH = level * size.height;
      final x = i * step + (step - barW) / 2;
      final y = size.height - barH;
      final color = isPlaying
          ? Color.lerp(lowColor, highColor, norm)!
          : idleColor;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, barW, barH),
          const Radius.circular(2),
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpectrumPainter old) =>
      old.phase != phase || old.isPlaying != isPlaying || old.seed != seed;
}
