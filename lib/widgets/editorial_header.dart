import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Editorial header used by the top-level tabs ("YOUR COLLECTION / Library").
class EditorialHeader extends StatelessWidget {
  const EditorialHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(eyebrow.toUpperCase(), style: AppTheme.eyebrow(c.textMuted)),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: AppTheme.serif(
                    color: c.textPrimary,
                    size: 38,
                    italic: true,
                    letterSpacing: -1.2,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
