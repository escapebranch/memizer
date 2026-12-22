import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Draws one of the app's own icons: see [DuoIcons].
///
/// A drop-in for `Icon`: size and colour default to the surrounding
/// [IconTheme], so it works unchanged inside buttons and app bars.
class DuoIcon extends StatelessWidget {
  const DuoIcon(this.glyph, {super.key, this.size, this.color});

  final DuoGlyph glyph;

  /// The side of the square the icon is drawn in. 24 by default.
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    final base = color ?? theme.color ?? const Color(0xFF000000);
    final ink = base.withValues(alpha: base.a * (theme.opacity ?? 1));

    // Centred at its own size even when a parent forces it larger, as
    // `Icon` is: a 20-point icon in a 48-point circle stays 20 points.
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: side,
        child: Center(
          child: SizedBox.square(
            dimension: side,
            child: CustomPaint(painter: _GlyphPainter(glyph, ink)),
          ),
        ),
      ),
    );
  }
}

/// An icon, as instructions for a [DuoPen] on a 24 × 24 grid.
typedef DuoGlyph = void Function(DuoPen pen);

/// What a glyph draws with. Every icon is two tones of one colour: an
/// outline in full ink, and shapes filled with a faint tint of it.
class DuoPen {
  DuoPen._(this._canvas, Color ink)
    : _line = Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
      _solid = Paint()..color = ink,
      _tone = Paint()..color = ink.withValues(alpha: ink.a * 0.2);

  final Canvas _canvas;
  final Paint _line;
  final Paint _solid;
  final Paint _tone;

  /// Fills [path] with the faint second tone.
  void tone(Path path) => _canvas.drawPath(path, _tone);

  /// Strokes [path] in full ink.
  void line(Path path) => _canvas.drawPath(path, _line);

  /// Fills [path] in full ink. For dots and other details too small to
  /// outline.
  void solid(Path path) => _canvas.drawPath(path, _solid);

  /// The usual pairing: [path] tinted, then outlined.
  void shape(Path path) {
    tone(path);
    line(path);
  }

  /// A filled dot.
  void dot(double x, double y, [double radius = 1.15]) =>
      solid(_circle(x, y, radius));
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.ink);

  final DuoGlyph glyph;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    glyph(DuoPen._(canvas, ink));
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.glyph != glyph || old.ink != ink;
}

// ── Path builders ───────────────────────────────────────────────────────────

/// Straight lines through the points `x1, y1, x2, y2, …`.
Path _poly(List<double> points, {bool close = false}) {
  final path = Path()..moveTo(points[0], points[1]);
  for (var i = 2; i < points.length; i += 2) {
    path.lineTo(points[i], points[i + 1]);
  }
  if (close) path.close();
  return path;
}

Path _circle(double x, double y, double radius) =>
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: radius));

/// A rounded rectangle from its top-left corner.
Path _box(
  double left,
  double top,
  double width,
  double height,
  double radius,
) => Path()
  ..addRRect(
    RRect.fromLTRBR(
      left,
      top,
      left + width,
      top + height,
      Radius.circular(radius),
    ),
  );

/// Part of a circle's edge, in degrees clockwise from three o'clock.
Path _arc(double x, double y, double radius, double start, double sweep) =>
    Path()..addArc(
      Rect.fromCircle(center: Offset(x, y), radius: radius),
      start * math.pi / 180,
      sweep * math.pi / 180,
    );

/// A stroke from corner to corner: "not", "off", "none".
Path get _slash => _poly([5, 19.5, 19, 4.5]);

Path get _photoFrame => _box(3.5, 5, 17, 14, 3);

Path get _cloud => Path()
  ..moveTo(7, 18.5)
  ..arcToPoint(const Offset(6.2, 10.6), radius: const Radius.circular(4))
  ..arcToPoint(const Offset(17.2, 9.4), radius: const Radius.circular(5.8))
  ..arcToPoint(const Offset(17, 18.5), radius: const Radius.circular(4.6))
  ..close();

Path get _tray => _poly([4.5, 15.5, 4.5, 19.5, 19.5, 19.5, 19.5, 15.5]);

/// The app's icons. Each is a small drawing in two tones, made for this
/// app, so that the icons share one hand: the same line weight, the same
/// soft corners, the same amount of tint.
///
/// To add one, write a function that draws on a 24 × 24 grid, keeping to
/// the area from 3 to 21, and add it to [all] so it appears on the specimen
/// sheet (`docs/icons.png`, drawn by `tool/screenshots`).
abstract final class DuoIcons {
  // ── The four tabs ───────────────────────────────────────────────────────

  /// The vault: a grid of memes.
  static void vault(DuoPen pen) {
    pen
      ..tone(_box(3.5, 3.5, 7, 7, 2))
      ..tone(_box(13.5, 13.5, 7, 7, 2))
      ..line(_box(3.5, 3.5, 7, 7, 2))
      ..line(_box(13.5, 3.5, 7, 7, 2))
      ..line(_box(3.5, 13.5, 7, 7, 2))
      ..line(_box(13.5, 13.5, 7, 7, 2));
  }

  static void tag(DuoPen pen) {
    pen
      ..tone(_box(3.5, 3.5, 17, 17, 4.5))
      ..line(_poly([10, 4.5, 8.5, 19.5]))
      ..line(_poly([15.5, 4.5, 14, 19.5]))
      ..line(_poly([4.5, 9, 19.5, 9]))
      ..line(_poly([4.5, 15, 19.5, 15]));
  }

  /// A sound: a waveform.
  static void sound(DuoPen pen) {
    pen
      ..tone(_circle(12, 12, 9))
      ..line(_poly([4, 10.5, 4, 13.5]))
      ..line(_poly([8, 7, 8, 17]))
      ..line(_poly([12, 9.5, 12, 14.5]))
      ..line(_poly([16, 5, 16, 19]))
      ..line(_poly([20, 10.5, 20, 13.5]));
  }

  /// A board: a folder.
  static void board(DuoPen pen) {
    pen.shape(
      _poly([
        3.5,
        6,
        9.5,
        6,
        11.5,
        8.5,
        20.5,
        8.5,
        20.5,
        18.5,
        3.5,
        18.5,
      ], close: true),
    );
  }

  // ── Moving around ───────────────────────────────────────────────────────

  static void search(DuoPen pen) {
    pen
      ..shape(_circle(10.5, 10.5, 6))
      ..line(_poly([15, 15, 20, 20]));
  }

  /// A search that found nothing.
  static void searchOff(DuoPen pen) {
    search(pen);
    pen
      ..line(_poly([8.6, 8.6, 12.4, 12.4]))
      ..line(_poly([12.4, 8.6, 8.6, 12.4]));
  }

  /// Settings: two sliders.
  static void settings(DuoPen pen) {
    pen
      ..line(_poly([4, 8, 6.5, 8]))
      ..line(_poly([11.5, 8, 20, 8]))
      ..line(_poly([4, 16, 12.5, 16]))
      ..line(_poly([17.5, 16, 20, 16]))
      ..shape(_circle(9, 8, 2.5))
      ..shape(_circle(15, 16, 2.5));
  }

  static void back(DuoPen pen) {
    pen
      ..line(_poly([5, 12, 19.5, 12]))
      ..line(_poly([11, 6, 5, 12, 11, 18]));
  }

  /// Leads somewhere: the end of a row.
  static void chevron(DuoPen pen) =>
      pen.line(_poly([9.5, 6.5, 15, 12, 9.5, 17.5]));

  static void more(DuoPen pen) {
    pen
      ..dot(12, 5.5, 1.4)
      ..dot(12, 12, 1.4)
      ..dot(12, 18.5, 1.4);
  }

  static void close(DuoPen pen) {
    pen
      ..line(_poly([6, 6, 18, 18]))
      ..line(_poly([18, 6, 6, 18]));
  }

  static void add(DuoPen pen) {
    pen
      ..line(_poly([12, 5, 12, 19]))
      ..line(_poly([5, 12, 19, 12]));
  }

  /// Done, chosen, all clear.
  static void check(DuoPen pen) {
    pen
      ..tone(_circle(12, 12, 8.5))
      ..line(_poly([7.5, 12.5, 10.5, 15.5, 16.5, 9]));
  }

  // ── Media ───────────────────────────────────────────────────────────────

  /// Pictures: a landscape in a frame.
  static void photos(DuoPen pen) {
    pen
      ..shape(_photoFrame)
      ..line(_circle(8.5, 9.5, 1.5))
      ..line(_poly([4, 17, 9.5, 12.5, 13, 15.5, 16, 13, 20, 16.5]));
  }

  /// A picture that will not open.
  static void brokenImage(DuoPen pen) {
    pen
      ..shape(_photoFrame)
      ..line(_slash);
  }

  static void videoOff(DuoPen pen) {
    pen
      ..shape(_box(3.5, 7, 12, 10, 2.5))
      ..line(_poly([15.5, 11, 20.5, 8, 20.5, 16, 15.5, 13]))
      ..line(_slash);
  }

  static void play(DuoPen pen) =>
      pen.shape(_poly([8, 5.5, 18.5, 12, 8, 18.5], close: true));

  static void stop(DuoPen pen) => pen.shape(_box(6.5, 6.5, 11, 11, 2.5));

  /// Open to the whole screen.
  static void expand(DuoPen pen) {
    pen
      ..line(_poly([4.5, 9, 4.5, 4.5, 9, 4.5]))
      ..line(_poly([15, 4.5, 19.5, 4.5, 19.5, 9]))
      ..line(_poly([19.5, 15, 19.5, 19.5, 15, 19.5]))
      ..line(_poly([9, 19.5, 4.5, 19.5, 4.5, 15]));
  }

  /// Back from the whole screen.
  static void collapse(DuoPen pen) {
    pen
      ..line(_poly([9, 4.5, 9, 9, 4.5, 9]))
      ..line(_poly([15, 4.5, 15, 9, 19.5, 9]))
      ..line(_poly([19.5, 15, 15, 15, 15, 19.5]))
      ..line(_poly([4.5, 15, 9, 15, 9, 19.5]));
  }

  // ── Doing things to a meme ──────────────────────────────────────────────

  /// Share: an arrow up out of a box.
  static void share(DuoPen pen) {
    pen
      ..tone(_box(6, 10, 12, 10, 1.5))
      ..line(_poly([9, 10, 6, 10, 6, 20, 18, 20, 18, 10, 15, 10]))
      ..line(_poly([12, 14.5, 12, 3.5]))
      ..line(_poly([8.5, 7, 12, 3.5, 15.5, 7]));
  }

  /// Send to a chat: a speech bubble with a message inside.
  static void chat(DuoPen pen) {
    pen
      ..shape(_circle(12.5, 11.5, 8))
      ..line(_poly([5.6, 15.6, 4, 20, 8.6, 18.5]))
      ..line(_poly([9.5, 10, 15.5, 10]))
      ..line(_poly([9.5, 13.5, 13.5, 13.5]));
  }

  /// A sticker: a face on a square with one corner peeling.
  static void sticker(DuoPen pen) {
    pen
      ..shape(
        _poly([
          4.5,
          4.5,
          19.5,
          4.5,
          19.5,
          13,
          13,
          19.5,
          4.5,
          19.5,
        ], close: true),
      )
      ..line(_poly([19.5, 13, 13, 13, 13, 19.5]))
      ..dot(9, 9.3)
      ..dot(14.5, 9.3)
      ..line(
        Path()
          ..moveTo(8.3, 12.6)
          ..quadraticBezierTo(9.6, 14.6, 11.6, 14),
      );
  }

  static void copy(DuoPen pen) {
    pen
      ..line(_poly([6, 15.5, 4.5, 15.5, 4.5, 4.5, 15.5, 4.5, 15.5, 6]))
      ..shape(_box(8.5, 8.5, 11.5, 11.5, 2.5));
  }

  static void edit(DuoPen pen) {
    pen
      ..shape(
        _poly([5, 19, 5.8, 15.2, 15.8, 5.2, 18.8, 8.2, 8.8, 18.2], close: true),
      )
      ..line(_poly([13.8, 7.2, 16.8, 10.2]));
  }

  static void trash(DuoPen pen) {
    final bin = _poly([6.5, 7, 7.3, 19.5, 16.7, 19.5, 17.5, 7]);
    pen
      ..tone(bin)
      ..line(bin)
      ..line(_poly([4.5, 7, 19.5, 7]))
      ..line(_poly([9.5, 7, 9.5, 4.5, 14.5, 4.5, 14.5, 7]))
      ..line(_poly([10.3, 11, 10.3, 16]))
      ..line(_poly([13.7, 11, 13.7, 16]));
  }

  /// Leaves: out of the gallery, or out of the vault.
  static void moveOut(DuoPen pen) {
    pen
      ..shape(_box(3.5, 6.5, 11, 11, 2.5))
      ..line(_poly([10, 12, 20.5, 12]))
      ..line(_poly([17.5, 9, 20.5, 12, 17.5, 15]));
  }

  /// For a while: a stopwatch.
  static void timer(DuoPen pen) {
    pen
      ..shape(_circle(12, 13.5, 7))
      ..line(_poly([12, 13.5, 12, 9.5]))
      ..line(_poly([10, 3.5, 14, 3.5]))
      ..line(_poly([17.5, 7.5, 18.8, 6.2]));
  }

  /// Read the words on a picture: a page of text.
  static void text(DuoPen pen) {
    pen
      ..shape(
        _poly([6, 3.5, 14, 3.5, 18.5, 8, 18.5, 20.5, 6, 20.5], close: true),
      )
      ..line(_poly([14, 3.5, 14, 8, 18.5, 8]))
      ..line(_poly([9, 12, 15.5, 12]))
      ..line(_poly([9, 16, 13.5, 16]));
  }

  static void send(DuoPen pen) {
    pen
      ..shape(
        _poly([20.5, 3.5, 3.5, 10.5, 10.5, 13.5, 13.5, 20.5], close: true),
      )
      ..line(_poly([10.5, 13.5, 20.5, 3.5]));
  }

  // ── Looking after the vault ─────────────────────────────────────────────

  static void download(DuoPen pen) {
    pen
      ..tone(_box(4.5, 15.5, 15, 4, 1))
      ..line(_tray)
      ..line(_poly([12, 4, 12, 14.5]))
      ..line(_poly([7.5, 10.5, 12, 15, 16.5, 10.5]));
  }

  static void upload(DuoPen pen) {
    pen
      ..tone(_box(4.5, 15.5, 15, 4, 1))
      ..line(_tray)
      ..line(_poly([12, 15, 12, 4.5]))
      ..line(_poly([7.5, 8.5, 12, 4, 16.5, 8.5]));
  }

  /// Backed up.
  static void cloud(DuoPen pen) => pen.shape(_cloud);

  /// Not backed up.
  static void cloudOff(DuoPen pen) {
    pen
      ..shape(_cloud)
      ..line(_slash);
  }

  /// Checking, refreshing.
  static void sync(DuoPen pen) {
    pen
      ..tone(_circle(12, 12, 7.5))
      ..line(_arc(12, 12, 7.5, -160, 150))
      ..line(_arc(12, 12, 7.5, 20, 150))
      ..line(_poly([19.8, 6.6, 19.4, 10.7, 15.4, 10.1]))
      ..line(_poly([4.2, 17.4, 4.6, 13.3, 8.6, 13.9]));
  }

  /// Storage: a pie with one slice picked out.
  static void storage(DuoPen pen) {
    final slice = Path()
      ..moveTo(12, 12)
      ..lineTo(12, 3.5)
      ..arcToPoint(const Offset(20.5, 12), radius: const Radius.circular(8.5))
      ..close();
    pen
      ..line(_circle(12, 12, 8.5))
      ..shape(slice);
  }

  /// A meme with no tags: a label, struck through.
  static void untagged(DuoPen pen) {
    pen
      ..shape(_poly([4, 4, 12, 4, 20.5, 12.5, 12.5, 20.5, 4, 12], close: true))
      ..dot(8, 8)
      ..line(_poly([6.5, 20.5, 20.5, 6.5]));
  }

  /// The same file twice.
  static void duplicates(DuoPen pen) => copy(pen);

  /// Still on the phone, outside the vault.
  static void phone(DuoPen pen) {
    pen
      ..shape(_box(7, 3, 10, 18, 2.5))
      ..line(_poly([10.5, 17.5, 13.5, 17.5]));
  }

  static void clock(DuoPen pen) {
    pen
      ..shape(_circle(12, 12, 8.5))
      ..line(_poly([12, 7.5, 12, 12, 15, 14]));
  }

  /// Kept safe: a shield with a check.
  static void shield(DuoPen pen) {
    pen
      ..shape(
        _poly([
          12,
          3.5,
          19,
          6.5,
          19,
          12.5,
          12,
          20.5,
          5,
          12.5,
          5,
          6.5,
        ], close: true),
      )
      ..line(_poly([9, 12, 11.3, 14.3, 15.2, 9.8]));
  }

  static void lock(DuoPen pen) {
    pen
      ..shape(_box(5, 10.5, 14, 10, 2.5))
      ..line(
        Path()
          ..moveTo(8.5, 10.5)
          ..lineTo(8.5, 7.5)
          ..arcToPoint(
            const Offset(15.5, 7.5),
            radius: const Radius.circular(3.5),
          )
          ..lineTo(15.5, 10.5),
      )
      ..dot(12, 15.5);
  }

  // ── The app and its people ──────────────────────────────────────────────

  static void info(DuoPen pen) {
    pen
      ..shape(_circle(12, 12, 8.5))
      ..line(_poly([12, 11, 12, 16.5]))
      ..dot(12, 7.8);
  }

  /// Something went wrong.
  static void alert(DuoPen pen) {
    pen
      ..shape(_circle(12, 12, 8.5))
      ..line(_poly([12, 7.5, 12, 13]))
      ..dot(12, 16.2);
  }

  /// The tutorial: an open book.
  static void learn(DuoPen pen) {
    pen
      ..shape(
        _poly([12, 7, 4, 5, 4, 17.5, 12, 19.5, 20, 17.5, 20, 5], close: true),
      )
      ..line(_poly([12, 7, 12, 19.5]));
  }

  /// The website.
  static void globe(DuoPen pen) {
    pen
      ..shape(_circle(12, 12, 8.5))
      ..line(_poly([3.5, 12, 20.5, 12]))
      ..line(Path()..addOval(const Rect.fromLTWH(8.2, 3.5, 7.6, 17)));
  }

  /// Source code.
  static void code(DuoPen pen) {
    pen
      ..tone(_circle(12, 12, 9))
      ..line(_poly([8.5, 7.5, 4, 12, 8.5, 16.5]))
      ..line(_poly([15.5, 7.5, 20, 12, 15.5, 16.5]))
      ..line(_poly([13.3, 5.5, 10.7, 18.5]));
  }

  static void mail(DuoPen pen) {
    pen
      ..shape(_box(3.5, 5.5, 17, 13, 2.5))
      ..line(_poly([4, 7, 12, 13, 20, 7]));
  }

  /// Feedback: a speech bubble with a few words in it.
  static void feedback(DuoPen pen) {
    pen
      ..shape(_box(3.5, 4.5, 17, 12.5, 3))
      ..line(_poly([8, 17, 8, 20.5, 12, 17]))
      ..line(_poly([7.5, 9, 16.5, 9]))
      ..line(_poly([7.5, 12.5, 13, 12.5]));
  }

  /// A professional profile.
  static void briefcase(DuoPen pen) {
    pen
      ..shape(_box(3.5, 8, 17, 11.5, 2.5))
      ..line(_poly([9, 8, 9, 5, 15, 5, 15, 8]))
      ..line(_poly([3.5, 13, 20.5, 13]));
  }

  /// Every icon with its name, for the specimen sheet.
  static const all = <(String, DuoGlyph)>[
    ('vault', vault),
    ('tag', tag),
    ('sound', sound),
    ('board', board),
    ('search', search),
    ('searchOff', searchOff),
    ('settings', settings),
    ('back', back),
    ('chevron', chevron),
    ('more', more),
    ('close', close),
    ('add', add),
    ('check', check),
    ('photos', photos),
    ('brokenImage', brokenImage),
    ('videoOff', videoOff),
    ('play', play),
    ('stop', stop),
    ('expand', expand),
    ('collapse', collapse),
    ('share', share),
    ('chat', chat),
    ('sticker', sticker),
    ('copy', copy),
    ('edit', edit),
    ('trash', trash),
    ('moveOut', moveOut),
    ('timer', timer),
    ('text', text),
    ('send', send),
    ('download', download),
    ('upload', upload),
    ('cloud', cloud),
    ('cloudOff', cloudOff),
    ('sync', sync),
    ('storage', storage),
    ('untagged', untagged),
    ('phone', phone),
    ('clock', clock),
    ('shield', shield),
    ('lock', lock),
    ('info', info),
    ('alert', alert),
    ('learn', learn),
    ('globe', globe),
    ('code', code),
    ('mail', mail),
    ('feedback', feedback),
    ('briefcase', briefcase),
  ];
}
