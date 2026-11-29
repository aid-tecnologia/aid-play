import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/home/presentation/home_screen.dart';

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
      home: const HomeScreen(),
    );
  }
}
