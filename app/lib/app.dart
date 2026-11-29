import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';

/// Raiz visual do aplicativo. A navegação real será adicionada na Fase 2.
class AidPlayApp extends StatelessWidget {
  const AidPlayApp({super.key, this.config = const AppConfig.dev()});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AID Play',
      theme: AppTheme.dark,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('AID Play')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.live_tv_rounded, size: 64),
              const SizedBox(height: 16),
              const Text('Infraestrutura da Fase 0 pronta'),
              const SizedBox(height: 8),
              Text('Ambiente: ${config.flavor.name}'),
            ],
          ),
        ),
      ),
    );
  }
}
