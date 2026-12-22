import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/duo_icon.dart';

/// A black, edge-to-edge page for looking at one piece of media with nothing
/// else on screen. Hides the system bars while it is open; the close button
/// or the back gesture leaves.
class FullScreenView extends StatefulWidget {
  const FullScreenView({super.key, required this.child});

  final Widget child;

  static Route<void> route({required Widget child}) => MaterialPageRoute(
    fullscreenDialog: true,
    builder: (context) => FullScreenView(child: child),
  );

  @override
  State<FullScreenView> createState() => _FullScreenViewState();
}

class _FullScreenViewState extends State<FullScreenView> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColorTokens.mediaBackdrop,
      body: Stack(
        fit: .expand,
        children: [
          widget.child,
          SafeArea(
            child: Align(
              alignment: .topLeft,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: 'Close',
                icon: const DuoIcon(
                  DuoIcons.close,
                  color: AppColorTokens.onMediaBackdrop,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The corner button that opens (or, when [expanded], closes) full screen.
class FullScreenButton extends StatelessWidget {
  const FullScreenButton({
    super.key,
    required this.onPressed,
    this.expanded = false,
  });

  final VoidCallback onPressed;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: expanded ? 'Exit full screen' : 'Full screen',
      child: GestureDetector(
        onTap: onPressed,
        behavior: .opaque,
        child: Container(
          margin: AppSpacing.allMd,
          padding: AppSpacing.allSm,
          decoration: const BoxDecoration(
            color: AppColorTokens.mediaBackdrop,
            shape: BoxShape.circle,
          ),
          child: DuoIcon(
            expanded ? DuoIcons.collapse : DuoIcons.expand,
            size: 20,
            color: AppColorTokens.onMediaBackdrop,
          ),
        ),
      ),
    );
  }
}
