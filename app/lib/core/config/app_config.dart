/// Ambientes suportados pelo aplicativo (Flutter flavors).
enum Flavor { dev, prod }

/// Configuração injetada por `--dart-define-from-file` — nenhum segredo é versionado.
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
  });

  const AppConfig.dev()
    : flavor = Flavor.dev,
      supabaseUrl = '',
      supabasePublishableKey = '';

  final Flavor flavor;
  final String supabaseUrl;

  /// Publishable key do Supabase (equivalente à anon key usada pelo SDK).
  final String supabasePublishableKey;

  bool get isDev => flavor == Flavor.dev;

  bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  static AppConfig fromEnvironment(Flavor flavor) {
    const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    const legacyAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

    return AppConfig(
      flavor: flavor,
      supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
      supabasePublishableKey: publishableKey.isNotEmpty
          ? publishableKey
          : legacyAnonKey,
    );
  }
}
