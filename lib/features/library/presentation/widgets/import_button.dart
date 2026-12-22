import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/duo_icon.dart';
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
          child: DuoIcon(DuoIcons.add, color: context.scheme.onPrimary),
        ),
      ),
    );
  }
}
