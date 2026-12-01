import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet warna Wisata Nusantara: Dark Moss Glassmorphism + Neon Pistachio Lime.
class AppColors {
  AppColors._();

  // Palet inti (dark moss + neon pistachio)
  static const Color deepForest = Color(0xFF0B0E0A);
  static const Color ambientTop = Color(0xFF2D3E16);
  static const Color ambientMid = Color(0xFF151D0E);
  static const Color forest = Color(0xFF1D2815);
  static const Color pistachio = Color(0xFF7FB539);
  static const Color pistachioBright = Color(0xFFB6EB46);
  static const Color pistachioSoft = Color(0xFFD9F59E);
  static const Color pistachioCream = Color(0xFFF1F6EA);

  // Token semantik utama
  static const Color accent = pistachioBright;
  static const Color accentText = Color(0xFF0D130A);
  static const Color background = deepForest;
  static const Color surface = Color(0xFF141912);
  static const Color surfaceElevated = Color(0xFF1C2319);
  static const Color ink = Color(0xFFF5F8F0);
  static const Color body = Color(0xFFC5CEC0);
  static const Color muted = Color(0xFF8C9785);
  static const Color line = Color(0x1FFFFFFF);

  static const Color searchIcon = pistachioBright;
  static const Color headerLine = pistachioBright;
  static const Color star = Color(0xFFF5C443);
  static const Color notifDot = Color(0xFFFF4D57);
  static const Color danger = Color(0xFFFF5C67);

  /// Gradasi atmosfer olive-moss gelap dari atas ke dasar obsidian.
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      ambientTop,
      ambientMid,
      deepForest,
    ],
    stops: [0.0, 0.55, 1.0],
  );

  /// Gradasi kartu sorotan terang ala kartu aksen pistachio.
  static const LinearGradient spotlightGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF1F6EA),
      Color(0xFFCDE993),
      Color(0xFF7BB338),
    ],
    stops: [0.0, 0.52, 1.0],
  );
}

/// Konstanta radius sesuai acuan desain glassmorphism modern.
class AppRadii {
  AppRadii._();

  static const double cardLarge = 28;
  static const double cardSmall = 22;
  static const double panel = 22;
  static const double panelSmall = 18;
  static const double inputForm = 20;
  static const double sheetTop = 32;
  static const double pill = 999;
}

/// Konstanta jarak sesuai acuan desain.
class AppSpacing {
  AppSpacing._();

  static const double edge = 20;
  static const double section = 16;
  static const double card = 12;
  static const double touchMin = 44;
}

/// Konstanta bayangan & pendaran halus untuk mode gelap.
class AppShadows {
  AppShadows._();

  static List<BoxShadow> get card => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 20,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get floating => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.55),
          blurRadius: 28,
          offset: const Offset(0, 14),
        ),
      ];

  static List<BoxShadow> get neonGlow => [
        BoxShadow(
          color: AppColors.pistachioBright.withValues(alpha: 0.36),
          blurRadius: 18,
          spreadRadius: 1,
          offset: const Offset(0, 4),
        ),
      ];
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.pistachioBright,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.accent,
      onPrimary: AppColors.accentText,
      primaryContainer: AppColors.forest,
      onPrimaryContainer: AppColors.pistachioSoft,
      secondary: AppColors.pistachio,
      onSecondary: AppColors.accentText,
      secondaryContainer: AppColors.surfaceElevated,
      onSecondaryContainer: AppColors.ink,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.danger,
      onError: Colors.white,
    );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme);

    final rawText = GoogleFonts.interTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    // Crimson Text untuk nama aplikasi NURA dan elemen judul;
    // Inter tetap digunakan untuk teks isi, komentar, rating, dan tombol.
    final textTheme = rawText.copyWith(
      displaySmall: rawText.displaySmall?.copyWith(
        fontFamily: 'CrimsonText',
        fontSize: 30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.15,
        color: AppColors.ink,
      ),
      headlineMedium: rawText.headlineMedium?.copyWith(
        fontFamily: 'CrimsonText',
        fontSize: 25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.2,
        color: AppColors.ink,
      ),
      titleLarge: rawText.titleLarge?.copyWith(
        fontFamily: 'CrimsonText',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        height: 1.25,
        color: AppColors.ink,
      ),
      titleMedium: rawText.titleMedium?.copyWith(
        fontFamily: 'CrimsonText',
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.0,
        height: 1.3,
        color: AppColors.ink,
      ),
      titleSmall: rawText.titleSmall?.copyWith(
        fontFamily: 'CrimsonText',
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.0,
        height: 1.25,
        color: AppColors.ink,
      ),
      bodyLarge: rawText.bodyLarge?.copyWith(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        height: 1.45,
        color: AppColors.body,
      ),
      bodyMedium: rawText.bodyMedium?.copyWith(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: AppColors.body,
      ),
      bodySmall: rawText.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: AppColors.muted,
      ),
      labelLarge: rawText.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: AppColors.ink,
      ),
      labelMedium: rawText.labelMedium?.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.0,
        color: AppColors.muted,
      ),
      labelSmall: rawText.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.15,
        color: AppColors.muted,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        foregroundColor: AppColors.ink,
        titleTextStyle: textTheme.titleLarge,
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
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceElevated,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13.5),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
        border: _border(Colors.transparent),
        enabledBorder: _border(AppColors.line),
        focusedBorder: _border(AppColors.accent, width: 1.5),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger, width: 1.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.accentText,
          disabledBackgroundColor: AppColors.accent.withValues(alpha: 0.45),
          disabledForegroundColor: AppColors.accentText.withValues(alpha: 0.65),
          elevation: 0,
          minimumSize: const Size(64, 52),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 14.5,
            letterSpacing: -0.1,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.accentText,
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: Colors.white.withValues(alpha: 0.04),
          minimumSize: const Size(64, 50),
          side: const BorderSide(color: AppColors.line, width: 1.2),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.accentText,
        elevation: 4,
        shape: CircleBorder(),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: AppColors.muted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheetTop),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: GoogleFonts.inter(
          color: AppColors.ink,
          fontWeight: FontWeight.w500,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.line),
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
