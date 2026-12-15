import 'package:bonkuin/features/expense/widgets/category_chips.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_bloc.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_event.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_state.dart';
import 'package:bonkuin/features/split_bill/widgets/charges_section.dart';
import 'package:bonkuin/features/split_bill/widgets/participant_section.dart';
import 'package:bonkuin/features/split_bill/widgets/share_summary_card.dart';
import 'package:bonkuin/features/split_bill/widgets/split_bill_items_section.dart';
import 'package:bonkuin/features/split_bill/widgets/split_bill_share_actions.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_text_field.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SplitBillFormBody extends StatelessWidget {
  const SplitBillFormBody({
    super.key,
    required this.state,
    required this.titleController,
    required this.taxController,
    required this.deliveryController,
  });

  final SplitBillState state;
  final TextEditingController titleController;
  final TextEditingController taxController;
  final TextEditingController deliveryController;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SplitBillBloc>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      children: [
        if (state.draftErrorMessage != null) ...[
          SketchErrorBanner(message: state.draftErrorMessage!),
          const SizedBox(height: AppSpacing.lg),
        ],
        SketchTextField(
          label: 'Judul tagihan (opsional)',
          controller: titleController,
          hint: 'Contoh: Makan siang tim',
          onChanged: (val) => bloc.add(SplitBillTitleChanged(val)),
        ),
        const SizedBox(height: AppSpacing.lg),
        ParticipantSection(
          participants: state.participants,
          myName: state.myName,
          onSelectMyName: (name) => bloc.add(SplitBillMyNameSelected(name)),
          onAddParticipant: (name) => bloc.add(SplitBillParticipantAdded(name)),
          onRemoveParticipant: (name) =>
              bloc.add(SplitBillParticipantRemoved(name)),
        ),
        const SizedBox(height: AppSpacing.lg),
        SplitBillItemsSection(
          items: state.items,
          participants: state.participants,
          unassignedItemIds: state.result.unassignedItemIds,
          onAddItem: () => bloc.add(const SplitBillItemAdded()),
          onUpdateItem: (id, {name, price}) =>
              bloc.add(SplitBillItemUpdated(id: id, name: name, price: price)),
          onToggleParticipant: (itemId, person) => bloc.add(
            SplitBillItemParticipantToggled(
              itemId: itemId,
              participantName: person,
            ),
          ),
          onRemoveItem: (id) => bloc.add(SplitBillItemRemoved(id)),
        ),
        const SizedBox(height: AppSpacing.lg),
        ChargesSection(
          taxController: taxController,
          deliveryController: deliveryController,
          onTaxChanged: (val) => bloc.add(SplitBillTaxChanged(val)),
          onDeliveryChanged: (val) => bloc.add(SplitBillDeliveryChanged(val)),
        ),
        const SizedBox(height: AppSpacing.lg),
        ShareSummaryCard(
          result: state.result,
          myName: state.myName,
          saveMyShare: state.saveMyShare,
          onSaveMyShareChanged: (val) =>
              bloc.add(SplitBillSaveMyShareToggled(val)),
        ),
        if (state.saveMyShare) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Kategori porsiku',
            style: AppTypography.ui(size: 13, weight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          CategoryChips(
            selected: state.category,
            onSelected: (category) =>
                bloc.add(SplitBillCategoryChanged(category)),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        SplitBillShareActions(title: state.title, result: state.result),
      ],
    );
  }
}
