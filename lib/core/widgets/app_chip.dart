import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A pill-shaped toggle with an upper-case label. Selected chips invert to
/// solid ink.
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
            horizontal: 14,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.rFull,
            color: selected ? colors.starkPrimary : colors.surfaceSubtle,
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
