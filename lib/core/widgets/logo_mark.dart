import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The Memizer mark: a heavy "M" and a square full stop, in the theme's ink.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.height = 20});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memizer',
      child: CustomPaint(
        size: Size(height * _LogoPainter.aspectRatio, height),
        painter: _LogoPainter(context.colorTokens.starkPrimary),
      ),
    );
  }
}

/// Draws in units of the mark's height. The launcher icons are generated
/// from the same numbers (`tool/make_icons.py`); change both together.
class _LogoPainter extends CustomPainter {
  const _LogoPainter(this.color);

  final Color color;

  static const _letterWidth = 1.1;
  static const _stroke = 0.26;
  static const _gap = 0.1;
  static const _dot = 0.26;

  static const aspectRatio = _letterWidth + _gap + _dot;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.scale(size.height);

    const centre = _letterWidth / 2;
    const half = _stroke / 2;

    Path polygon(List<Offset> points) => Path()..addPolygon(points, true);

    // Two uprights, then the two arms that meet on the baseline. Drawn one
    // by one: as a single path, overlaps wound opposite ways would cancel.
    canvas
      ..drawRect(const Rect.fromLTWH(0, 0, _stroke, 1), paint)
      ..drawRect(
        const Rect.fromLTWH(_letterWidth - _stroke, 0, _stroke, 1),
        paint,
      )
      ..drawPath(
        polygon(const [
          Offset.zero,
          Offset(_stroke, 0),
          Offset(centre + half, 1),
          Offset(centre - half, 1),
        ]),
        paint,
      )
      ..drawPath(
        polygon(const [
          Offset(_letterWidth, 0),
          Offset(_letterWidth - _stroke, 0),
          Offset(centre - half, 1),
          Offset(centre + half, 1),
        ]),
        paint,
      )
      ..drawRect(
        const Rect.fromLTWH(_letterWidth + _gap, 1 - _dot, _dot, _dot),
        paint,
      );
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.color != color;
}
