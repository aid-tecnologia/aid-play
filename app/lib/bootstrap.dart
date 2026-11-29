import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/telemetry/app_telemetry.dart';

/// Inicialização comum aos flavors `dev` e `prod`.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment(flavor);
  await AppTelemetry.initialize();

  runApp(ProviderScope(child: AidPlayApp(config: config)));
}
