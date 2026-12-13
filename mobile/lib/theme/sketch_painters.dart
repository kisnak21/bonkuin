import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter/widgets.dart';

/// Draws an organic highlighter stroke under the monthly expense total.
class HighlighterUnderlinePainter extends CustomPainter {
  const HighlighterUnderlinePainter({
    this.color = AppColors.accent,
    this.opacity = 0.55,
    this.strokeWidth = 7,
  });

  final Color color;
  final double opacity;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final yStart = size.height - strokeWidth * 0.6;
    final path = Path()
      ..moveTo(2, yStart)
      ..quadraticBezierTo(
        size.width * 0.48,
        yStart - 3.5,
        size.width - 2,
        yStart - 0.8,
      );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant HighlighterUnderlinePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.opacity != opacity ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Horizontal receipt-style dashed perforation divider.
class ReceiptPerforationDivider extends StatelessWidget {
  const ReceiptPerforationDivider({
    super.key,
    this.color = AppColors.sketchOffsetMuted,
    this.dashWidth = 5,
    this.dashSpace = 4,
    this.strokeWidth = 1.5,
    this.verticalPadding = 0,
  });

  final Color color;
  final double dashWidth;
  final double dashSpace;
  final double strokeWidth;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: SizedBox(
        height: strokeWidth,
        width: double.infinity,
        child: CustomPaint(
          painter: _DashedLinePainter(
            color: color,
            dashWidth: dashWidth,
            dashSpace: dashSpace,
            strokeWidth: strokeWidth,
          ),
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({
    required this.color,
    required this.dashWidth,
    required this.dashSpace,
    required this.strokeWidth,
  });

  final Color color;
  final double dashWidth;
  final double dashSpace;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    double x = 0;
    final y = size.height / 2;
    while (x < size.width) {
      final endX = (x + dashWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, y), Offset(endX, y), paint);
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashSpace != dashSpace ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
