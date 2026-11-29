import 'package:material_ui/material_ui.dart';

import '../../catalog/presentation/catalog_screen.dart';

/// Tela inicial provisória da Fase 0/1 — substituída na Fase 2.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AID Play'),
        actions: [
          IconButton(
            tooltip: 'Catálogo',
            icon: const Icon(Icons.list_alt_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CatalogScreen()),
            ),
          ),
        ],
      ),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.live_tv_rounded, size: 64),
            SizedBox(height: 16),
            Text('Infraestrutura das Fases 0 e 1 pronta'),
          ],
        ),
      ),
    );
  }
}
