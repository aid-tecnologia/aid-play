/// Converte um código ISO 3166-1 alpha-2 em emoji de bandeira.
String countryFlag(String code) {
  if (code.length != 2) return '🌐';
  final upper = code.toUpperCase();
  return String.fromCharCodes([
    upper.codeUnitAt(0) - 65 + 0x1F1E6,
    upper.codeUnitAt(1) - 65 + 0x1F1E6,
  ]);
}
