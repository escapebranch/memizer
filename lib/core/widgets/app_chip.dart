import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A square, mono-labelled toggle. Selected chips invert to solid black.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Shown after the label, dimmed, when given.
  final int? count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: .opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? colors.starkPrimary : colors.canvasWhite,
            border: Border.all(
              color: selected ? colors.starkPrimary : colors.borderHairline,
            ),
          ),
          child: Text.rich(
            TextSpan(
              text: label.toUpperCase(),
              children: [
                if (count != null)
                  TextSpan(
                    text: ' $count',
                    style: TextStyle(
                      color: selected ? colors.borderStrong : colors.textMuted,
                    ),
                  ),
              ],
            ),
            style: context.text.labelMedium?.copyWith(
              color: selected ? context.scheme.onPrimary : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
