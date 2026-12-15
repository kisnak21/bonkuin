import 'package:bonkuin/app/transitions.dart';
import 'package:bonkuin/data/models/split_bill_history.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_history_cubit.dart';
import 'package:bonkuin/features/split_bill/split_bill_detail_screen.dart';
import 'package:bonkuin/features/split_bill/widgets/split_top_bar.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class SplitBillHistoryScreen extends StatelessWidget {
  const SplitBillHistoryScreen({super.key});

  static Future<void> push(
    BuildContext context, {
    required SplitBillRepository repository,
  }) async {
    await Navigator.of(context).push<void>(
      BonkuinTransitions.slideUp(
        BlocProvider(
          create: (_) => SplitBillHistoryCubit(repository)..refresh(),
          child: const SplitBillHistoryScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SplitTopBar(
              title: 'riwayat split bill',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: BlocBuilder<SplitBillHistoryCubit, SplitBillHistoryState>(
                builder: (context, state) {
                  final cubit = context.read<SplitBillHistoryCubit>();
                  return Column(
                    children: [
                      if (state.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: SketchErrorBanner(
                            message: state.errorMessage!,
                            onRetry: state.failedToLoadMore
                                ? cubit.loadMore
                                : cubit.refresh,
                          ),
                        ),
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: cubit.refresh,
                          child: ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            itemCount: state.items.length + 1,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.md),
                            itemBuilder: (context, index) {
                              if (index == state.items.length) {
                                if (state.isLoading || state.isLoadingMore) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(AppSpacing.xl),
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }
                                if (state.items.isEmpty) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.xl,
                                    ),
                                    child: Text(
                                      state.errorMessage == null
                                          ? 'Belum ada split bill tersimpan.\nTagihan yang kamu simpan akan muncul di sini.'
                                          : 'Riwayat belum berhasil dimuat.',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.ui(
                                        size: 14,
                                        color: AppColors.inkMuted,
                                      ),
                                    ),
                                  );
                                }
                                if (state.nextBeforeId != null) {
                                  return TextButton(
                                    onPressed: cubit.loadMore,
                                    child: const Text('Muat lainnya'),
                                  );
                                }
                                return const SizedBox.shrink();
                              }
                              final bill = state.items[index];
                              return _HistoryCard(
                                bill: bill,
                                onTap: () => Navigator.of(context).push<void>(
                                  BonkuinTransitions.slideUp(
                                    SplitBillDetailScreen(
                                      repository: cubit.repository,
                                      billId: bill.id,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.bill, required this.onTap});

  final SplitBillSummary bill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SketchPressable(
    onTap: onTap,
    semanticLabel:
        '${bill.title}, ${RupiahFormatter.format(bill.totalAmount)}, buka rincian',
    child: SketchSurface(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  bill.title,
                  style: AppTypography.ui(size: 15, weight: FontWeight.w700),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.inkMuted),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            RupiahFormatter.formatGroupDate(bill.createdAt),
            style: AppTypography.ui(size: 12, color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            RupiahFormatter.format(bill.totalAmount),
            style: AppTypography.amountStyle(size: 18, weight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );
}
