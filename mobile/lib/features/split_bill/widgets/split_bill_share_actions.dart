import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/split_bill_summary_formatter.dart';
import 'package:bonkuin/utils/split_calculator.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

class SplitBillShareActions extends StatefulWidget {
  const SplitBillShareActions({
    super.key,
    required this.title,
    required this.result,
  });

  final String title;
  final SplitCalcResult result;

  @override
  State<SplitBillShareActions> createState() => _SplitBillShareActionsState();
}

class _SplitBillShareActionsState extends State<SplitBillShareActions> {
  bool _busy = false;

  Future<void> _perform(
    BuildContext buttonContext, {
    required bool copy,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    final text = formatSplitBillSummary(widget.title, widget.result);
    try {
      if (copy) {
        await Clipboard.setData(ClipboardData(text: text));
        if (mounted) _message('Ringkasan disalin.');
      } else {
        final box = buttonContext.findRenderObject() as RenderBox?;
        await SharePlus.instance.share(
          ShareParams(
            text: text,
            title: 'Bagikan rincian split bill',
            sharePositionOrigin: box == null
                ? null
                : box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        _message(
          copy
              ? 'Ringkasan belum bisa disalin. Coba lagi.'
              : 'Menu berbagi belum bisa dibuka. Gunakan Salin ringkasan.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.result.isComplete || widget.result.itemsSubtotal <= 0) {
      return const SizedBox.shrink();
    }
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        TextButton.icon(
          onPressed: _busy ? null : () => _perform(context, copy: true),
          icon: const Icon(Icons.copy, size: 18),
          label: const Text('Salin ringkasan'),
        ),
        Builder(
          builder: (buttonContext) => TextButton.icon(
            onPressed: _busy
                ? null
                : () => _perform(buttonContext, copy: false),
            icon: const Icon(Icons.share_outlined, size: 18),
            label: const Text('Bagikan'),
          ),
        ),
      ],
    );
  }
}
