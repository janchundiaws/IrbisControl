import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        background: AppColors.background,
        surface: AppColors.surface,
        error: AppColors.error,
        onPrimary: AppColors.onPrimary,
        onSecondary: AppColors.onSecondary,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
      ),
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: AppConstants.fontFamilyBody,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: AppConstants.fontFamilyHeading,
          fontSize: AppConstants.fontSizeDisplay,
        ),
        displayMedium: TextStyle(
          fontFamily: AppConstants.fontFamilyHeading,
          fontSize: AppConstants.fontSizeDisplay,
        ),
        displaySmall: TextStyle(
          fontFamily: AppConstants.fontFamilyHeading,
          fontSize: AppConstants.fontSizeDisplay,
        ),
        headlineLarge: TextStyle(
          fontFamily: AppConstants.fontFamilyHeading,
          fontSize: AppConstants.fontSizeDisplay,
        ),
        headlineMedium: TextStyle(
          fontFamily: AppConstants.fontFamilyHeading,
          fontSize: AppConstants.fontSizeDisplay,
        ),
        headlineSmall: TextStyle(
          fontFamily: AppConstants.fontFamilyHeading,
          fontSize: AppConstants.fontSizeTitle,
        ),
        titleLarge: TextStyle(
          fontFamily: AppConstants.fontFamilyHeading,
          fontSize: AppConstants.fontSizeTitle,
        ),
        titleMedium: TextStyle(
          fontFamily: AppConstants.fontFamilyHeading,
          fontSize: AppConstants.fontSizeTitle,
        ),
        titleSmall: TextStyle(
          fontFamily: AppConstants.fontFamilyBody,
          fontSize: AppConstants.fontSizeBody,
        ),
        bodyLarge: TextStyle(
          fontFamily: AppConstants.fontFamilyBody,
          fontSize: AppConstants.fontSizeBody,
        ),
        bodyMedium: TextStyle(
          fontFamily: AppConstants.fontFamilyBody,
          fontSize: AppConstants.fontSizeBody,
        ),
        bodySmall: TextStyle(
          fontFamily: AppConstants.fontFamilyBody,
          fontSize: AppConstants.fontSizeSmall,
        ),
        labelLarge: TextStyle(
          fontFamily: AppConstants.fontFamilyBody,
          fontSize: AppConstants.fontSizeBody,
        ),
        labelMedium: TextStyle(
          fontFamily: AppConstants.fontFamilyBody,
          fontSize: AppConstants.fontSizeSmall,
        ),
        labelSmall: TextStyle(
          fontFamily: AppConstants.fontFamilyBody,
          fontSize: AppConstants.fontSizeSmall,
        ),
      ),
      
      // Barra superior (TopAppBar)
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceContainerLowest,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.onSurfaceVariant),
        titleTextStyle: TextStyle(
          color: AppColors.primary,
          fontSize: AppConstants.fontSizeTitle,
          fontWeight: FontWeight.bold,
          fontFamily: AppConstants.fontFamilyHeading,
        ),
      ),
      
      // Estilo de los Inputs / Form Fields
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        hintStyle: const TextStyle(
          color: Color(0x8045464D), // Opacidad del 50% para el marcador de posición
          fontSize: AppConstants.fontSizeBody,
          fontFamily: AppConstants.fontFamilyBody,
        ),
        labelStyle: const TextStyle(
          color: AppColors.onSurfaceVariant,
          fontSize: AppConstants.fontSizeSmall,
          fontWeight: FontWeight.w600,
          fontFamily: AppConstants.fontFamilyBody,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          borderSide: const BorderSide(color: AppColors.secondary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
      ),
      
      // Botón principal
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size(double.infinity, 44),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          ),
          textStyle: const TextStyle(
            fontSize: AppConstants.fontSizeBody,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.05,
            fontFamily: AppConstants.fontFamilyBody,
          ),
        ),
      ),
      
      // Botón secundario / contorno
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.secondary,
          side: const BorderSide(color: AppColors.outlineVariant),
          minimumSize: const Size(double.infinity, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          ),
          textStyle: const TextStyle(
            fontSize: AppConstants.fontSizeBody,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.05,
            fontFamily: AppConstants.fontFamilyBody,
          ),
        ),
      ),
    );
  }
}
