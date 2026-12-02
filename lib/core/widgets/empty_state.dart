import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// What a screen shows when it has nothing to list: an icon, a few words,
/// and — only when the next step is not obvious — one line saying what to do.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Center(
      child: Padding(
        padding: AppSpacing.allXl,
        child: Column(
          mainAxisSize: .min,
          children: [
            Icon(icon, size: 32, color: colors.borderStrong),
            const SizedBox(height: AppSpacing.lg),
            Text(title, style: context.text.titleLarge, textAlign: .center),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                message!,
                style: context.text.bodyMedium?.copyWith(
                  color: colors.textMuted,
                ),
                textAlign: .center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
