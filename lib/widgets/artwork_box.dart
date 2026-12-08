import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/library_provider.dart';
import '../theme/app_theme.dart';

/// Displays embedded (FFprobe-extracted) or custom song/album cover art.
/// If a track has no embedded artwork, it falls back to the user's default
/// picture from Settings, then to the generated Nocturne orbit artwork.
class ArtworkBox extends ConsumerWidget {
  const ArtworkBox({
    super.key,
    required this.coverPath,
    this.size = 48,
    this.borderRadius = 8,
    this.iconSize = 22,
    this.radius,
    this.showBorder = true,
  });

  final String? coverPath;
  final double size;
  final double borderRadius;
  final double iconSize;

  /// Optional custom shape, e.g. [Nocturne.editorial] or a full circle.
  final BorderRadius? radius;
  final bool showBorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final defaultCover =
        ref.watch(libraryProvider.select((s) => s.defaultCoverPath));

    final effectivePath = (coverPath != null &&
            coverPath!.isNotEmpty &&
            File(coverPath!).existsSync())
        ? coverPath
        : (defaultCover != null &&
                defaultCover.isNotEmpty &&
                File(defaultCover).existsSync())
            ? defaultCover
            : null;

    final fallback = CustomPaint(
      size: Size.square(size),
      painter: NocturneFallbackArtPainter(seed: coverPath ?? ''),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Nocturne.ink,
        borderRadius: radius ?? BorderRadius.circular(borderRadius),
        border: showBorder ? Border.all(color: c.border, width: 1) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: effectivePath != null
          ? Image.file(
              File(effectivePath),
              fit: BoxFit.cover,
              cacheWidth: (size * 2.5).round(),
              errorBuilder: (_, __, ___) => fallback,
            )
          : fallback,
    );
  }
}

/// Generated cover used when a song has no embedded picture:
/// a glowing coral sphere inside two tilted orbits on an ink gradient.
class NocturneFallbackArtPainter extends CustomPainter {
  NocturneFallbackArtPainter({this.seed = '', this.rotation = 0});

  final String seed;
  final double rotation;

  static const _accents = [
    Color(0xFFF18A70),
    Color(0xFFD95C62),
    Color(0xFFB66BB0),
    Color(0xFFE8A061),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final accent = _accents[seed.hashCode.abs() % _accents.length];

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F1220), Color(0xFF2C1726), Color(0xFF0E080D)],
        ).createShader(rect),
    );

    final center = Offset(size.width * 0.5, size.height * 0.47);
    final w = size.width;

    // Soft glow behind the sphere
    canvas.drawCircle(
      center,
      w * 0.34,
      Paint()
        ..shader = RadialGradient(
          colors: [accent.withOpacity(0.42), accent.withOpacity(0)],
        ).createShader(Rect.fromCircle(center: center, radius: w * 0.34)),
    );

    // Orbits
    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.006).clamp(0.6, 2.0)
      ..color = accent.withOpacity(0.55);
    for (final (angle, scale, opacity) in [
      (-0.38 + rotation, 1.0, 1.0),
      (0.6 - rotation * 0.8, 0.85, 0.5),
    ]) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: w * 0.74 * scale,
          height: w * 0.5 * scale,
        ),
        orbit..color = accent.withOpacity(0.55 * opacity),
      );
      canvas.restore();
    }

    // Sphere
    final r = w * 0.2;
    final sphereRect = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [
            const Color(0xFFFFE2CF),
            accent,
            Nocturne.plum,
            const Color(0xFF160E19),
          ],
          stops: const [0.0, 0.32, 0.72, 1.0],
        ).createShader(sphereRect),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.004).clamp(0.5, 1.5)
        ..color = const Color(0x66FFCCAA),
    );
  }

  @override
  bool shouldRepaint(NocturneFallbackArtPainter old) =>
      old.seed != seed || old.rotation != rotation;
}
