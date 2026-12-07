import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  // Deben coincidir con los nombres de `family` en pubspec.yaml.
  static const _serif = 'Playfair Display';
  static const _sans = 'Lato';

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static TextStyle? _s(TextStyle? style) => style?.copyWith(fontFamily: _serif);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.leather,
      brightness: brightness,
      primary: isLight ? AppColors.leather : AppColors.gold,
      onPrimary: isLight ? AppColors.cream : AppColors.night,
      secondary: AppColors.olive,
      surface: isLight ? AppColors.cream : AppColors.night,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: _sans,
    );

    final t = base.textTheme;
    final textTheme = t.copyWith(
      displayLarge: _s(t.displayLarge),
      displayMedium: _s(t.displayMedium),
      displaySmall: _s(t.displaySmall),
      headlineLarge: _s(t.headlineLarge),
      headlineMedium: _s(t.headlineMedium),
      headlineSmall: _s(t.headlineSmall),
      titleLarge: _s(t.titleLarge),
    );

    final appBarFg = isLight ? AppColors.cream : AppColors.gold;
    final surfaceCard = isLight ? AppColors.parchment : AppColors.nightSurface;
    final goldLine = AppColors.gold.withValues(alpha: 0.4);
    final accent = isLight ? AppColors.leather : AppColors.gold;

    final fieldRadius = BorderRadius.circular(12);
    OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      textTheme: textTheme,
      scaffoldBackgroundColor: isLight ? AppColors.cream : AppColors.night,
      appBarTheme: AppBarTheme(
        backgroundColor: isLight ? AppColors.leather : AppColors.night,
        foregroundColor: appBarFg,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: _serif,
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: appBarFg,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: goldLine),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: fieldRadius),
          textStyle: const TextStyle(
            fontFamily: _sans,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: BorderSide(color: AppColors.gold.withValues(alpha: 0.7)),
          shape: RoundedRectangleBorder(borderRadius: fieldRadius),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: isLight ? AppColors.ivory : AppColors.nightSurface,
        border: fieldBorder(goldLine),
        enabledBorder: fieldBorder(goldLine),
        focusedBorder: fieldBorder(AppColors.gold, 2),
        errorBorder: fieldBorder(scheme.error),
        focusedErrorBorder: fieldBorder(scheme.error, 2),
        prefixIconColor: accent,
        floatingLabelStyle: TextStyle(color: accent),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceCard,
        selectedColor: AppColors.gold.withValues(alpha: isLight ? 0.35 : 0.3),
        checkmarkColor: accent,
        side: BorderSide(color: goldLine),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: _sans,
          color: isLight ? AppColors.leather : AppColors.cream,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceCard,
        indicatorColor: AppColors.gold.withValues(alpha: isLight ? 0.35 : 0.25),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? accent
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: _sans,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.bold
                : FontWeight.normal,
            color: states.contains(WidgetState.selected)
                ? accent
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surfaceCard,
        indicatorColor: AppColors.gold.withValues(alpha: isLight ? 0.35 : 0.25),
        selectedIconTheme: IconThemeData(color: accent),
        selectedLabelTextStyle: TextStyle(
          fontFamily: _sans,
          fontWeight: FontWeight.bold,
          color: accent,
        ),
      ),
      listTileTheme: ListTileThemeData(iconColor: accent),
      dividerTheme: DividerThemeData(color: goldLine, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isLight ? AppColors.leather : AppColors.nightSurface,
        contentTextStyle: const TextStyle(
          fontFamily: _sans,
          color: AppColors.cream,
        ),
        actionTextColor: AppColors.gold,
        shape: RoundedRectangleBorder(borderRadius: fieldRadius),
      ),
    );
  }
}
