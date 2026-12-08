import 'package:flutter/material.dart';

import '../models/ab_loop_state.dart';
import '../theme/app_theme.dart';
import 'track_list_tile.dart';

/// Minimal Poweramp-style A-B loop strip.
class AbLoopControls extends StatelessWidget {
  const AbLoopControls({
    super.key,
    required this.loopState,
    required this.onSetA,
    required this.onSetB,
    required this.onToggle,
    required this.onClear,
  });

  final AbLoopState loopState;
  final VoidCallback onSetA;
  final VoidCallback onSetB;
  final VoidCallback onToggle;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          _Chip(
            label: loopState.pointA == null
                ? 'Set A'
                : 'A ${formatDuration(loopState.pointA!)}',
            active: loopState.pointA != null,
            onTap: onSetA,
          ),
          const SizedBox(width: 8),
          _Chip(
            label: loopState.pointB == null
                ? 'Set B'
                : 'B ${formatDuration(loopState.pointB!)}',
            active: loopState.pointB != null,
            onTap: onSetB,
          ),
          const Spacer(),
          TextButton(
            onPressed: loopState.isReady ? onToggle : null,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              loopState.isActive ? 'Loop On' : 'Loop Off',
              style: AppTheme.mono(
                color: loopState.isActive ? c.textPrimary : c.textMuted,
                size: 11,
                weight: loopState.isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed:
                (loopState.pointA != null || loopState.pointB != null)
                    ? onClear
                    : null,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Clear',
              style: AppTheme.mono(color: c.textMuted, size: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: c.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: AppTheme.mono(
            color: active ? c.textPrimary : c.textSecondary,
            size: 11,
            weight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
