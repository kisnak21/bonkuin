import 'dart:async';

import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/features/onboarding/first_use_guide.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Nested inside the PIN gate, so onboarding never bypasses the application lock.
class FirstUseGate extends StatefulWidget {
  const FirstUseGate({
    super.key,
    required this.userId,
    required this.apiBaseUrl,
    required this.child,
    this.storageFactory,
  });
  final int? userId;
  final String apiBaseUrl;
  final Widget child;
  final UserDataStorage Function(int userId)? storageFactory;

  @override
  State<FirstUseGate> createState() => _FirstUseGateState();
}

class _FirstUseGateState extends State<FirstUseGate> {
  static const _marker = 'first_use_guide_v1';
  UserDataStorage? _storage;
  bool _loading = true;
  bool _completed = false;
  bool _saving = false;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant FirstUseGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId ||
        oldWidget.apiBaseUrl != widget.apiBaseUrl) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final revision = ++_revision;
    final userId = widget.userId;
    _loading = userId != null;
    _completed = userId == null;
    _saving = false;
    _storage = null;
    if (userId == null) return;
    var completed = false;
    try {
      final storage =
          widget.storageFactory?.call(userId) ??
          UserDataStorage(userId: userId, apiBaseUrl: widget.apiBaseUrl);
      _storage = storage;
      completed = (await storage.read(_marker))?['completed'] == true;
    } catch (_) {
      // A help-screen marker must never prevent access to the user's account.
    }
    if (!mounted || revision != _revision) return;
    setState(() {
      _loading = false;
      _completed = completed;
    });
  }

  Future<void> _complete() async {
    if (_saving) return;
    final revision = _revision;
    setState(() => _saving = true);
    try {
      await _storage?.write(_marker, {'completed': true});
    } catch (_) {
      // Continue for this session even if persisting the non-sensitive flag fails.
    }
    if (!mounted || revision != _revision) return;
    setState(() {
      _completed = true;
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final covering = _loading || !_completed;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: covering,
          child: ExcludeSemantics(
            excluding: covering,
            child: AbsorbPointer(
              absorbing: covering,
              child: Offstage(offstage: covering, child: widget.child),
            ),
          ),
        ),
        if (_loading)
          const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: CircularProgressIndicator()),
          )
        else if (!_completed)
          FirstUseGuide(
            saving: _saving,
            onContinue: () => unawaited(_complete()),
          ),
      ],
    );
  }
}
