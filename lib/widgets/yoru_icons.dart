// SPDX-License-Identifier: GPL-3.0-only
// Vector paths reproduced from OpenRecorder (RecorderIcons.kt) and MIUIX 0.9.3 (MiuixIcons.Basic).

import 'package:material_ui/material_ui.dart';

enum YoruIconKind {
  back,
  share,
  play,
  settings,
  others,
  recordings,
  check,
  selectAll,
  allSelected,
  delete,
  close,
  sort,
  arrowRight,
  arrowUpDown,
  miuixCheck,
  search,
  searchCleanup,
  home,
  library,
}

/// Renders exact OpenRecorder / MIUIX custom vector icons at crisp pixel alignment.
class YoruIcon extends StatelessWidget {
  const YoruIcon(
    this.kind, {
    super.key,
    this.size = 24,
    this.width,
    this.height,
    this.color,
    this.mirrorInRtl = false,
  });

  final YoruIconKind kind;
  final double size;
  final double? width;
  final double? height;
  final Color? color;
  final bool mirrorInRtl;

  @override
  Widget build(BuildContext context) {
    final Color resolvedColor =
        color ?? IconTheme.of(context).color ?? Colors.black;
    final bool rtl =
        mirrorInRtl && Directionality.of(context) == TextDirection.rtl;

    final double w =
        width ??
        switch (kind) {
          YoruIconKind.arrowRight || YoruIconKind.arrowUpDown => 10,
          YoruIconKind.miuixCheck => 26,
          YoruIconKind.search || YoruIconKind.searchCleanup => 20,
          _ => size,
        };
    final double h =
        height ??
        switch (kind) {
          YoruIconKind.arrowRight || YoruIconKind.arrowUpDown => 16,
          YoruIconKind.miuixCheck => 26,
          YoruIconKind.search || YoruIconKind.searchCleanup => 20,
          _ => size,
        };

    Widget painter = CustomPaint(
      size: Size(w, h),
      painter: _YoruIconPainter(kind: kind, color: resolvedColor),
    );
    if (rtl) {
      painter = Transform.scale(scaleX: -1, scaleY: 1, child: painter);
    }
    return painter;
  }
}

class _YoruIconPainter extends CustomPainter {
  const _YoruIconPainter({required this.kind, required this.color});

  final YoruIconKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final (double vw, double vh) = switch (kind) {
      YoruIconKind.arrowRight || YoruIconKind.arrowUpDown => (10.0, 16.0),
      YoruIconKind.miuixCheck => (56.0, 56.0),
      YoruIconKind.search || YoruIconKind.searchCleanup => (20.0, 20.0),
      _ => (24.0, 24.0),
    };

    canvas.save();
    canvas.scale(size.width / vw, size.height / vh);

    switch (kind) {
      case YoruIconKind.back:
        final Path p = Path()
          ..moveTo(20, 11)
          ..lineTo(7.83, 11)
          ..lineTo(13.42, 5.41)
          ..lineTo(12, 4)
          ..lineTo(4, 12)
          ..lineTo(12, 20)
          ..lineTo(13.42, 18.59)
          ..lineTo(7.83, 13)
          ..lineTo(20, 13)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.share:
        final Path p = Path()
          ..moveTo(6, 11)
          ..lineTo(18, 4)
          ..lineTo(19, 6)
          ..lineTo(8, 12)
          ..lineTo(19, 18)
          ..lineTo(18, 20)
          ..lineTo(6, 13)
          ..close();
        for (final (double x, double y) in const <(double, double)>[
          (6, 12),
          (18, 5),
          (18, 19),
        ]) {
          p
            ..moveTo(x + 3, y)
            ..cubicTo(x + 3, y + 1.66, x + 1.66, y + 3, x, y + 3)
            ..cubicTo(x - 1.66, y + 3, x - 3, y + 1.66, x - 3, y)
            ..cubicTo(x - 3, y - 1.66, x - 1.66, y - 3, x, y - 3)
            ..cubicTo(x + 1.66, y - 3, x + 3, y - 1.66, x + 3, y)
            ..close();
        }
        canvas.drawPath(p, paint);

      case YoruIconKind.play:
        final Path p = Path()
          ..moveTo(8, 5)
          ..lineTo(19, 12)
          ..lineTo(8, 19)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.settings:
        final Path p = Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(19.43, 12.98)
          ..cubicTo(19.47, 12.66, 19.5, 12.33, 19.5, 12)
          ..cubicTo(19.5, 11.67, 19.48, 11.34, 19.43, 11.02)
          ..lineTo(21.54, 9.37)
          ..cubicTo(21.73, 9.22, 21.78, 8.95, 21.66, 8.73)
          ..lineTo(19.66, 5.27)
          ..cubicTo(19.54, 5.05, 19.29, 4.96, 19.06, 5.05)
          ..lineTo(16.57, 6.05)
          ..cubicTo(16.05, 5.65, 15.49, 5.32, 14.88, 5.07)
          ..lineTo(14.5, 2.42)
          ..cubicTo(14.47, 2.18, 14.25, 2, 14, 2)
          ..lineTo(10, 2)
          ..cubicTo(9.75, 2, 9.54, 2.18, 9.51, 2.42)
          ..lineTo(9.13, 5.07)
          ..cubicTo(8.52, 5.32, 7.95, 5.66, 7.44, 6.05)
          ..lineTo(4.95, 5.05)
          ..cubicTo(4.72, 4.97, 4.47, 5.05, 4.35, 5.27)
          ..lineTo(2.35, 8.73)
          ..cubicTo(2.22, 8.95, 2.28, 9.22, 2.47, 9.37)
          ..lineTo(4.58, 11.02)
          ..cubicTo(4.54, 11.34, 4.51, 11.68, 4.51, 12)
          ..cubicTo(4.51, 12.32, 4.53, 12.66, 4.58, 12.98)
          ..lineTo(2.47, 14.63)
          ..cubicTo(2.28, 14.78, 2.23, 15.05, 2.35, 15.27)
          ..lineTo(4.35, 18.73)
          ..cubicTo(4.47, 18.95, 4.72, 19.04, 4.95, 18.95)
          ..lineTo(7.44, 17.95)
          ..cubicTo(7.96, 18.35, 8.52, 18.68, 9.13, 18.93)
          ..lineTo(9.51, 21.58)
          ..cubicTo(9.54, 21.82, 9.75, 22, 10, 22)
          ..lineTo(14, 22)
          ..cubicTo(14.25, 22, 14.46, 21.82, 14.49, 21.58)
          ..lineTo(14.87, 18.93)
          ..cubicTo(15.48, 18.68, 16.05, 18.35, 16.56, 17.95)
          ..lineTo(19.05, 18.95)
          ..cubicTo(19.28, 19.03, 19.53, 18.95, 19.65, 18.73)
          ..lineTo(21.65, 15.27)
          ..cubicTo(21.77, 15.05, 21.72, 14.78, 21.53, 14.63)
          ..lineTo(19.42, 12.98)
          ..close()
          ..moveTo(12, 8.5)
          ..cubicTo(13.93, 8.5, 15.5, 10.07, 15.5, 12)
          ..cubicTo(15.5, 13.93, 13.93, 15.5, 12, 15.5)
          ..cubicTo(10.07, 15.5, 8.5, 13.93, 8.5, 12)
          ..cubicTo(8.5, 10.07, 10.07, 8.5, 12, 8.5)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.others:
        final Path p = Path();
        for (final double x in const <double>[5, 12, 19]) {
          p
            ..moveTo(x + 2, 12)
            ..cubicTo(x + 2, 13.1, x + 1.1, 14, x, 14)
            ..cubicTo(x - 1.1, 14, x - 2, 13.1, x - 2, 12)
            ..cubicTo(x - 2, 10.9, x - 1.1, 10, x, 10)
            ..cubicTo(x + 1.1, 10, x + 2, 10.9, x + 2, 12)
            ..close();
        }
        canvas.drawPath(p, paint);

      case YoruIconKind.recordings:
        final Path p = Path()
          ..moveTo(3, 4)
          ..lineTo(21, 4)
          ..lineTo(21, 6)
          ..lineTo(3, 6)
          ..close()
          ..moveTo(3, 18)
          ..lineTo(21, 18)
          ..lineTo(21, 20)
          ..lineTo(3, 20)
          ..close()
          ..moveTo(3, 6)
          ..lineTo(5, 6)
          ..lineTo(5, 18)
          ..lineTo(3, 18)
          ..close()
          ..moveTo(19, 6)
          ..lineTo(21, 6)
          ..lineTo(21, 18)
          ..lineTo(19, 18)
          ..close()
          ..moveTo(10, 8)
          ..lineTo(16, 12)
          ..lineTo(10, 16)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.check:
        final Path p = Path()
          ..moveTo(9.2, 16.6)
          ..lineTo(4.6, 12)
          ..lineTo(6, 10.6)
          ..lineTo(9.2, 13.8)
          ..lineTo(18, 5)
          ..lineTo(19.4, 6.4)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.selectAll:
      case YoruIconKind.allSelected:
        final bool selected = kind == YoruIconKind.allSelected;
        final Path outer = Path()
          ..moveTo(6, 2)
          ..lineTo(16, 2)
          ..cubicTo(18.21, 2, 20, 3.79, 20, 6)
          ..lineTo(20, 7)
          ..lineTo(18, 7)
          ..lineTo(18, 6)
          ..cubicTo(18, 4.9, 17.1, 4, 16, 4)
          ..lineTo(6, 4)
          ..cubicTo(4.9, 4, 4, 4.9, 4, 6)
          ..lineTo(4, 16)
          ..cubicTo(4, 17.1, 4.9, 18, 6, 18)
          ..lineTo(7, 18)
          ..lineTo(7, 20)
          ..lineTo(6, 20)
          ..cubicTo(3.79, 20, 2, 18.21, 2, 16)
          ..lineTo(2, 6)
          ..cubicTo(2, 3.79, 3.79, 2, 6, 2)
          ..close();
        canvas.drawPath(outer, paint);

        final Path box = Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(10, 6)
          ..lineTo(18, 6)
          ..cubicTo(20.21, 6, 22, 7.79, 22, 10)
          ..lineTo(22, 18)
          ..cubicTo(22, 20.21, 20.21, 22, 18, 22)
          ..lineTo(10, 22)
          ..cubicTo(7.79, 22, 6, 20.21, 6, 18)
          ..lineTo(6, 10)
          ..cubicTo(6, 7.79, 7.79, 6, 10, 6)
          ..close();
        if (selected) {
          box
            ..moveTo(12.5, 17.5)
            ..lineTo(9, 14)
            ..lineTo(10.5, 12.5)
            ..lineTo(12.5, 14.5)
            ..lineTo(17.5, 9.5)
            ..lineTo(19, 11)
            ..close();
        } else {
          box
            ..moveTo(10, 8)
            ..cubicTo(8.9, 8, 8, 8.9, 8, 10)
            ..lineTo(8, 18)
            ..cubicTo(8, 19.1, 8.9, 20, 10, 20)
            ..lineTo(18, 20)
            ..cubicTo(19.1, 20, 20, 19.1, 20, 18)
            ..lineTo(20, 10)
            ..cubicTo(20, 8.9, 19.1, 8, 18, 8)
            ..close();
        }
        canvas.drawPath(box, paint);

      case YoruIconKind.delete:
        final Path p = Path()
          ..moveTo(5, 5)
          ..lineTo(19, 5)
          ..lineTo(19, 7)
          ..lineTo(5, 7)
          ..close()
          ..moveTo(9, 3)
          ..lineTo(15, 3)
          ..lineTo(15, 5)
          ..lineTo(9, 5)
          ..close()
          ..moveTo(7, 7)
          ..lineTo(9, 7)
          ..lineTo(9, 19)
          ..lineTo(15, 19)
          ..lineTo(15, 7)
          ..lineTo(17, 7)
          ..lineTo(17, 19)
          ..cubicTo(17, 20.1, 16.1, 21, 15, 21)
          ..lineTo(9, 21)
          ..cubicTo(7.9, 21, 7, 20.1, 7, 19)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.close:
        final Path p = Path()
          ..moveTo(6.4, 5)
          ..lineTo(12, 10.6)
          ..lineTo(17.6, 5)
          ..lineTo(19, 6.4)
          ..lineTo(13.4, 12)
          ..lineTo(19, 17.6)
          ..lineTo(17.6, 19)
          ..lineTo(12, 13.4)
          ..lineTo(6.4, 19)
          ..lineTo(5, 17.6)
          ..lineTo(10.6, 12)
          ..lineTo(5, 6.4)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.sort:
        final Path p = Path()
          ..moveTo(3, 6)
          ..lineTo(21, 6)
          ..lineTo(21, 8)
          ..lineTo(3, 8)
          ..close()
          ..moveTo(3, 11)
          ..lineTo(15, 11)
          ..lineTo(15, 13)
          ..lineTo(3, 13)
          ..close()
          ..moveTo(3, 16)
          ..lineTo(9, 16)
          ..lineTo(9, 18)
          ..lineTo(3, 18)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.arrowRight:
        final Path p = Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(1.65, 1.469)
          ..cubicTo(1.929, 1.19, 2.381, 1.19, 2.66, 1.469)
          ..lineTo(8.721, 7.53)
          ..cubicTo(9.0, 7.809, 9.0, 8.261, 8.721, 8.54)
          ..lineTo(2.66, 14.601)
          ..cubicTo(2.381, 14.88, 1.929, 14.88, 1.65, 14.601)
          ..cubicTo(1.371, 14.322, 1.371, 13.87, 1.65, 13.591)
          ..lineTo(7.205, 8.035)
          ..lineTo(1.65, 2.479)
          ..cubicTo(1.371, 2.2, 1.371, 1.748, 1.65, 1.469)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.arrowUpDown:
        final Path p = Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(2.397, 4.7384)
          ..lineTo(4.5688, 2.5665)
          ..lineTo(5.0075, 2.1278)
          ..lineTo(5.4266, 2.5469)
          ..lineTo(7.5985, 4.7187)
          ..lineTo(8.531, 5.6512)
          ..cubicTo(8.8282, 5.9485, 9.3102, 5.9485, 9.6075, 5.6512)
          ..cubicTo(9.9047, 5.354, 9.9047, 4.872, 9.6075, 4.5747)
          ..lineTo(8.675, 3.6423)
          ..lineTo(6.5031, 1.4704)
          ..lineTo(5.5706, 0.5379)
          ..cubicTo(5.3595, 0.3267, 5.0551, 0.2656, 4.7899, 0.3544)
          ..cubicTo(4.6561, 0.3855, 4.5291, 0.4532, 4.4248, 0.5575)
          ..lineTo(3.4924, 1.49)
          ..lineTo(1.3205, 3.6619)
          ..lineTo(0.388, 4.5943)
          ..cubicTo(0.0907, 4.8916, 0.0907, 5.3736, 0.388, 5.6708)
          ..cubicTo(0.6853, 5.9681, 1.1672, 5.9681, 1.4645, 5.6708)
          ..lineTo(2.397, 4.7384)
          ..close()
          ..moveTo(2.397, 11.257)
          ..lineTo(4.5688, 13.4289)
          ..lineTo(5.0075, 13.8675)
          ..lineTo(5.4266, 13.4485)
          ..lineTo(7.5985, 11.2766)
          ..lineTo(8.531, 10.3441)
          ..cubicTo(8.8282, 10.0468, 9.3102, 10.0468, 9.6075, 10.3441)
          ..cubicTo(9.9047, 10.6414, 9.9047, 11.1233, 9.6075, 11.4206)
          ..lineTo(8.675, 12.3531)
          ..lineTo(6.5031, 14.525)
          ..lineTo(5.5706, 15.4574)
          ..cubicTo(5.3594, 15.6686, 5.0551, 15.7298, 4.7899, 15.6409)
          ..cubicTo(4.6561, 15.6098, 4.5291, 15.5421, 4.4248, 15.4378)
          ..lineTo(3.4924, 14.5053)
          ..lineTo(1.3205, 12.3335)
          ..lineTo(0.388, 11.401)
          ..cubicTo(0.0907, 11.1037, 0.0907, 10.6217, 0.388, 10.3245)
          ..cubicTo(0.6853, 10.0272, 1.1672, 10.0272, 1.4645, 10.3245)
          ..lineTo(2.397, 11.257)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.miuixCheck:
        final Path p = Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(46.8171, 18.1514)
          ..cubicTo(48.0496, 16.6624, 47.8417, 14.4561, 46.3527, 13.2235)
          ..cubicTo(44.8636, 11.991, 42.6573, 12.1989, 41.4247, 13.6879)
          ..lineTo(22.9535, 36.0031)
          ..lineTo(13.4007, 26.4502)
          ..cubicTo(12.0338, 25.0833, 9.8177, 25.0833, 8.4509, 26.4502)
          ..cubicTo(7.0841, 27.817, 7.0841, 30.0331, 8.4509, 31.3999)
          ..lineTo(20.7077, 43.6567)
          ..cubicTo(21.7243, 44.6733, 23.2108, 44.9338, 24.4682, 44.4381)
          ..cubicTo(25.0159, 44.2302, 25.5189, 43.8818, 25.9192, 43.3982)
          ..lineTo(46.8171, 18.1514)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.search:
        final Path p = Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(12.572, 13.379)
          ..cubicTo(11.541, 14.183, 10.244, 14.662, 8.835, 14.662)
          ..cubicTo(5.477, 14.662, 2.754, 11.94, 2.754, 8.581)
          ..cubicTo(2.754, 5.223, 5.477, 2.5, 8.835, 2.5)
          ..cubicTo(12.194, 2.5, 14.916, 5.223, 14.916, 8.581)
          ..cubicTo(14.916, 9.99, 14.437, 11.287, 13.633, 12.318)
          ..lineTo(17.464, 16.149)
          ..cubicTo(17.563, 16.248, 17.612, 16.297, 17.645, 16.346)
          ..cubicTo(17.78, 16.548, 17.78, 16.811, 17.645, 17.013)
          ..cubicTo(17.612, 17.062, 17.563, 17.111, 17.464, 17.21)
          ..cubicTo(17.366, 17.308, 17.316, 17.358, 17.267, 17.39)
          ..cubicTo(17.065, 17.525, 16.802, 17.525, 16.601, 17.39)
          ..cubicTo(16.551, 17.358, 16.502, 17.308, 16.403, 17.21)
          ..lineTo(12.572, 13.379)
          ..close()
          ..moveTo(13.416, 8.581)
          ..cubicTo(13.416, 11.111, 11.365, 13.162, 8.835, 13.162)
          ..cubicTo(6.305, 13.162, 4.254, 11.111, 4.254, 8.581)
          ..cubicTo(4.254, 6.051, 6.305, 4, 8.835, 4)
          ..cubicTo(11.365, 4, 13.416, 6.051, 13.416, 8.581)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.searchCleanup:
        final Path p = Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(10, 2)
          ..cubicTo(14.418, 2, 18, 5.582, 18, 10)
          ..cubicTo(18, 14.418, 14.418, 18, 10, 18)
          ..cubicTo(5.582, 18, 2, 14.418, 2, 10)
          ..cubicTo(2, 5.582, 5.582, 2, 10, 2)
          ..close()
          ..moveTo(7.17, 6.46)
          ..lineTo(10, 9.29)
          ..lineTo(12.83, 6.46)
          ..lineTo(13.54, 7.17)
          ..lineTo(10.71, 10)
          ..lineTo(13.54, 12.83)
          ..lineTo(12.83, 13.54)
          ..lineTo(10, 10.71)
          ..lineTo(7.17, 13.54)
          ..lineTo(6.46, 12.83)
          ..lineTo(9.29, 10)
          ..lineTo(6.46, 7.17)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.home:
        final Path p = Path()
          ..moveTo(12, 3)
          ..lineTo(3, 10.5)
          ..lineTo(5.2, 10.5)
          ..lineTo(5.2, 20)
          ..lineTo(10, 20)
          ..lineTo(10, 14)
          ..lineTo(14, 14)
          ..lineTo(14, 20)
          ..lineTo(18.8, 20)
          ..lineTo(18.8, 10.5)
          ..lineTo(21, 10.5)
          ..close();
        canvas.drawPath(p, paint);

      case YoruIconKind.library:
        final Path p = Path()
          ..moveTo(4, 5)
          ..lineTo(20, 5)
          ..lineTo(20, 7)
          ..lineTo(4, 7)
          ..close()
          ..moveTo(6, 2)
          ..lineTo(18, 2)
          ..lineTo(18, 4)
          ..lineTo(6, 4)
          ..close()
          ..moveTo(5, 8)
          ..lineTo(19, 8)
          ..cubicTo(20.1, 8, 21, 8.9, 21, 10)
          ..lineTo(21, 19)
          ..cubicTo(21, 20.1, 20.1, 21, 19, 21)
          ..lineTo(5, 21)
          ..cubicTo(3.9, 21, 3, 20.1, 3, 19)
          ..lineTo(3, 10)
          ..cubicTo(3, 8.9, 3.9, 8, 5, 8)
          ..close()
          ..moveTo(10, 11)
          ..lineTo(10, 18)
          ..lineTo(16, 14.5)
          ..close();
        p.fillType = PathFillType.evenOdd;
        canvas.drawPath(p, paint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_YoruIconPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}
