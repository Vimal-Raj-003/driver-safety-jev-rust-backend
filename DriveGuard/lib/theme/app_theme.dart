import 'package:material_ui/material_ui.dart';

class AppColors {
  // Primary Palette (Soft Blue, White, Navy Blue)
  static const Color primaryBlue = Color(0xFF1E78F0);
  static const Color primaryBlueDark = Color(0xFF1557C0);
  static const Color softBlue = Color(0xFF60A5FA);
  static const Color skyTint = Color(0xFFEAF3FF);
  static const Color skySurface = Color(0xFFF4F9FF);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color navyDark = Color(0xFF0F1E36);
  static const Color navyMuted = Color(0xFF334155);

  // Secondary Palette (Soft Green & Light Grey)
  static const Color safeGreen = Color(0xFF10B981);
  static const Color safeGreenSoft = Color(0xFFDFF9EE);
  static const Color safeMintBg = Color(0xFFE6FAF2);
  static const Color lightGrey = Color(0xFFF1F5F9);
  static const Color borderBlueGrey = Color(0xFFDCEAFE);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);

  // Alert & SOS States
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color warningAmberSoft = Color(0xFFFEF3C7);
  static const Color distractionOrange = Color(0xFFEA580C);
  static const Color dangerRed = Color(0xFFDC2626);
  static const Color dangerRedDark = Color(0xFF7F1D1D);
  static const Color dangerRedBright = Color(0xFFFF3B30);

  static const LinearGradient pageBackgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFE5F1FF),
      Color(0xFFF2F8FF),
      Color(0xFFF9FCFF),
    ],
  );

  static const LinearGradient primaryButtonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF1A73E8),
      Color(0xFF3898FF),
    ],
  );

  static const LinearGradient safeBannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFE3FAEF),
      Color(0xFFF2FDF8),
    ],
  );

  static const LinearGradient sosScreenGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFC81E1E),
      Color(0xFF8B1414),
      Color(0xFF4C0A0A),
    ],
  );

  static List<BoxShadow> softCardShadow = [
    BoxShadow(
      color: const Color(0xFF1E64C8).withValues(alpha: 0.08),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: Colors.white.withValues(alpha: 0.8),
      blurRadius: 2,
      offset: const Offset(0, -1),
    ),
  ];
}

class AppTheme {
  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryBlue,
        primary: AppColors.primaryBlue,
        secondary: AppColors.safeGreen,
        surface: AppColors.cardWhite,
        error: AppColors.dangerRed,
      ),
      scaffoldBackgroundColor: AppColors.skySurface,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.navyDark,
        displayColor: AppColors.navyDark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.navyDark,
        titleTextStyle: TextStyle(
          color: AppColors.navyDark,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: const TextStyle(
          color: AppColors.textLight,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.borderBlueGrey, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.borderBlueGrey, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.dangerRed, width: 1.3),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.dangerRed, width: 1.6),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navyDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
