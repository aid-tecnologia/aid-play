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
}
