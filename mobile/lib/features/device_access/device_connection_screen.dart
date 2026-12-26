import 'dart:async';

import 'package:bonkuin/data/storage/pin_vault_data.dart';
import 'package:bonkuin/features/device_access/device_access_controller.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:bonkuin/widgets/sketch_primary_button.dart';
import 'package:bonkuin/widgets/sketch_receipt_mark.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class DeviceConnectionScreen extends StatefulWidget {
  const DeviceConnectionScreen({super.key, required this.controller});
  final DeviceAccessController controller;

  @override
  State<DeviceConnectionScreen> createState() => _DeviceConnectionScreenState();
}

class _DeviceConnectionScreenState extends State<DeviceConnectionScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _savedRecovery = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _connect() {
    final controller = widget.controller;
    if (controller.busy || !_form.currentState!.validate()) return;
    final code = _code.text.trim();
    _code.clear();
    FocusScope.of(context).unfocus();
    unawaited(controller.connect(code));
  }

  Future<void> _copyRecovery() async {
    final code = widget.controller.recoveryCode;
    if (code == null) return;
    var copied = false;
    try {
      await Clipboard.setData(ClipboardData(text: code));
      copied = true;
    } catch (_) {
      // Keep the visible code available for manual copying.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          copied
              ? 'Kode disalin. Simpan di tempat aman.'
              : 'Belum dapat menyalin. Salin kode secara manual.',
        ),
      ),
    );
  }

  Widget _connectionForm() {
    final controller = widget.controller;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Hubungkan catatanmu sekali. Setelah itu, setiap membuka Bonkuin langsung masuk Beranda.',
            style: AppTypography.ui(
              size: 14,
              color: AppColors.inkMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _code,
            enabled: !controller.busy,
            obscureText: true,
            maxLength: 128,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: const InputDecoration(
              labelText: 'Kode aktivasi / pemulihan',
              counterText: '',
            ),
            validator: (value) => isRecoveryCode(value ?? '')
                ? null
                : 'Salin kode aktivasi/pemulihan yang lengkap.',
            onFieldSubmitted: (_) => _connect(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Pakai kode terbaru yang masih aktif. Menghubungkan HP ini akan memutus sesi perangkat sebelumnya.',
            style: AppTypography.ui(
              size: 12,
              color: AppColors.inkMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SketchPrimaryButton(
            label: controller.busy ? 'Menghubungkan…' : 'Hubungkan catatan',
            enabled: !controller.busy,
            onTap: _connect,
          ),
          if (controller.hasPendingConnection) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: controller.busy
                  ? null
                  : () => unawaited(controller.retryPending()),
              child: const Text('Coba hubungkan lagi'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _recoveryConfirmation() {
    final controller = widget.controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Simpan kode baru ini di tempat aman terpisah dari HP. Kode ini diperlukan saat ganti HP, pasang ulang, atau menghubungkan catatan kembali. Kode sebelumnya sudah diganti.',
          style: AppTypography.ui(
            size: 14,
            color: AppColors.inkMuted,
            height: 1.5,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SketchSurface(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: SelectableText(
            controller.recoveryCode ?? '',
            style: AppTypography.ui(
              size: 15,
              weight: FontWeight.w700,
              height: 1.6,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: controller.busy ? null : _copyRecovery,
          icon: const Icon(Icons.copy, size: 18),
          label: const Text('Salin kode pemulihan'),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _savedRecovery,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Saya sudah menyimpan kode pemulihan.'),
          onChanged: controller.busy
              ? null
              : (value) => setState(() => _savedRecovery = value ?? false),
        ),
        const SizedBox(height: AppSpacing.lg),
        SketchPrimaryButton(
          label: controller.busy ? 'Menyimpan…' : 'Lanjut ke catatan',
          enabled: _savedRecovery && !controller.busy,
          onTap: () => unawaited(controller.acknowledgeRecovery()),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final recovery = controller.mode == DeviceAccessMode.recoveryCode;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const SketchReceiptMark(size: 32),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'bonkuin',
                        style: AppTypography.sketchNote(
                          size: 32,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Text(
                    recovery ? 'Simpan kode pemulihan' : 'Welcome!',
                    style: AppTypography.ui(size: 26, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (controller.error != null) ...[
                    SketchErrorBanner(message: controller.error!),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (controller.mode == DeviceAccessMode.loading)
                    const Center(child: CircularProgressIndicator())
                  else if (recovery)
                    _recoveryConfirmation()
                  else if (controller.mode == DeviceAccessMode.problem) ...[
                    SketchPrimaryButton(
                      label: 'Coba baca koneksi lagi',
                      enabled: !controller.busy,
                      onTap: () => unawaited(controller.initialize()),
                    ),
                    TextButton(
                      onPressed: controller.busy
                          ? null
                          : controller.showConnection,
                      child: const Text(
                        'Hubungkan ulang dengan kode pemulihan',
                      ),
                    ),
                  ] else
                    _connectionForm(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
