import 'package:bonkuin/features/device_access/device_access_controller.dart';
import 'package:bonkuin/features/device_access/device_connection_screen.dart';
import 'package:flutter/widgets.dart';

class DeviceAccessGate extends StatelessWidget {
  const DeviceAccessGate({
    super.key,
    required this.controller,
    required this.child,
  });

  final DeviceAccessController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final connecting = controller.mode != DeviceAccessMode.ready;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: connecting,
          child: ExcludeSemantics(
            excluding: connecting,
            child: AbsorbPointer(
              absorbing: connecting,
              child: Offstage(offstage: connecting, child: child),
            ),
          ),
        ),
        if (connecting)
          Overlay.wrap(
            child: DeviceConnectionScreen(
              key: ValueKey(controller.mode),
              controller: controller,
            ),
          ),
      ],
    );
  }
}
