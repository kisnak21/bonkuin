import 'package:material_ui/material_ui.dart';

/// Core color palette and verified WCAG AA foreground/surface tokens for Bonkuin.
abstract final class AppColors {
  static const Color background = Color(0xFFF7FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);

  static const Color ink = Color(0xFF0F172A);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color sketchOffsetMuted = Color(0xFFCBD5E1);

  static const Color accent = Color(0xFF38BDF8);
  static const Color accentPressed = Color(0xFF0284C7);
  static const Color accentSoft = Color(0xFFE0F2FE);

  static const Color expenseLarge = Color(0xFFEF4444);
  static const Color expenseText = Color(0xFFDC2626);
  static const Color expenseBannerText = Color(0xFF991B1B);
  static const Color expenseSoft = Color(0xFFFEE2E2);

  static const Color positiveFill = Color(0xFF10B981);
  static const Color positiveText = Color(0xFF047857);
  static const Color positiveSoft = Color(0xFFD1FAE5);
}

/// 4/8dp-aligned spacing scale.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
  static const double minTouchTarget = 48;
}

/// Deliberate border radius hierarchy (avoiding uniform pills everywhere).
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 20;
}

/// Border widths and hard-edge sketchbook offset tokens.
abstract final class AppBorders {
  static const double subtleWidth = 1;
  static const double inkWidth = 1.5;
  static const Offset sketchOffset = Offset(2, 2);
}

/// Micro-interaction timing and curve tokens (150-260 ms, easeOutCubic).
abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration dismiss = Duration(milliseconds: 240);
  static const Curve curve = Curves.easeOutCubic;
  static const double pressScale = 0.97;
}

/// Typography system: crisp sans + tabular numerals for data, PatrickHand only for brand/note motifs.
abstract final class AppTypography {
  static const String uiFont = 'PlusJakartaSans';
  static const String sketchFont = 'PatrickHand';

  static TextStyle ui({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.ink,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: uiFont,
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  /// Numeric Rupiah style with mandatory tabular figures.
  static TextStyle amountStyle({
    double size = 16,
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.ink,
    double? height,
  }) {
    return TextStyle(
      fontFamily: uiFont,
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color,
      height: height,
      letterSpacing: -0.3,
    );
  }

  /// Hand-lettered accent style reserved strictly for wordmark and short section/note labels.
  static TextStyle sketchNote({
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.inkMuted,
    double? height,
  }) {
    return TextStyle(
      fontFamily: sketchFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: -0.1,
    );
  }
}

/// Application theme with Material 3 explicitly disabled per PRD.
abstract final class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.light,
      fontFamily: AppTypography.uiFont,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.accent,
      canvasColor: AppColors.surface,
      dividerColor: AppColors.borderSubtle,
      splashColor: AppColors.accentSoft,
      highlightColor: AppColors.accentSoft.withValues(alpha: 0.4),
      colorScheme: const ColorScheme.light(
        primary: AppColors.accent,
        onPrimary: AppColors.ink,
        secondary: AppColors.accentPressed,
        onSecondary: AppColors.surface,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
        error: AppColors.expenseText,
        onError: AppColors.surface,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.ink,
        selectionColor: AppColors.accent.withValues(alpha: 0.35),
        selectionHandleColor: AppColors.accentPressed,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
        ),
      ),
    );
  }
}
