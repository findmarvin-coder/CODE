import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/custom_eq.dart';
import '../theme/app_theme.dart';

class EqResponseCurve extends StatelessWidget {
  const EqResponseCurve({
    super.key,
    required this.eq,
    required this.enabled,
    this.height = 112,
  });

  final CustomEq eq;
  final bool enabled;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _EqCurvePainter(
          eq: eq,
          enabled: enabled,
          lineColor: enabled ? c.accent : c.textMuted,
          gridColor: c.border.withOpacity(0.65),
          zeroColor: c.textMuted.withOpacity(0.5),
        ),
      ),
    );
  }
}

class _EqCurvePainter extends CustomPainter {
  _EqCurvePainter({
    required this.eq,
    required this.enabled,
    required this.lineColor,
    required this.gridColor,
    required this.zeroColor,
  });

  final CustomEq eq;
  final bool enabled;
  final Color lineColor;
  final Color gridColor;
  final Color zeroColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    // Horizontal dB lines (+6, 0, -6 dB)
    for (final ratio in [0.25, 0.5, 0.75]) {
      final y = size.height * ratio;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        ratio == 0.5 ? (Paint()..color = zeroColor..strokeWidth = 1.2) : gridPaint,
      );
    }

    // Vertical log-frequency grid (100, 1k, 10k Hz)
    const minFreq = 20.0;
    const maxFreq = 20000.0;
    final logMin = math.log(minFreq);
    final logMax = math.log(maxFreq);

    for (final f in [62.5, 250.0, 1000.0, 4000.0, 16000.0]) {
      final x = ((math.log(f) - logMin) / (logMax - logMin)) * size.width;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final path = Path();
    final fillPath = Path();
    const steps = 120;

    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final freq = math.exp(logMin + t * (logMax - logMin));
      final db = enabled ? eq.responseAtFrequency(freq).clamp(-14.0, 14.0) : 0.0;
      final x = t * size.width;
      final y = size.height * 0.5 - (db / 14.0) * (size.height * 0.44);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height * 0.5);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height * 0.5);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..color = lineColor.withOpacity(0.14)
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _EqCurvePainter old) =>
      old.eq != eq || old.enabled != enabled || old.lineColor != lineColor;
}
