import 'package:material_ui/material_ui.dart';

/// Tokens canônicos do design system (`specs/aid_play/DESIGN.md`, ADR-009).
///
/// Não usar valores hex diretamente nos componentes: sempre referenciar
/// estes tokens para manter os 18 protótipos e o aplicativo alinhados.
class AppColors {
  const AppColors._();

  static const Color surface = Color(0xFF111318);
  static const Color surfaceLowest = Color(0xFF0C0E13);
  static const Color surfaceLow = Color(0xFF1A1B21);
  static const Color surfaceContainer = Color(0xFF1E1F25);
  static const Color surfaceHigh = Color(0xFF282A2F);
  static const Color surfaceHighest = Color(0xFF33353A);
  static const Color onSurface = Color(0xFFE2E2E9);
  static const Color onSurfaceVariant = Color(0xFFC9C4D8);
  static const Color outline = Color(0xFF938EA1);
  static const Color outlineVariant = Color(0xFF484555);
  static const Color surfaceTint = Color(0xFFCABEFF);

  static const Color primary = Color(0xFFCABEFF);
  static const Color onPrimary = Color(0xFF31009A);
  static const Color primaryContainer = Color(0xFF7657F6);
  static const Color onPrimaryContainer = Color(0xFFFFFAFF);
  static const Color inversePrimary = Color(0xFF603EDF);

  static const Color secondary = Color(0xFF44DDBC);
  static const Color onSecondary = Color(0xFF00382D);
  static const Color secondaryContainer = Color(0xFF00BE9F);
  static const Color onSecondaryContainer = Color(0xFF004639);

  static const Color tertiary = Color(0xFFFFB781);
  static const Color onTertiary = Color(0xFF4E2600);
  static const Color tertiaryContainer = Color(0xFFB25D00);
  static const Color onTertiaryContainer = Color(0xFFFFFAF8);

  static const Color error = Color(0xFFFFB4AB);
  static const Color onError = Color(0xFF690005);
  static const Color errorContainer = Color(0xFF93000A);
  static const Color onErrorContainer = Color(0xFFFFDAD6);

  static const Color inverseSurface = Color(0xFFE2E2E9);
  static const Color onInverseSurface = Color(0xFF2E3036);
}
