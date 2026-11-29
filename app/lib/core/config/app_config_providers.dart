import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_config.dart';

/// Sobrescrito no `bootstrap` com o flavor e as variáveis de ambiente reais.
final appConfigProvider = Provider<AppConfig>((ref) => const AppConfig.dev());
