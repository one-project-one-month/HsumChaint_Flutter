import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFFA14F06);
  static const primaryContainer = Color(0xFFFDE6D4);
  static const onPrimaryContainer = Color(0xFF78350F);
  static const errorLight = Color(0xFFA8123C);
  static const errorDark = Color(0xFFFFA3B1);
  static const onErrorDark = Color(0xFF690005);
  static const errorContainerLight = Color(0xFFFFE4E6);
  static const onErrorContainerLight = Color(0xFF9F1239);
  static const errorContainerDark = Color(0xFF4A1526);
  static const onErrorContainerDark = Color(0xFFFFA3B1);
  static const surfaceContainerLowLight = Color(0xFFF9F6F2);
  static const surfaceContainerLight = Color(0xFFF7F2EC);
  static const surfaceContainerHighLight = Color(0xFFF4EDE6);
  static const surfaceContainerHighestLight = Color(0xFFEFE6DD);
  static const secondary = Color(0xFFD97706);
  static const scaffoldBackgroundLight = Color(0xFFFBF9F5);
  static const scaffoldBackgroundDark = Color(0xFF171412);
  static const surfaceLight = Colors.white;
  static const surfaceDark = Color(0xFF241E1A);
  static const borderLight = Color(0xFFEFE6DC);
  static const borderDark = Color(0xFF3D332A);
  static const textPrimaryLight = Color(0xFF1C1917);
  // Meets WCAG 2.2 AA (>= 4.5:1) on linen (#FBF9F5) and white.
  static const textSecondaryLight = Color(0xFF5C544E);
  static const textPrimaryDark = Color(0xFFF5F5F4);
  // Meets WCAG 2.2 AA (>= 4.5:1) on dark espresso surface (#241E1A).
  static const textSecondaryDark = Color(0xFFC4BDB7);
}

class AppTheme {
  static const background = AppColors.scaffoldBackgroundLight;
  static const textBorder = AppColors.borderLight;
  static const textFill = AppColors.surfaceLight;
  static const textTitle = AppColors.textPrimaryLight;
  static const hintText = AppColors.textSecondaryLight;
  static const buttonFill = AppColors.primary;
  static const buttonBorder = AppColors.primary;
  static const appBarBackground = AppColors.surfaceLight;
  static final lightTheme = _build(Brightness.light);
  static final darkTheme = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final surface = dark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = dark ? AppColors.borderDark : AppColors.borderLight;
    final text = dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final muted = dark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: brightness,
        ).copyWith(
          primary: dark ? const Color(0xFFF3B66B) : AppColors.primary,
          onPrimary: dark ? const Color(0xFF3B2008) : Colors.white,
          primaryContainer: dark
              ? const Color(0xFF51331A)
              : AppColors.primaryContainer,
          onPrimaryContainer: dark
              ? AppColors.primaryContainer
              : AppColors.onPrimaryContainer,
          secondaryContainer: dark
              ? const Color(0xFF51331A)
              : AppColors.primaryContainer,
          onSecondaryContainer: dark
              ? AppColors.primaryContainer
              : AppColors.onPrimaryContainer,
          secondary: dark ? const Color(0xFFF2C574) : AppColors.secondary,
          onSecondary: dark ? const Color(0xFF392300) : const Color(0xFF241500),
          error: dark ? AppColors.errorDark : AppColors.errorLight,
          onError: dark ? AppColors.onErrorDark : Colors.white,
          errorContainer: dark
              ? AppColors.errorContainerDark
              : AppColors.errorContainerLight,
          onErrorContainer: dark
              ? AppColors.onErrorContainerDark
              : AppColors.onErrorContainerLight,
          surface: surface,
          surfaceContainerLow: dark ? null : AppColors.surfaceContainerLowLight,
          surfaceContainer: dark ? null : AppColors.surfaceContainerLight,
          surfaceContainerHigh: dark
              ? null
              : AppColors.surfaceContainerHighLight,
          surfaceContainerHighest: dark
              ? null
              : AppColors.surfaceContainerHighestLight,
          onSurface: text,
          onSurfaceVariant: muted,
          outline: dark ? const Color(0xFF9C8B7D) : const Color(0xFF8A7868),
          outlineVariant: border,
        );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Padauk',
      colorScheme: scheme,
    );
    final textTheme = base.textTheme.apply(bodyColor: text, displayColor: text);
    return base.copyWith(
      scaffoldBackgroundColor: dark
          ? AppColors.scaffoldBackgroundDark
          : background,
      textTheme: textTheme.map((style) => style.copyWith(height: 1.35)),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: AppColors.onPrimaryContainer.withValues(alpha: .08),
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark
            ? const Color(0xFF2C2520)
            : AppColors.surfaceContainerLowLight,
        hintStyle: TextStyle(color: muted),
        labelStyle: TextStyle(color: muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(48, 50),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: BorderSide(
            color: dark
                ? border.withValues(alpha: 0.85)
                : scheme.outline.withValues(alpha: 0.28),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: scheme.primary,
        textColor: scheme.onPrimary,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: base.colorScheme.primary,
        headerForegroundColor: base.colorScheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: surface,
        dialHandColor: base.colorScheme.primary,
        dialBackgroundColor: base.colorScheme.surfaceContainerHighest,
        hourMinuteColor: base.colorScheme.surfaceContainerHighest,
        hourMinuteTextColor: base.colorScheme.onSurface,
        // The default 57px cuts Burmese digit tails in the fixed-height box.
        hourMinuteTextStyle: const TextStyle(
          fontFamily: 'Padauk',
          fontSize: 44,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        insetPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      ),
      dividerTheme: DividerThemeData(color: border),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

extension on TextTheme {
  TextTheme map(TextStyle Function(TextStyle) transform) {
    TextStyle? apply(TextStyle? style) =>
        style == null ? null : transform(style);
    return copyWith(
      displayLarge: apply(displayLarge),
      displayMedium: apply(displayMedium),
      displaySmall: apply(displaySmall),
      headlineLarge: apply(headlineLarge),
      headlineMedium: apply(headlineMedium),
      headlineSmall: apply(headlineSmall),
      titleLarge: apply(titleLarge),
      titleMedium: apply(titleMedium),
      titleSmall: apply(titleSmall),
      bodyLarge: apply(bodyLarge),
      bodyMedium: apply(bodyMedium),
      bodySmall: apply(bodySmall),
      labelLarge: apply(labelLarge),
      labelMedium: apply(labelMedium),
      labelSmall: apply(labelSmall),
    );
  }
}
