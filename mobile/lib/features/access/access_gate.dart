import 'package:bonkuin/features/access/access_controller.dart';
import 'package:bonkuin/features/access/access_screen.dart';
import 'package:bonkuin/features/access/access_state.dart';
import 'package:flutter/widgets.dart';

/// Lives above Navigator so pushed pages and dialogs are private while locked.
class AccessGate extends StatelessWidget {
  const AccessGate({super.key, required this.controller, required this.child});
  final AccessController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final locked = controller.mode != AccessMode.unlocked;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: locked,
          child: ExcludeSemantics(
            excluding: locked,
            child: AbsorbPointer(
              absorbing: locked,
              child: Offstage(offstage: locked, child: child),
            ),
          ),
        ),
        if (locked)
          Overlay.wrap(
            child: AccessScreen(
              key: ValueKey(controller.mode),
              controller: controller,
            ),
          ),
      ],
    );
  }
}
