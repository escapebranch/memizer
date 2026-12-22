import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_chip.dart';

/// A horizontally scrolling row of [AppChip]s, one per option.
///
/// Selection is left to the caller, so the same bar serves single choice
/// (media type, board) and multiple choice (tags).
class ChoiceBar<T> extends StatelessWidget {
  const ChoiceBar({
    super.key,
    required this.options,
    required this.labelOf,
    required this.isSelected,
    required this.onTap,
    this.countOf,
  });

  final List<T> options;
  final String Function(T option) labelOf;
  final bool Function(T option) isSelected;
  final ValueChanged<T> onTap;

  /// When given, each chip shows this number after its label.
  final int Function(T option)? countOf;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: .horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          for (final option in options)
            AppChip(
              label: labelOf(option),
              selected: isSelected(option),
              count: countOf?.call(option),
              onTap: () => onTap(option),
            ),
        ],
      ),
    );
  }
}
