import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/ab_loop_state.dart';
import '../theme/app_theme.dart';

class WaveformScrubber extends StatefulWidget {
  const WaveformScrubber({
    super.key,
    required this.peaks,
    required this.position,
    required this.duration,
    required this.abLoop,
    required this.onSeek,
    this.height = 68,
  });

  final List<double> peaks;
  final Duration position;
  final Duration duration;
  final AbLoopState abLoop;
  final ValueChanged<Duration> onSeek;
  final double height;

  @override
  State<WaveformScrubber> createState() => _WaveformScrubberState();
}

class _WaveformScrubberState extends State<WaveformScrubber> {
  double? _dragRatio;

  double get _liveRatio {
    if (_dragRatio != null) return _dragRatio!;
    if (widget.duration.inMilliseconds <= 0) return 0.0;
    return (widget.position.inMilliseconds / widget.duration.inMilliseconds)
        .clamp(0.0, 1.0);
  }

  void _updateDrag(double localDx, double width) {
    if (width <= 0) return;
    setState(() {
      _dragRatio = (localDx / width).clamp(0.0, 1.0);
    });
  }

  void _commitDrag() {
    final ratio = _dragRatio;
    if (ratio != null && widget.duration.inMilliseconds > 0) {
      final targetMs = (ratio * widget.duration.inMilliseconds).round();
      widget.onSeek(Duration(milliseconds: targetMs));
    }
    setState(() => _dragRatio = null);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final durMs = widget.duration.inMilliseconds;
    final double? aRatio = (widget.abLoop.pointA != null && durMs > 0)
        ? (widget.abLoop.pointA!.inMilliseconds / durMs).clamp(0.0, 1.0)
        : null;
    final double? bRatio = (widget.abLoop.pointB != null && durMs > 0)
        ? (widget.abLoop.pointB!.inMilliseconds / durMs).clamp(0.0, 1.0)
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            _updateDrag(d.localPosition.dx, constraints.maxWidth);
            _commitDrag();
          },
          onHorizontalDragStart: (d) =>
              _updateDrag(d.localPosition.dx, constraints.maxWidth),
          onHorizontalDragUpdate: (d) =>
              _updateDrag(d.localPosition.dx, constraints.maxWidth),
          onHorizontalDragEnd: (_) => _commitDrag(),
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: CustomPaint(
              painter: _WaveformPainter(
                peaks: widget.peaks.isEmpty
                    ? List<double>.filled(100, 0.25)
                    : widget.peaks,
                progress: _liveRatio,
                aRatio: aRatio,
                bRatio: bRatio,
                loopActive: widget.abLoop.isActive,
                playedColor: c.waveformPlayed,
                unplayedColor: c.waveformUnplayed,
                loopColor: c.loopRegion,
                markerColor: c.telemetryCyan,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.peaks,
    required this.progress,
    required this.aRatio,
    required this.bRatio,
    required this.loopActive,
    required this.playedColor,
    required this.unplayedColor,
    required this.loopColor,
    required this.markerColor,
  });

  final List<double> peaks;
  final double progress;
  final double? aRatio;
  final double? bRatio;
  final bool loopActive;
  final Color playedColor;
  final Color unplayedColor;
  final Color loopColor;
  final Color markerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;

    // A-B Loop region overlay
    if (aRatio != null && bRatio != null && bRatio! > aRatio!) {
      final rect = Rect.fromLTRB(
        aRatio! * size.width,
        2,
        bRatio! * size.width,
        size.height - 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()..color = loopActive ? loopColor : loopColor.withOpacity(0.15),
      );
    }

    final barCount = peaks.length;
    final step = size.width / barCount;
    final barWidth = math.max(1.6, step * 0.62);
    final playedPaint = Paint()..color = playedColor;
    final unplayedPaint = Paint()..color = unplayedColor;

    for (int i = 0; i < barCount; i++) {
      final x = i * step + (step - barWidth) / 2;
      final normalizedX = (i + 0.5) / barCount;
      final amp = peaks[i].clamp(0.08, 1.0);
      final barHeight = amp * (size.height - 10);
      final top = centerY - barHeight / 2;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, barWidth, barHeight),
          const Radius.circular(2),
        ),
        normalizedX <= progress ? playedPaint : unplayedPaint,
      );
    }

    // Playhead cursor
    final playheadX = (progress * size.width).clamp(1.0, size.width - 1.0);
    canvas.drawLine(
      Offset(playheadX, 0),
      Offset(playheadX, size.height),
      Paint()
        ..color = playedColor
        ..strokeWidth = 2,
    );

    // Loop markers A / B
    final markerPaint = Paint()
      ..color = markerColor
      ..strokeWidth = 2;
    if (aRatio != null) {
      final ax = aRatio! * size.width;
      canvas.drawLine(Offset(ax, 0), Offset(ax, size.height), markerPaint);
    }
    if (bRatio != null) {
      final bx = bRatio! * size.width;
      canvas.drawLine(Offset(bx, 0), Offset(bx, size.height), markerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter old) {
    return old.progress != progress ||
        old.peaks != peaks ||
        old.aRatio != aRatio ||
        old.bRatio != bRatio ||
        old.loopActive != loopActive;
  }
}
