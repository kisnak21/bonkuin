import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_primary_button.dart';
import 'package:bonkuin/widgets/sketch_receipt_mark.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class FirstUseGuide extends StatelessWidget {
  const FirstUseGuide({
    super.key,
    required this.onContinue,
    required this.saving,
  });
  final VoidCallback onContinue;
  final bool saving;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                        'Kenalan sebentar, yuk.',
                        style: AppTypography.ui(
                          size: 26,
                          weight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Tiga hal yang bisa kamu lakukan dari Beranda.',
                        style: AppTypography.ui(
                          size: 14,
                          color: AppColors.inkMuted,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      const _GuideTip(
                        icon: Icons.add,
                        title: 'Catat pengeluaran',
                        description: 'Tekan + Catat, lalu isi nominal, kategori, dan tanggal pengeluaran.',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const _GuideTip(
                        icon: Icons.groups_outlined,
                        title: 'Bagi tagihan',
                        description: 'Buka Split Bill untuk membagi item ke peserta. Porsimu bisa langsung dicatat sebagai pengeluaran.',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const _GuideTip(
                        icon: Icons.history,
                        title: 'Lihat dan simpan catatan',
                        description: 'Ganti bulan untuk melihat transaksi. Riwayat split bill dan ekspor CSV juga tersedia di Beranda.',
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxl,
                  AppSpacing.md,
                  AppSpacing.xxl,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SketchPrimaryButton(
                      label: saving ? 'Membuka…' : 'Buka Beranda',
                      enabled: !saving,
                      onTap: onContinue,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextButton(
                      onPressed: saving ? null : onContinue,
                      child: const Text('Lewati panduan'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _GuideTip extends StatelessWidget {
  const _GuideTip({
    required this.icon,
    required this.title,
    required this.description,
  });
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => SketchSurface(
    borderColor: AppColors.borderSubtle,
    showOffset: false,
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Icon(icon, size: 22, color: AppColors.accentPressed),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.ui(size: 15, weight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                description,
                style: AppTypography.ui(
                  size: 13,
                  color: AppColors.inkMuted,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
