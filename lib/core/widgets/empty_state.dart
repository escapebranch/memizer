import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'duo_icon.dart';

/// What a screen shows when it has nothing to list: an icon, a few words,
/// and — only when the next step is not obvious — one line saying what to do.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  final DuoGlyph icon;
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
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.surfaceSubtle,
                border: Border.all(color: colors.borderHairline),
              ),
              child: DuoIcon(icon, size: 32, color: colors.textSecondary),
            ),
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
