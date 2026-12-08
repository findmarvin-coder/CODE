import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'artwork_box.dart';

class MoodCard extends StatelessWidget {
  const MoodCard({
    super.key,
    required this.index,
    required this.icon,
    required this.title,
    required this.trailing,
    required this.onTap,
  });

  final int index;
  final IconData icon;
  final String title;
  final String trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Nocturne.moodGradients[index % Nocturne.moodGradients.length];
    final radius = Nocturne.editorial(24, 4);
    final fg = isDark ? const Color(0xFFF0D9CA) : c.textPrimary;

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: c.border),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? colors
                : colors.map((col) => col.withOpacity(0.22)).toList(),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                top: -30,
                right: -22,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: fg.withOpacity(0.16)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          (index + 1).toString().padLeft(2, '0'),
                          style: AppTheme.mono(
                            color: fg.withOpacity(0.55),
                            size: 9.5,
                          ),
                        ),
                        const Spacer(),
                        Icon(icon, size: 19, color: fg.withOpacity(0.85)),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.serif(color: fg, size: 17, italic: true),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      trailing,
                      style: AppTheme.mono(color: fg.withOpacity(0.6), size: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Coral gradient play disc shared by Library cards.
class PlayDisc extends StatelessWidget {
  const PlayDisc({super.key, required this.onTap, this.size = 44});

  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Material(
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          width: size,
          height: size,
          decoration: const BoxDecoration(gradient: Nocturne.playGradient),
          child: InkWell(
            onTap: onTap,
            child: Icon(
              Icons.play_arrow_rounded,
              color: Nocturne.onCoral,
              size: size * 0.55,
            ),
          ),
        ),
      ),
    );
  }
}

/// Album cover card with editorial corners and a numbered glass badge.
class AlbumCoverCard extends StatelessWidget {
  const AlbumCoverCard({
    super.key,
    required this.index,
    required this.title,
    required this.subtitle,
    required this.coverPath,
    required this.onTap,
  });

  final int index;
  final String title;
  final String subtitle;
  final String? coverPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return InkWell(
      borderRadius: Nocturne.editorial(20, 4),
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, box) {
          final side = box.maxWidth;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ArtworkBox(
                    coverPath: coverPath,
                    size: side,
                    radius: Nocturne.editorial(20, 4),
                  ),
                  Positioned(
                    top: 9,
                    right: 9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                        color: Nocturne.ink.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: const Color(0x26FFEFE0)),
                      ),
                      child: Text(
                        (index + 1).toString().padLeft(2, '0'),
                        style: AppTheme.mono(
                          color: const Color(0xFFE8D2C4),
                          size: 9,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.serif(
                  color: c.textPrimary,
                  size: 15,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.serif(color: c.textMuted, size: 12.5),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Round-cover artist row.
class ArtistRow extends StatelessWidget {
  const ArtistRow({
    super.key,
    required this.name,
    required this.detail,
    required this.coverPath,
    required this.onTap,
  });

  final String name;
  final String detail;
  final String? coverPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            ArtworkBox(
              coverPath: coverPath,
              size: 52,
              radius: BorderRadius.circular(26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.serif(
                      color: c.textPrimary,
                      size: 16.5,
                      italic: true,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(detail, style: AppTheme.mono(color: c.textMuted, size: 10)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Small serif section title with an optional coral action ("See all").
class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTheme.serif(color: c.textPrimary, size: 19, italic: true),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(action!.toUpperCase()),
          ),
      ],
    );
  }
}
