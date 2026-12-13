import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter/widgets.dart';

/// Card/button surface with Style 1B ink border and crisp hard-edge offset.
class SketchSurface extends StatelessWidget {
  const SketchSurface({
    super.key,
    required this.child,
    this.backgroundColor = AppColors.surface,
    this.borderColor = AppColors.ink,
    this.offsetColor = AppColors.sketchOffsetMuted,
    this.borderRadius = AppRadius.md,
    this.borderWidth = AppBorders.inkWidth,
    this.showOffset = true,
    this.padding,
  });

  final Widget child;
  final Color backgroundColor;
  final Color borderColor;
  final Color offsetColor;
  final double borderRadius;
  final double borderWidth;
  final bool showOffset;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: showOffset
            ? [
                BoxShadow(
                  color: offsetColor,
                  offset: AppBorders.sketchOffset,
                  blurRadius: 0,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}
