import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF20113F);
  static const elevated = Color(0xFF3C246D);
  static const card = Color(0xFF513B78);
  static const accent = Color(0xFFC8F34A);
  static const text = Color(0xFFF8F6FF);
  static const muted = Color(0xFFB9B0D0);
  static const border = Color(0xFF755D9A);
}

abstract final class AppTheme {
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accent,
          onPrimary: AppColors.background,
          secondary: AppColors.elevated,
          surface: AppColors.elevated,
          onSurface: AppColors.text,
          error: Color(0xFFFF7777),
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.text,
          centerTitle: false,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.elevated,
          hintStyle: const TextStyle(color: AppColors.muted),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.accent),
          ),
        ),
      );
}
