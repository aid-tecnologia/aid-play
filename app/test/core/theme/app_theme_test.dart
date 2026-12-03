import 'package:aid_play/core/theme/app_colors.dart';
import 'package:aid_play/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('tema escuro usa os tokens canônicos do DESIGN.md', () {
    final theme = AppTheme.dark;
    final scheme = theme.colorScheme;

    expect(theme.useMaterial3, isTrue);
    expect(scheme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, AppColors.surface);
    expect(scheme.primary, AppColors.primary);
    expect(scheme.primaryContainer, AppColors.primaryContainer);
    expect(scheme.secondary, AppColors.secondary);
    expect(scheme.error, AppColors.error);
    expect(scheme.surface, AppColors.surface);
    expect(scheme.onSurface, AppColors.onSurface);
    expect(scheme.outlineVariant, AppColors.outlineVariant);
  });

  test('surfaceContainer usa os tokens canônicos, não os do fromSeed', () {
    final scheme = AppTheme.dark.colorScheme;

    expect(scheme.surfaceContainerLowest, AppColors.surfaceLowest);
    expect(scheme.surfaceContainerLow, AppColors.surfaceLow);
    expect(scheme.surfaceContainer, AppColors.surfaceContainer);
    expect(scheme.surfaceContainerHigh, AppColors.surfaceHigh);
    expect(scheme.surfaceContainerHighest, AppColors.surfaceHighest);
  });

  test('chips usam pills do protótipo', () {
    final chip = AppTheme.dark.chipTheme;

    expect(chip.backgroundColor, AppColors.surfaceHigh);
    expect(chip.selectedColor, AppColors.primaryContainer);
    expect(chip.showCheckmark, isFalse);
    expect(chip.shape, isA<StadiumBorder>());
  });

  test('tipografia segue a escala do DESIGN.md', () {
    final text = AppTheme.dark.textTheme;

    expect(text.displayLarge?.fontSize, 28);
    expect(text.displayLarge?.fontWeight, FontWeight.w700);
    expect(text.displayLarge?.letterSpacing, -0.56);
    expect(text.headlineMedium?.fontSize, 20);
    expect(text.headlineMedium?.fontWeight, FontWeight.w600);
    expect(text.titleLarge?.fontSize, 18);
    expect(text.titleMedium?.fontSize, 16);
    expect(text.bodyMedium?.fontSize, 14);
    expect(text.bodyMedium?.fontWeight, FontWeight.w400);
    expect(text.labelLarge?.fontWeight, FontWeight.w600);
    expect(text.bodyMedium?.fontFamily, AppTheme.fontFamily);
  });
}
