import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'duo_icon.dart';

/// The contents of one line in a pop-up menu: an icon and a word or two.
/// The icon says what the action is; the label only has to confirm it.
class MenuLine extends StatelessWidget {
  const MenuLine(this.icon, this.label, {super.key});

  final DuoGlyph icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: AppSpacing.md,
      children: [
        DuoIcon(icon, size: 20, color: context.colorTokens.textSecondary),
        Flexible(child: Text(label)),
      ],
    );
  }
}
