import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Tema escuro do AID Play, construído a partir dos tokens do ADR-009 e da
/// escala tipográfica de `specs/aid_play/DESIGN.md`.
class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'Inter';

  /// Estilo tipográfico canônico: tamanho, peso, altura da linha e tracking
  /// vêm do frontmatter do DESIGN.md (valores em px convertidos para `height`).
  static TextStyle _type(
    double size,
    int weight,
    double lineHeight,
    double letterSpacing,
  ) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: FontWeight.values[(weight ~/ 100) - 1],
      height: lineHeight / size,
      letterSpacing: letterSpacing,
      fontVariations: <FontVariation>[FontVariation('wght', weight.toDouble())],
    );
  }

  static ThemeData get dark {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primaryContainer,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          primaryContainer: AppColors.primaryContainer,
          onPrimaryContainer: AppColors.onPrimaryContainer,
          secondary: AppColors.secondary,
          onSecondary: AppColors.onSecondary,
          secondaryContainer: AppColors.secondaryContainer,
          onSecondaryContainer: AppColors.onSecondaryContainer,
          tertiary: AppColors.tertiary,
          onTertiary: AppColors.onTertiary,
          tertiaryContainer: AppColors.tertiaryContainer,
          onTertiaryContainer: AppColors.onTertiaryContainer,
          error: AppColors.error,
          onError: AppColors.onError,
          errorContainer: AppColors.errorContainer,
          onErrorContainer: AppColors.onErrorContainer,
          surface: AppColors.surface,
          onSurface: AppColors.onSurface,
          onSurfaceVariant: AppColors.onSurfaceVariant,
          outline: AppColors.outline,
          outlineVariant: AppColors.outlineVariant,
          inverseSurface: AppColors.inverseSurface,
          onInverseSurface: AppColors.onInverseSurface,
          inversePrimary: AppColors.inversePrimary,
          surfaceTint: AppColors.surfaceTint,
          // fromSeed gera tons diferentes do spec; fixamos todos os níveis.
          surfaceContainerLowest: AppColors.surfaceLowest,
          surfaceContainerLow: AppColors.surfaceLow,
          surfaceContainer: AppColors.surfaceContainer,
          surfaceContainerHigh: AppColors.surfaceHigh,
          surfaceContainerHighest: AppColors.surfaceHighest,
        );

    final textTheme = TextTheme(
      displayLarge: _type(28, 700, 34, -0.56), // display-lg-mobile
      displayMedium: _type(36, 700, 44, -0.72), // display-lg
      displaySmall: _type(24, 700, 32, -0.36), // headline-lg
      headlineLarge: _type(24, 700, 32, -0.36), // headline-lg
      headlineMedium: _type(20, 600, 28, -0.20), // headline-md
      headlineSmall: _type(18, 600, 24, -0.09), // title-lg
      titleLarge: _type(18, 600, 24, -0.09), // title-lg
      titleMedium: _type(16, 600, 22, 0), // title-md
      titleSmall: _type(16, 600, 22, 0), // title-md
      bodyLarge: _type(16, 400, 24, 0), // body-lg
      bodyMedium: _type(14, 400, 20, 0), // body-md
      bodySmall: _type(12, 500, 16, 0.12), // caption
      labelLarge: _type(14, 600, 20, 0.14), // label-lg
      labelMedium: _type(14, 600, 20, 0.14), // label-lg
      labelSmall: _type(12, 500, 16, 0.12), // caption
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.surface,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primaryContainer,
      ),
      // DESIGN.md §Buttons: primário é `primary-container` (#7657f6), raio 12
      // e altura mínima de 48. Sem isso o M3 usa `primary` (lavanda).
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: AppColors.onPrimaryContainer,
          disabledBackgroundColor: AppColors.surfaceHigh,
          disabledForegroundColor: AppColors.onSurfaceVariant,
          minimumSize: const Size(64, 48),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      // Segmentos selecionados em violeta (spec), não no teal do gerador.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.primaryContainer
                : AppColors.surfaceHigh,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.onPrimaryContainer
                : AppColors.onSurface,
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.outlineVariant),
          ),
        ),
      ),
      // Inputs do protótipo: caixa preenchida `surface-container-low`, raio 12,
      // sem contorno; foco em violeta.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.onSurfaceVariant,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.primaryContainer,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      ),
      // Pills do protótipo: formato estádio, sem check e com fundo violeta
      // quando selecionados.
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceHigh,
        selectedColor: AppColors.primaryContainer,
        disabledColor: AppColors.surfaceLow,
        labelStyle: textTheme.labelLarge?.copyWith(color: AppColors.onSurface),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          color: AppColors.onPrimaryContainer,
        ),
        side: const BorderSide(color: AppColors.outlineVariant),
        shape: const StadiumBorder(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
    );
  }
}
