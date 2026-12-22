import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'duo_icon.dart';

/// One tab in an [AppBottomNav].
class AppNavItem {
  const AppNavItem({required this.label, required this.icon});

  final String label;
  final DuoGlyph icon;
}

/// The bottom tab bar: icon and upper-case label per tab, with a soft pill
/// behind the selected tab's icon.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.canvasWhite,
        border: Border(top: BorderSide(color: colors.borderHairline)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: [
              for (final (index, item) in items.indexed)
                Expanded(
                  child: _NavButton(
                    item: item,
                    selected: index == currentIndex,
                    onTap: () => onTap(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;
    final color = selected ? colors.starkPrimary : colors.textMuted;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: .opaque,
        child: Column(
          mainAxisAlignment: .center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadius.rFull,
                // Ink at low opacity: a tint of the theme, not a new colour.
                color: colors.starkPrimary.withValues(
                  alpha: selected ? 0.08 : 0,
                ),
              ),
              child: DuoIcon(item.icon, color: color, size: 20),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              item.label.toUpperCase(),
              style: context.text.labelSmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
