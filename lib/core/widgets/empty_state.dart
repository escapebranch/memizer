import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// What a screen shows when it has nothing to list.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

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
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              style: context.text.bodyMedium?.copyWith(color: colors.textMuted),
              textAlign: .center,
            ),
          ],
        ),
      ),
    );
  }
}
