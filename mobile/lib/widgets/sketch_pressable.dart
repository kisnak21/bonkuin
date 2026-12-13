import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Tactile press wrapper with 0.97 scale, light haptic feedback, and reduced-motion support.
class SketchPressable extends StatefulWidget {
  const SketchPressable({
    super.key,
    this.child,
    required this.onTap,
    this.enabled = true,
    this.semanticLabel,
    this.isButton = true,
    this.pressedScale = AppDurations.pressScale,
    this.builder,
  }) : assert(child != null || builder != null);

  final Widget? child;
  final VoidCallback? onTap;
  final bool enabled;
  final String? semanticLabel;
  final bool isButton;
  final double pressedScale;
  final Widget Function(BuildContext context, bool isPressed)? builder;

  @override
  State<SketchPressable> createState() => _SketchPressableState();
}

class _SketchPressableState extends State<SketchPressable> {
  bool _isPressed = false;

  bool get _isInteractive => widget.enabled && widget.onTap != null;

  void _setPressed(bool value) {
    if (!_isInteractive || _isPressed == value) return;
    setState(() => _isPressed = value);
  }

  void _handleTap() {
    if (!_isInteractive) return;
    HapticFeedback.lightImpact();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations ? Duration.zero : AppDurations.fast;
    final scale = (_isPressed && _isInteractive && !disableAnimations)
        ? widget.pressedScale
        : 1.0;

    final content = widget.builder?.call(context, _isPressed) ?? widget.child!;

    return Semantics(
      container: widget.semanticLabel != null,
      button: widget.isButton,
      enabled: _isInteractive,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      child: MouseRegion(
        cursor: _isInteractive
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: _isInteractive ? _handleTap : null,
          child: AnimatedScale(
            scale: scale,
            duration: duration,
            curve: AppDurations.curve,
            child: content,
          ),
        ),
      ),
    );
  }
}
