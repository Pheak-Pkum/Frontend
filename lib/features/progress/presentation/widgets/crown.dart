import 'package:flutter/material.dart';

/// A small three-pointed crown, drawn rather than taken from an icon font.
class Crown extends StatelessWidget {
  const Crown({
    super.key,
    this.width = 34,
    this.color = const Color(0xFFFFC53D),
    this.shade = const Color(0xFFF59E0B),
  });

  final double width;
  final Color color;
  final Color shade;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(width, width * 0.78),
        painter: _CrownPainter(color, shade),
      ),
    );
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color, this.shade);

  final Color color;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = Paint()..color = color;

    final body = Path()
      ..moveTo(w * 0.06, h * 0.36)
      ..lineTo(w * 0.30, h * 0.62)
      ..lineTo(w * 0.50, h * 0.18)
      ..lineTo(w * 0.70, h * 0.62)
      ..lineTo(w * 0.94, h * 0.36)
      ..lineTo(w * 0.84, h * 0.90)
      ..lineTo(w * 0.16, h * 0.90)
      ..close();
    canvas.drawPath(body, fill);

    final tip = w * 0.08;
    canvas.drawCircle(Offset(w * 0.06, h * 0.30), tip, fill);
    canvas.drawCircle(Offset(w * 0.50, h * 0.12), tip, fill);
    canvas.drawCircle(Offset(w * 0.94, h * 0.30), tip, fill);

    canvas.drawRRect(
      RRect.fromLTRBR(
        w * 0.15,
        h * 0.78,
        w * 0.85,
        h * 0.94,
        Radius.circular(h * 0.06),
      ),
      Paint()..color = shade,
    );
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.shade != shade;
}
