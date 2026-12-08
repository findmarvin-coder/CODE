import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/library_provider.dart';
import '../theme/app_theme.dart';

/// Displays embedded or custom song/album cover art.
/// If a track or album has no embedded artwork, automatically falls back to the
/// user's chosen default picture (from Settings), or a clean monochrome icon.
class ArtworkBox extends ConsumerWidget {
  const ArtworkBox({
    super.key,
    required this.coverPath,
    this.size = 48,
    this.borderRadius = 8,
    this.iconSize = 22,
  });

  final String? coverPath;
  final double size;
  final double borderRadius;
  final double iconSize;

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

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF0E0E0E)
            : const Color(0xFFEBEBEB),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: c.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: effectivePath != null
          ? Image.file(
              File(effectivePath),
              fit: BoxFit.cover,
              cacheWidth: (size * 2.5).round(),
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            )
          : const SizedBox.shrink(),
    );
  }
}
