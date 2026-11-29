/// Ambientes suportados pelo aplicativo (Flutter flavors).
enum Flavor { dev, prod }

/// Configuração injetada por `--dart-define` — nenhum segredo é versionado.
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
  });

  const AppConfig.dev()
    : flavor = Flavor.dev,
      supabaseUrl = '',
      supabaseAnonKey = '';

  final Flavor flavor;
  final String supabaseUrl;
  final String supabaseAnonKey;

  bool get isDev => flavor == Flavor.dev;

  bool get hasSupabase => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static AppConfig fromEnvironment(Flavor flavor) {
    return AppConfig(
      flavor: flavor,
      supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
    );
  }
}
