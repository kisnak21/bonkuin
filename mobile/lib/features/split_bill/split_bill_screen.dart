import 'package:bonkuin/app/transitions.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_bloc.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_event.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_state.dart';
import 'package:bonkuin/features/split_bill/widgets/split_bill_bottom_bar.dart';
import 'package:bonkuin/features/split_bill/widgets/split_bill_form_body.dart';
import 'package:bonkuin/features/split_bill/widgets/split_top_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SplitBillScreen extends StatefulWidget {
  const SplitBillScreen({super.key});

  static Future<bool> push(
    BuildContext context, {
    required SplitBillRepository repository,
    UserDataStorage? userDataStorage,
  }) async {
    final result = await Navigator.of(context).push<bool>(
      BonkuinTransitions.slideUp(
        BlocProvider(
          create: (_) => SplitBillBloc(
            splitBillRepository: repository,
            userDataStorage: userDataStorage,
          ),
          child: const SplitBillScreen(),
        ),
      ),
    );
    return result ?? false;
  }

  @override
  State<SplitBillScreen> createState() => _SplitBillScreenState();
}

class _SplitBillScreenState extends State<SplitBillScreen> {
  final _titleController = TextEditingController();
  final _taxController = TextEditingController();
  final _deliveryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _restoreControllers(context.read<SplitBillBloc>().state);
  }

  void _restoreControllers(SplitBillState state) {
    _titleController.text = state.title;
    _taxController.text = state.taxPercent == 0 ? '' : '${state.taxPercent}';
    _deliveryController.text = state.deliveryFee == 0
        ? ''
        : '${state.deliveryFee}';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _taxController.dispose();
    _deliveryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SplitBillBloc, SplitBillState>(
      listenWhen: (previous, current) =>
          previous.isRestoring && !current.isRestoring,
      listener: (_, state) => _restoreControllers(state),
      builder: (context, state) {
        final bloc = context.read<SplitBillBloc>();
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              Navigator.of(context).pop(state.didSaveAnyExpense);
            }
          },
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  SplitTopBar(
                    onBack: () =>
                        Navigator.of(context).pop(state.didSaveAnyExpense),
                  ),
                  Expanded(
                    child: state.isRestoring
                        ? const Center(child: Text('Memuat draft...'))
                        : SplitBillFormBody(
                            state: state,
                            titleController: _titleController,
                            taxController: _taxController,
                            deliveryController: _deliveryController,
                          ),
                  ),
                  SplitBillBottomBar(
                    myName: state.myName,
                    myShareTotal: state.myShareTotal,
                    saveMyShare: state.saveMyShare,
                    canSubmit: state.canSubmit,
                    isSubmitting: state.isSubmitting,
                    disabledHint: state.submitDisabledHint,
                    savedConfirmation: state.savedConfirmation,
                    errorMessage: state.errorMessage,
                    onRetry: (!state.isSubmitting && state.canSubmit)
                        ? () => bloc.add(const SplitBillSubmitted())
                        : null,
                    onSubmit: () => bloc.add(const SplitBillSubmitted()),
                    onBackToHome: () =>
                        Navigator.of(context).pop(state.didSaveAnyExpense),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
