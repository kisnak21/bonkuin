import 'dart:async';

import 'package:bonkuin/features/home/bloc/home_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ExpenseDeletionFeedback extends StatefulWidget {
  const ExpenseDeletionFeedback({super.key, required this.child});
  final Widget child;

  @override
  State<ExpenseDeletionFeedback> createState() =>
      _ExpenseDeletionFeedbackState();
}

class _ExpenseDeletionFeedbackState extends State<ExpenseDeletionFeedback>
    with WidgetsBindingObserver {
  late final _bloc = context.read<HomeBloc>();
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _snackbar;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(_bloc.flushPendingDeletions());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showFeedback(BuildContext context, HomeState state) {
    _snackbar?.close();
    _snackbar = null;
    final expense = state.pendingDeletions.lastOrNull;
    if (expense == null) return;
    _snackbar = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Catatan dihapus',
          style: AppTypography.ui(color: AppColors.surface),
        ),
        backgroundColor: AppColors.ink,
        duration: _bloc.undoDuration,
        action: SnackBarAction(
          label: 'Urungkan',
          textColor: AppColors.accent,
          onPressed: () => _bloc.add(HomeExpenseDeletionUndone(expense.id)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeBloc, HomeState>(
      listenWhen: (previous, current) =>
          previous.pendingDeletions.lastOrNull?.id !=
          current.pendingDeletions.lastOrNull?.id,
      listener: _showFeedback,
      child: widget.child,
    );
  }
}
