import 'dart:async';

import 'package:bonkuin/data/storage/pin_vault_data.dart';
import 'package:bonkuin/features/access/access_controller.dart';
import 'package:bonkuin/features/access/access_state.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:bonkuin/widgets/sketch_primary_button.dart';
import 'package:bonkuin/widgets/sketch_receipt_mark.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class AccessScreen extends StatefulWidget {
  const AccessScreen({super.key, required this.controller});
  final AccessController controller;
  @override
  State<AccessScreen> createState() => _AccessScreenState();
}

class _AccessScreenState extends State<AccessScreen> {
  final _form = GlobalKey<FormState>();
  final _pin = TextEditingController();
  final _confirmation = TextEditingController();
  final _recovery = TextEditingController();
  Timer? _timer;
  bool _savedRecovery = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.controller.retryAt != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pin.dispose();
    _confirmation.dispose();
    _recovery.dispose();
    super.dispose();
  }

  void _submit() {
    final access = widget.controller;
    if (access.busy || !_form.currentState!.validate()) return;
    final pin = _pin.text;
    final recovery = _recovery.text;
    _pin.clear();
    _confirmation.clear();
    _recovery.clear();
    FocusScope.of(context).unfocus();
    switch (access.mode) {
      case AccessMode.setup:
        unawaited(access.createPin(pin, previousRecoveryCode: recovery));
        break;
      case AccessMode.recovery:
        unawaited(access.recover(recovery, pin));
        break;
      case AccessMode.locked:
        unawaited(access.unlock(pin));
        break;
      default:
        break;
    }
  }

  Widget _pinField(
    String label,
    TextEditingController controller, {
    bool confirm = false,
  }) => TextFormField(
    controller: controller,
    enabled: !widget.controller.busy,
    decoration: InputDecoration(labelText: label, counterText: ''),
    obscureText: true,
    obscuringCharacter: '●',
    maxLength: 6,
    keyboardType: TextInputType.number,
    enableSuggestions: false,
    autocorrect: false,
    enableIMEPersonalizedLearning: false,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ],
    validator: (value) {
      if (!RegExp(r'^\d{6}$').hasMatch(value ?? '')) return 'Masukkan 6 angka.';
      if (confirm && value != _pin.text) return 'Konfirmasi PIN belum sama.';
      return null;
    },
    onFieldSubmitted: (_) {
      if (!confirm && widget.controller.mode == AccessMode.locked) _submit();
    },
  );

  Widget _formContent() {
    final access = widget.controller;
    final create = access.mode == AccessMode.setup;
    final recover = access.mode == AccessMode.recovery;
    final needsCode = recover || create && !access.hasLegacySession;
    final seconds = access.retryAt?.difference(DateTime.now()).inSeconds ?? 0;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (needsCode) ...[
            TextFormField(
              controller: _recovery,
              enabled: !access.busy,
              obscureText: true,
              maxLength: 128,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              decoration: const InputDecoration(
                labelText: 'Kode aktivasi / pemulihan',
                counterText: '',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Masukkan kode untuk menghubungkan data pribadi.'
                  : !isRecoveryCode(value)
                  ? 'Salin kode aktivasi/pemulihan yang lengkap.'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          _pinField(
            create || recover ? 'PIN baru · 6 angka' : 'PIN · 6 angka',
            _pin,
          ),
          if (create || recover) ...[
            const SizedBox(height: AppSpacing.md),
            _pinField('Ulangi PIN baru', _confirmation, confirm: true),
          ],
          const SizedBox(height: AppSpacing.xl),
          SketchPrimaryButton(
            label: access.busy
                ? 'Memproses…'
                : seconds > 0
                ? 'Coba lagi dalam ${seconds + 1} dtk'
                : create
                ? 'Buat PIN'
                : recover
                ? 'Pulihkan akses'
                : 'Buka catatan',
            enabled:
                !access.busy &&
                (access.mode != AccessMode.locked || seconds <= 0),
            onTap: _submit,
          ),
          if (access.busy)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.lg),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          if (access.mode == AccessMode.locked || create)
            TextButton(
              onPressed: access.busy ? null : access.showRecovery,
              child: const Text('Lupa PIN / Ganti HP'),
            ),
          if (recover)
            TextButton(
              onPressed: access.busy
                  ? null
                  : () => unawaited(access.returnToLock()),
              child: const Text('Kembali'),
            ),
        ],
      ),
    );
  }

  Widget _recoveryConfirmation() {
    final access = widget.controller;
    final code = access.recoveryCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Kode ini dipakai jika lupa PIN, ganti HP, atau memasang ulang aplikasi. Simpan di tempat aman terpisah dari HP ini.',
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
            code ?? '',
            style: AppTypography.ui(
              size: 15,
              weight: FontWeight.w700,
              height: 1.6,
            ),
          ),
        ),
        TextButton.icon(
          onPressed: access.busy || code == null
              ? null
              : () async {
                  var copied = false;
                  try {
                    await Clipboard.setData(ClipboardData(text: code));
                    copied = true;
                  } catch (_) {
                    // Keep the code visible for manual copying; never log it.
                  }
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          copied ? 'Kode disalin. Simpan di tempat aman.' : 'Belum dapat menyalin. Salin kode secara manual.',
                        ),
                      ),
                    );
                  }
                },
          icon: const Icon(Icons.copy, size: 18),
          label: const Text('Salin kode pemulihan'),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _savedRecovery,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Saya sudah menyimpan kode pemulihan.'),
          onChanged: access.busy
              ? null
              : (value) => setState(() => _savedRecovery = value ?? false),
        ),
        const SizedBox(height: AppSpacing.lg),
        SketchPrimaryButton(
          label: access.busy ? 'Menyimpan…' : 'Lanjut ke catatan',
          enabled: _savedRecovery && !access.busy,
          onTap: () => unawaited(access.acknowledgeRecovery()),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final access = widget.controller;
    final title = switch (access.mode) {
      AccessMode.setup => 'Buat PIN pribadimu',
      AccessMode.recovery => 'Pulihkan catatanmu',
      AccessMode.recoveryCode => 'Simpan kode pemulihan',
      AccessMode.problem => 'Kunci belum terbaca',
      _ => 'Buka catatanmu',
    };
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
                    title,
                    style: AppTypography.ui(size: 24, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (access.mode != AccessMode.recoveryCode)
                    Text(
                      access.mode == AccessMode.setup
                          ? access.hasLegacySession
                                ? 'Hubungkan catatan yang sudah ada dengan PIN buatanmu.'
                                : 'Hubungkan data dengan kode aktivasi atau pemulihan, lalu tentukan PIN untuk membuka aplikasi.'
                          : access.mode == AccessMode.recovery
                          ? 'Kode pemulihan menghubungkan kembali data lama. Buat PIN baru untuk perangkat ini.'
                          : 'Masukkan PIN untuk melanjutkan ke catatan pribadi.',
                      style: AppTypography.ui(
                        size: 14,
                        color: AppColors.inkMuted,
                        height: 1.5,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xl),
                  if (access.error != null) ...[
                    SketchErrorBanner(message: access.error!),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (access.mode == AccessMode.initializing)
                    const Center(child: CircularProgressIndicator())
                  else if (access.mode == AccessMode.recoveryCode)
                    _recoveryConfirmation()
                  else if (access.mode == AccessMode.problem) ...[
                    SketchPrimaryButton(
                      label: 'Coba baca kunci lagi',
                      enabled: !access.busy,
                      onTap: () => unawaited(access.initialize()),
                    ),
                    TextButton(
                      onPressed: access.busy ? null : access.showRecovery,
                      child: const Text('Gunakan kode pemulihan'),
                    ),
                  ] else
                    _formContent(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
