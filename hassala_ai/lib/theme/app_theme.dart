import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// تصميم Money Radar — ألوان عادية: أزرق عادي أساسي على خلفية فاتحة،
/// والوضع الليلي كحلي-رمادي غامق عادي (مش أخضر).
/// لوحة واحدة مركزية هنا، وكل الشاشات بتاخد ألوانها منها — مفيش ألوان
/// عشوائية في الشاشات نفسها.
/// - أزرق عادي (#2563EB) أساسي، والغامق منه (#1D4ED8)
/// - خلفية كريمي دافئة (#FAF7F2)
/// - رمادي-أزرق مغبّر (#8A9BAE) ثانوي
/// - الوضع الليلي: خلفية كحلي غامق (#0B1220)، كروت (#131C31)،
///   وأزرق فاتح (#4F8CFF) للأزرار والنصوص المهمة.
class AppTheme {
  // لوحة الألوان العادية
  static const blue = Color(0xFF2563EB);
  static const blueDeep = Color(0xFF1D4ED8);
  static const cream = Color(0xFFFAF7F2);
  static const creamCard = Color(0xFFFFFFFF);
  static const dustyBlue = Color(0xFF8A9BAE);
  static const dustyBlueDeep = Color(0xFF647687);
  static const terracotta = Color(0xFFC08A6B);
  static const terracottaSoft = Color(0xFFF3E4DB);
  // أحمر هادي لبطاقة تنبيه معدل الحرق — وردي باهت مش أحمر صارخ
  static const softError = Color(0xFFA85B4B);
  static const softErrorBg = Color(0xFFF7E4DE);
  // الوضع الليلي: كحلي-رمادي غامق عادي
  static const darkBg = Color(0xFF0B1220);
  static const darkCard = Color(0xFF131C31);
  static const darkErrorBg = Color(0xFF4A2E28);

  static TextTheme _textTheme(TextTheme base) =>
      GoogleFonts.cairoTextTheme(base).copyWith(
        // تسلسل واضح: العناوين تقيلة، والمبالغ كبيرة
        displayLarge: GoogleFonts.cairo(
            fontSize: 32, fontWeight: FontWeight.bold),
        headlineMedium: GoogleFonts.cairo(
            fontSize: 28, fontWeight: FontWeight.bold),
        titleLarge: GoogleFonts.cairo(
            fontSize: 20, fontWeight: FontWeight.bold),
        titleMedium: GoogleFonts.cairo(
            fontSize: 16, fontWeight: FontWeight.bold),
        titleSmall: GoogleFonts.cairo(
            fontSize: 14, fontWeight: FontWeight.w600),
        bodyLarge: GoogleFonts.cairo(fontSize: 16),
        bodyMedium: GoogleFonts.cairo(fontSize: 14),
        labelLarge: GoogleFonts.cairo(
            fontSize: 14, fontWeight: FontWeight.w600),
      );

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: Brightness.light,
      surface: cream,
    ).copyWith(
      primary: blueDeep,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFDBEAFE),
      onPrimaryContainer: const Color(0xFF1E3A8A),
      secondary: dustyBlueDeep,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFE4E9EE),
      onSecondaryContainer: const Color(0xFF3D4A57),
      tertiary: terracotta,
      onTertiary: Colors.white,
      tertiaryContainer: terracottaSoft,
      onTertiaryContainer: const Color(0xFF6B4532),
      error: softError,
      onError: Colors.white,
      errorContainer: softErrorBg,
      onErrorContainer: const Color(0xFF6E3B30),
      surface: cream,
      onSurface: const Color(0xFF2B2B28),
      surfaceContainerHighest: const Color(0xFFEFEAE2),
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: cream,
      textTheme: _textTheme(ThemeData.light().textTheme),
      // كروت مستديرة (18) بظل خفيف
      cardTheme: CardThemeData(
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        color: creamCard,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18)),
        margin: const EdgeInsets.symmetric(vertical: 4),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: cream,
        foregroundColor: const Color(0xFF2B2B28),
        centerTitle: false,
        titleTextStyle: GoogleFonts.cairo(
            fontSize: 20, fontWeight: FontWeight.bold,
            color: const Color(0xFF2B2B28)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cream,
        elevation: 0,
        indicatorColor: const Color(0xFFDBEAFE),
        labelTextStyle: WidgetStateProperty.all(
            GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w600)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE0D9CE))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE0D9CE))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: blueDeep, width: 1.5)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: blueDeep,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.cairo(
              fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: blueDeep,
          side: const BorderSide(color: blueDeep),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.cairo(
              fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: blueDeep,
        foregroundColor: Colors.white,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: creamCard,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: blueDeep,
        linearTrackColor: Color(0xFFE7E1D6),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE7E1D6),
        space: 24,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: Brightness.dark,
      surface: darkBg,
    ).copyWith(
      primary: const Color(0xFF4F8CFF),
      onPrimary: const Color(0xFFFFFFFF),
      primaryContainer: const Color(0xFF1E2A45),
      onPrimaryContainer: const Color(0xFFDCE6F7),
      secondary: const Color(0xFF9FB2C2),
      onSecondary: const Color(0xFF1F2A33),
      secondaryContainer: const Color(0xFF35424E),
      onSecondaryContainer: const Color(0xFFDCE6EC),
      tertiary: const Color(0xFFD3A587),
      onTertiary: const Color(0xFF3A241A),
      tertiaryContainer: const Color(0xFF4A342A),
      onTertiaryContainer: const Color(0xFFF3E4DB),
      error: const Color(0xFFD89A8A),
      onError: const Color(0xFF3A1F18),
      errorContainer: darkErrorBg,
      onErrorContainer: const Color(0xFFF2D5CB),
      surface: darkBg,
      onSurface: const Color(0xFFEDEBE6),
      surfaceContainerHighest: const Color(0xFF1E2A45),
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: darkBg,
      textTheme: _textTheme(ThemeData.dark().textTheme),
      cardTheme: CardThemeData(
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        color: darkCard,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18)),
        margin: const EdgeInsets.symmetric(vertical: 4),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: darkBg,
        foregroundColor: const Color(0xFFEDEBE6),
        centerTitle: false,
        titleTextStyle: GoogleFonts.cairo(
            fontSize: 20, fontWeight: FontWeight.bold,
            color: const Color(0xFFEDEBE6)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkBg,
        elevation: 0,
        indicatorColor: const Color(0xFF1E2A45),
        labelTextStyle: WidgetStateProperty.all(
            GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w600)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCard,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF2A3A55))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF2A3A55))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: Color(0xFF4F8CFF), width: 1.5)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF4F8CFF),
          foregroundColor: const Color(0xFFFFFFFF),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.cairo(
              fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF4F8CFF),
          side: const BorderSide(color: Color(0xFF4F8CFF)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.cairo(
              fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFF4F8CFF),
        foregroundColor: Color(0xFFFFFFFF),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkCard,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: Color(0xFF4F8CFF),
        linearTrackColor: Color(0xFF1E2A45),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF1E2A45),
        space: 24,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF131C31),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
