import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A small upper-case mono caption, used above form fields and as metadata.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: context.text.labelMedium?.copyWith(
        color: context.colorTokens.textMuted,
      ),
    );
  }
}
