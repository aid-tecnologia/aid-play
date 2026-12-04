import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Versão instalada do app, lida do pacote (não do texto do l10n).
///
/// Exibida no splash e em Configurações. O resultado é cacheado para evitar
/// múltiplas chamadas ao platform channel.
class AppVersion {
  const AppVersion._();

  static Future<String>? _future;

  /// Retorna algo como `v1.0.1-dev (2)`; em caso de falha, apenas `v`.
  static Future<String> load() {
    return _future ??= PackageInfo.fromPlatform()
        .then((info) {
          final build = info.buildNumber.isEmpty
              ? ''
              : ' (${info.buildNumber})';
          return 'v${info.version}$build';
        })
        .catchError((_) => 'v');
  }
}

/// Versão do app para widgets que já usam Riverpod (perfil, configurações).
final appVersionProvider = FutureProvider<String>((ref) => AppVersion.load());
