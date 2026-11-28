import 'package:flutter/material.dart';

class AppColors {
  // Background Crystal UI
  static const Color background = Color(0xFFEDF6FF);
  static const Color backgroundGradientStart = Color(0xFFD5E7FF);
  static const Color backgroundGradientEnd = Color(0xFFC1E8FF);

  // Card Glassmorphism
  static const Color card = Color(0x99FFFFFF);
  static const Color cardSolid = Color(0xFFFFFFFF);
  static const Color glassBorder = Color(0xDBFFFFFF);

  // Warna netral
  static const Color lightGray = Color(0xFFF3F8FF);
  static const Color border = Color(0xFFD6E7FA);

  // Warna utama Smart Kasir
  static const Color smartBlue = Color(0xFF087BFF);
  static const Color skyBlue = Color(0xFF21B9F0);
  static const Color iceCyan = Color(0xFF16C5EE);

  // Sidebar dan navigasi aktif
  static const Color navyActive = Color(0xFF10285C);
  static const Color menuActiveStart = Color(0xFF0782FF);
  static const Color menuActiveEnd = Color(0xFF21B9F0);

  // Emerald dan status (Identitas Utama Dipertahankan)
  static const Color primaryEmerald = Color(0xFF0CB98B);
  static const Color greenAccent = Color(0xFF10B981);
  static const Color successBackground = Color(0xFFC8FFF0);

  // Premium
  static const Color goldPremium = Color(0xFFC9A227);

  // Teks
  static const Color textPrimary = Color(0xFF10285C);
  static const Color textSecondary = Color(0xFF5F79AA);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Status dan peringatan
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFFFA000);

  // Statistik dashboard
  static const Color salesBlue = Color(0xFF087BFF);
  static const Color transactionGreen = Color(0xFF00A77B);
  static const Color productPurple = Color(0xFF8B5CF6);
  static const Color profitOrange = Color(0xFFFF9800);

  // Bayangan Crystal UI
  static const Color shadowBlue = Color(0x2B2D6CC6);
}

class AppTheme {
  static ThemeData get crystalGlassTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.smartBlue,
        primary: AppColors.smartBlue,
        secondary: AppColors.primaryEmerald,
        error: AppColors.error,
        surface: AppColors.cardSolid,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textPrimary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cardSolid.withAlpha(220),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.smartBlue, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.smartBlue,
          foregroundColor: AppColors.textOnPrimary,
          elevation: 0,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
