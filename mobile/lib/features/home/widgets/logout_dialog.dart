import 'package:bonkuin/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> showLogoutConfirmationDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        'Keluar dari akun?',
        style: AppTypography.ui(size: 16, weight: FontWeight.w700),
      ),
      content: Text(
        'Sesi lokal pada perangkat akan ditutup.',
        style: AppTypography.ui(size: 14, color: AppColors.inkMuted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(
            'Batal',
            style: AppTypography.ui(
              size: 14,
              weight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(
            'Keluar',
            style: AppTypography.ui(
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.expenseText,
            ),
          ),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
