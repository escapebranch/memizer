import 'package:material_ui/material_ui.dart';

/// Lets [child] be dragged up or down and thrown away: past a short
/// distance, or with a flick, [onDismissed] is called; otherwise it settles
/// back into place.
class SwipeToDismiss extends StatefulWidget {
  const SwipeToDismiss({
    super.key,
    required this.onDismissed,
    required this.child,
  });

  final VoidCallback onDismissed;
  final Widget child;

  @override
  State<SwipeToDismiss> createState() => _SwipeToDismissState();
}

class _SwipeToDismissState extends State<SwipeToDismiss> {
  double _offset = 0;
  bool _dragging = false;

  /// How far, in logical pixels, a slow drag must travel to dismiss.
  static const _distance = 96.0;

  /// How fast, in logical pixels per second, a flick must be to dismiss.
  static const _flick = 700.0;

  static const _settle = Duration(milliseconds: 160);

  void _end(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    if (_offset.abs() > _distance || speed.abs() > _flick) {
      // The offset is kept, so the child does not jump back while the
      // caller takes it off screen.
      setState(() => _dragging = false);
      widget.onDismissed();
    } else {
      _cancel();
    }
  }

  void _cancel() => setState(() {
    _dragging = false;
    _offset = 0;
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragStart: (_) => setState(() => _dragging = true),
      onVerticalDragUpdate: (details) =>
          setState(() => _offset += details.delta.dy),
      onVerticalDragEnd: _end,
      onVerticalDragCancel: _cancel,
      child: AnimatedContainer(
        duration: _dragging ? Duration.zero : _settle,
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _offset, 0),
        child: widget.child,
      ),
    );
  }
}
