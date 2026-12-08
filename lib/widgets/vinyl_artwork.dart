import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'artwork_box.dart';

/// Record-sleeve style Now Playing artwork: the cover (embedded, custom or
/// generated) is set into a grooved vinyl disc that slowly spins while playing.
class VinylArtwork extends StatefulWidget {
  const VinylArtwork({
    super.key,
    required this.coverPath,
    required this.size,
    required this.spinning,
    this.badge,
  });

  final String? coverPath;
  final double size;
  final bool spinning;
  final Widget? badge;

  @override
  State<VinylArtwork> createState() => _VinylArtworkState();
}

class _VinylArtworkState extends State<VinylArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 28),
  );

  @override
  void initState() {
    super.initState();
    _syncSpin();
  }

  @override
  void didUpdateWidget(VinylArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spinning != widget.spinning) _syncSpin();
  }

  void _syncSpin() {
    final reduceMotion =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures
            .disableAnimations;
    if (widget.spinning && !reduceMotion) {
      _spin.repeat();
    } else {
      _spin.stop();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final side = widget.size;
    const ring = 9.0;

    return SizedBox(
      width: side,
      height: side,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Coral under-glow
          Positioned(
            left: side * 0.18,
            right: side * 0.18,
            bottom: -side * 0.04,
            height: side * 0.16,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(side),
                boxShadow: [
                  BoxShadow(
                    color: Nocturne.coralDeep.withOpacity(0.28),
                    blurRadius: 48,
                    spreadRadius: 4,
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: side,
            height: side,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF08070A),
              border: Border.all(color: c.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xA6000000),
                  blurRadius: 60,
                  offset: Offset(0, 28),
                ),
              ],
            ),
            child: RotationTransition(
              turns: _spin,
              child: CustomPaint(
                foregroundPainter: _GroovePainter(),
                child: Padding(
                  padding: const EdgeInsets.all(ring),
                  child: ClipOval(
                    child: ArtworkBox(
                      coverPath: widget.coverPath,
                      size: side - ring * 2,
                      radius: BorderRadius.circular(side),
                      showBorder: false,
                      iconSize: 64,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Spindle
          Center(
            child: Container(
              width: side * 0.07,
              height: side * 0.07,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.chassis,
                border: Border.all(color: const Color(0x55FFE4CD)),
              ),
            ),
          ),
          if (widget.badge != null)
            Positioned(right: side * 0.07, bottom: side * 0.07, child: widget.badge!),
        ],
      ),
    );
  }
}

/// Thin record grooves and a glossy sheen across the disc.
class _GroovePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = size.width / 2;
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = const Color(0x0DFFFFFF);
    for (var r = maxR * 0.42; r < maxR - 1; r += 5) {
      canvas.drawCircle(center, r, groove);
    }
    final rect = Offset.zero & size;
    canvas.drawCircle(
      center,
      maxR,
      Paint()
        ..shader = const SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: [
            Color(0x00FFFFFF),
            Color(0x14FFEFE0),
            Color(0x00FFFFFF),
            Color(0x00FFFFFF),
            Color(0x0FFFEFE0),
            Color(0x00FFFFFF),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GroovePainter oldDelegate) => false;
}
