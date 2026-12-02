import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A hairline-bordered block that holds one subject — the app, a person —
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
        border: Border.all(color: context.colorTokens.borderHairline),
      ),
      child: Column(mainAxisSize: .min, children: children),
    );
  }
}
