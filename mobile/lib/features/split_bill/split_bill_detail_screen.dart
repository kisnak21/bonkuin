import 'package:bonkuin/data/models/split_bill_history.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/features/split_bill/widgets/share_summary_card.dart';
import 'package:bonkuin/features/split_bill/widgets/split_bill_share_actions.dart';
import 'package:bonkuin/features/split_bill/widgets/split_top_bar.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class SplitBillDetailScreen extends StatefulWidget {
  const SplitBillDetailScreen({
    super.key,
    required this.repository,
    required this.billId,
  });

  final SplitBillRepository repository;
  final int billId;

  @override
  State<SplitBillDetailScreen> createState() => _SplitBillDetailScreenState();
}

class _SplitBillDetailScreenState extends State<SplitBillDetailScreen> {
  late Future<SplitBillRecord> _record;

  @override
  void initState() {
    super.initState();
    _record = widget.repository.fetchById(widget.billId);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          SplitTopBar(
            title: 'rincian split bill',
            onBack: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: FutureBuilder<SplitBillRecord>(
              future: _record,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    children: [
                      SketchErrorBanner(
                        message: snapshot.error.toString(),
                        onRetry: () => setState(
                          () => _record = widget.repository.fetchById(
                            widget.billId,
                          ),
                        ),
                      ),
                    ],
                  );
                }
                final record = snapshot.data!;
                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  children: [
                    Text(
                      record.summary.title,
                      style: AppTypography.ui(
                        size: 22,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Tersimpan ${RupiahFormatter.formatGroupDate(record.summary.createdAt)}',
                      style: AppTypography.ui(
                        size: 12,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SketchSurface(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Item tagihan',
                            style: AppTypography.ui(
                              size: 15,
                              weight: FontWeight.w700,
                            ),
                          ),
                          for (final item in record.items) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              item.name,
                              style: AppTypography.ui(
                                size: 14,
                                weight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              RupiahFormatter.format(item.price),
                              style: AppTypography.amountStyle(size: 14),
                            ),
                            Text(
                              item.participants.join(', '),
                              style: AppTypography.ui(
                                size: 12,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ShareSummaryCard(result: record.result),
                    const SizedBox(height: AppSpacing.sm),
                    SplitBillShareActions(
                      title: record.summary.title,
                      result: record.result,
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
