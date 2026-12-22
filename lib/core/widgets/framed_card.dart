import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A soft, rounded card that holds one subject — the app, a person —
/// centred, with room around it.
class FramedCard extends StatelessWidget {
  const FramedCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: context.colorTokens.surfaceSubtle,
        borderRadius: AppRadius.rXl,
        border: Border.all(color: context.colorTokens.borderHairline),
      ),
      child: Column(mainAxisSize: .min, children: children),
    );
  }
}
