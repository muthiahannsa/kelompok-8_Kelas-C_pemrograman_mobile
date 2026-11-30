import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet warna Wisata Nusantara: Pistachio — fresh, modern green palette.
class AppColors {
  AppColors._();

  // Palet inti Pistachio
  static const Color deepForest = Color(0xFF1B3B1A);
  static const Color forest = Color(0xFF2E5D2C);
  static const Color pistachio = Color(0xFF5B8F43);
  static const Color pistachioBright = Color(0xFF8FCF6A);
  static const Color pistachioSoft = Color(0xFFC7E9A5);
  static const Color pistachioCream = Color(0xFFF3FBE6);

  // Token semantik utama
  static const Color accent = forest;
  static const Color background = pistachioCream;
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = deepForest;
  static const Color body = Color(0xFF334E32);
  static const Color muted = Color(0xFF5A7058);
  static const Color line = Color(0xFFD9EBC5);

  static const Color searchIcon = pistachio;
  static const Color headerLine = pistachioBright;
  static const Color star = Color(0xFFF2B300);
  static const Color notifDot = Color(0xFFE5242F);
  static const Color danger = Color(0xFFB4232A);

  /// Gradasi header pistachio dari atas ke bawah.
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      deepForest,
      forest,
      Color(0xFF457637),
      pistachio,
    ],
    stops: [0.0, 0.30, 0.70, 1.0],
  );
}

/// Konstanta radius sesuai acuan desain.
class AppRadii {
  AppRadii._();

  static const double cardLarge = 30;
  static const double cardSmall = 26;
  static const double panel = 22;
  static const double panelSmall = 20;
  static const double inputForm = 22;
  static const double sheetTop = 32;
  static const double pill = 999;
}

/// Konstanta jarak sesuai acuan desain.
class AppSpacing {
  AppSpacing._();

  static const double edge = 20;
  static const double section = 14;
  static const double card = 12;
  static const double touchMin = 44;
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.pistachio,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.accent,
      onPrimary: Colors.white,
      primaryContainer: AppColors.pistachioSoft,
      onPrimaryContainer: AppColors.deepForest,
      secondary: AppColors.pistachio,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.pistachioCream,
      onSecondaryContainer: AppColors.deepForest,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.danger,
      onError: Colors.white,
    );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme);

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: AppColors.ink,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.panel),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13.5),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
        border: _border(Colors.transparent),
        enabledBorder: _border(AppColors.line),
        focusedBorder: _border(AppColors.accent, width: 1.6),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger, width: 1.6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.accent.withValues(alpha: 0.55),
          disabledForegroundColor: Colors.white.withValues(alpha: 0.8),
          elevation: 0,
          minimumSize: const Size(64, 54),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.accent,
          minimumSize: const Size(64, 50),
          side: const BorderSide(color: AppColors.accent, width: 1.4),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.pistachioBright,
        foregroundColor: AppColors.deepForest,
        elevation: 4,
        shape: CircleBorder(),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheetTop),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }

  static OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.inputForm),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
