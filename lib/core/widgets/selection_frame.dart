import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Marks a grid tile as picked in a multi-selection: a heavy frame and a
/// check in the corner, drawn over [child]. The frame follows the tile's
/// rounded corners.
class SelectionFrame extends StatelessWidget {
  const SelectionFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Stack(
      fit: .expand,
      children: [
        child,
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadius.rBase,
            border: Border.all(color: colors.starkPrimary, width: 3),
          ),
        ),
        Align(
          alignment: .topRight,
          child: Container(
            margin: const EdgeInsets.all(AppSpacing.sm),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: colors.starkPrimary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 16,
              color: context.scheme.onPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
