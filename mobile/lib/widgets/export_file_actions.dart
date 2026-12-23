import 'dart:typed_data';

import 'package:bonkuin/theme/app_tokens.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

class ExportFileActions extends StatefulWidget {
  const ExportFileActions({
    super.key,
    required this.fileName,
    required this.bytes,
    required this.mimeType,
  });

  final String fileName;
  final Uint8List bytes;
  final String mimeType;

  @override
  State<ExportFileActions> createState() => _ExportFileActionsState();
}

class _ExportFileActionsState extends State<ExportFileActions> {
  bool _busy = false;

  Future<void> _export(
    BuildContext buttonContext, {
    required bool share,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (share) {
        final box = buttonContext.findRenderObject() as RenderBox?;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(widget.bytes, mimeType: widget.mimeType)],
            fileNameOverrides: [widget.fileName],
            title: widget.fileName,
            sharePositionOrigin: box == null
                ? null
                : box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      } else {
        final saved = await FilePicker.saveFile(
          fileName: widget.fileName,
          bytes: widget.bytes,
          mimeType: widget.mimeType,
          dialogTitle: 'Simpan file ekspor',
        );
        if (saved != null && mounted) _message('File berhasil disimpan.');
      }
    } catch (_) {
      if (mounted) {
        _message(
          share
              ? 'File belum bisa dibagikan. Coba Simpan file.'
              : 'File belum bisa disimpan. Silakan coba lagi.',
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
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.xs,
    children: [
      TextButton.icon(
        onPressed: _busy ? null : () => _export(context, share: false),
        icon: const Icon(Icons.save_alt, size: 18),
        label: Text(_busy ? 'Memproses...' : 'Simpan file'),
      ),
      Builder(
        builder: (buttonContext) => TextButton.icon(
          onPressed: _busy ? null : () => _export(buttonContext, share: true),
          icon: const Icon(Icons.share_outlined, size: 18),
          label: const Text('Bagikan'),
        ),
      ),
    ],
  );
}
