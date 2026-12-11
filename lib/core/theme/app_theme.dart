import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF20113F);
  static const elevated = Color(0xFF3C246D);
  static const card = Color(0xFF513B78);
  static const accent = Color(0xFFC8F34A);
  static const text = Color(0xFFF8F6FF);
  // Gris lila claro: contraste alto sobre el fondo morado para textos secundarios.
  static const muted = Color(0xFFDCD5EE);
  static const border = Color(0xFF755D9A);
}

abstract final class AppTheme {
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        // Se definen todos los colores "on..." (texto e íconos encima de cada
        // color). Si faltan, Flutter usa negro y no se lee sobre el morado.
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accent,
          onPrimary: AppColors.background,
          primaryContainer: AppColors.card,
          onPrimaryContainer: AppColors.text,
          secondary: AppColors.elevated,
          onSecondary: AppColors.text,
          secondaryContainer: AppColors.elevated,
          onSecondaryContainer: AppColors.text,
          tertiary: AppColors.accent,
          onTertiary: AppColors.background,
          surface: AppColors.elevated,
          onSurface: AppColors.text,
          onSurfaceVariant: AppColors.muted,
          surfaceContainerHighest: AppColors.card,
          outline: AppColors.border,
          outlineVariant: AppColors.border,
          inverseSurface: AppColors.text,
          onInverseSurface: AppColors.background,
          error: Color(0xFFFF7777),
          onError: AppColors.background,
        ),
        fontFamily: 'Roboto',
        // Tamaños base más grandes para que la app se lea bien en el teléfono.
        textTheme: const TextTheme(
          headlineMedium: TextStyle(fontSize: 30, height: 1.15),
          titleLarge: TextStyle(fontSize: 23),
          titleMedium: TextStyle(fontSize: 19),
          titleSmall: TextStyle(fontSize: 17),
          bodyLarge: TextStyle(fontSize: 18, height: 1.45),
          bodyMedium: TextStyle(fontSize: 16, height: 1.4),
          bodySmall: TextStyle(fontSize: 14.5, height: 1.35),
          labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          labelMedium: TextStyle(fontSize: 14.5),
          labelSmall: TextStyle(fontSize: 13.5),
        ).apply(bodyColor: AppColors.text, displayColor: AppColors.text),
        listTileTheme: const ListTileThemeData(
          titleTextStyle: TextStyle(fontSize: 17, color: AppColors.text),
          subtitleTextStyle: TextStyle(fontSize: 15, color: AppColors.muted),
        ),
        // Botón desactivado: se nota que no se puede usar, pero el texto se lee.
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            disabledBackgroundColor: AppColors.card,
            disabledForegroundColor: AppColors.muted,
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            minimumSize: const Size(48, 48),
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: AppColors.card,
          contentTextStyle: TextStyle(fontSize: 16, color: AppColors.text),
          behavior: SnackBarBehavior.floating,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.text,
          centerTitle: false,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.elevated,
          hintStyle: const TextStyle(color: AppColors.muted, fontSize: 16),
          labelStyle: const TextStyle(color: AppColors.muted, fontSize: 16),
          errorStyle: const TextStyle(fontSize: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.accent),
          ),
        ),
      );
}
