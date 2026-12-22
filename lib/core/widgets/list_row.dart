import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'duo_icon.dart';

/// One line in a list or [RowGroup]: an optional icon, a title, and what the
/// row is for on the right — a value, a control, or a chevron when it leads
/// somewhere.
///
/// Keep [subtitle] to a single short sentence. Anything longer belongs on
/// the page the row opens.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
  });

  final DuoGlyph? icon;
  final String title;
  final String? subtitle;

  /// A short fact shown on the right, such as a count or `Off`.
  final String? value;

  /// Replaces the chevron, e.g. with a switch.
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: .opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              if (icon != null)
                DuoIcon(icon!, size: 20, color: colors.textSecondary),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      title,
                      style: context.text.titleSmall?.copyWith(
                        color: colors.starkPrimary,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: context.text.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              if (value != null)
                Text(
                  value!,
                  style: context.text.labelMedium?.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              ?trailing,
              if (trailing == null && onTap != null)
                DuoIcon(DuoIcons.chevron, size: 18, color: colors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
