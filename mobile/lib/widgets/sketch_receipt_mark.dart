import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter/widgets.dart';

/// Minimal geometric receipt emblem representing the Bonkuin brand mark.
class SketchReceiptMark extends StatelessWidget {
  const SketchReceiptMark({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _SketchReceiptMarkPainter()),
      ),
    );
  }
}

class _SketchReceiptMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = AppColors.accentSoft
      ..style = PaintingStyle.fill;

    final inkPaint = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final receipt = Path()
      ..moveTo(w * 0.2, h * 0.12)
      ..lineTo(w * 0.8, h * 0.12)
      ..lineTo(w * 0.8, h * 0.88)
      ..lineTo(w * 0.65, h * 0.78)
      ..lineTo(w * 0.5, h * 0.88)
      ..lineTo(w * 0.35, h * 0.78)
      ..lineTo(w * 0.2, h * 0.88)
      ..close();

    canvas.drawPath(receipt, fillPaint);
    canvas.drawPath(receipt, inkPaint);

    final accentStroke = Paint()
      ..color = AppColors.accentPressed
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.34, h * 0.36),
      Offset(w * 0.66, h * 0.36),
      accentStroke,
    );
    canvas.drawLine(
      Offset(w * 0.34, h * 0.54),
      Offset(w * 0.56, h * 0.54),
      inkPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
