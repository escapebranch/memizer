import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'section_label.dart';

/// Related rows under one caption, in one soft rounded box, separated by
/// hairlines. Screens are built as a few of these, top to bottom.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, this.label, required this.children});

  final String? label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (label != null) ...[
          SectionLabel(label!),
          const SizedBox(height: AppSpacing.sm),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            color: context.colorTokens.surfaceSubtle,
            borderRadius: AppRadius.rLg,
            border: Border.all(color: context.colorTokens.borderHairline),
          ),
          child: Column(
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const Divider(),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}
