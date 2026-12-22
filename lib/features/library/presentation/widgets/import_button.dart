import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../library_flows.dart';

/// The floating "+" that starts an import, optionally straight into a board.
class ImportButton extends ConsumerWidget {
  const ImportButton({super.key, this.boardId});

  final String? boardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      label: 'Import memes',
      child: GestureDetector(
        onTap: () => importMemes(context, ref, boardId: boardId),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: context.colorTokens.starkPrimary,
            borderRadius: AppRadius.rLg,
          ),
          child: Icon(Icons.add_rounded, color: context.scheme.onPrimary),
        ),
      ),
    );
  }
}
