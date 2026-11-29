import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/catalog_providers.dart';

/// Tela provisória de validação do catálogo — substituída na Fase 2.
class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(catalogQueryProvider);
    final page = ref.watch(catalogPageProvider(query));
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo'),
        actions: [
          IconButton(
            tooltip: 'Atualizar catálogo',
            icon: const Icon(Icons.sync_rounded),
            onPressed: () {
              ref.invalidate(catalogManifestProvider);
              ref.invalidate(catalogPageProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar canal',
                prefixIcon: Icon(Icons.search_rounded),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) =>
                  ref.read(catalogQueryProvider.notifier).setSearch(value),
            ),
          ),
          Expanded(
            child: page.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Falha ao carregar catálogo: $error'),
                ),
              ),
              data: (result) => Column(
                children: [
                  Text(
                    '${result.total} canais disponíveis',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: result.items.length,
                      itemBuilder: (context, index) {
                        final channel = result.items[index];
                        return ListTile(
                          leading: channel.logo.isEmpty
                              ? const Icon(Icons.live_tv_rounded)
                              : Image.network(
                                  channel.logo,
                                  width: 40,
                                  height: 40,
                                  errorBuilder: (_, _, _) =>
                                      const Icon(Icons.live_tv_rounded),
                                ),
                          title: Text(channel.name),
                          subtitle: Text(
                            [
                              channel.country.toUpperCase(),
                              ...channel.languages,
                            ].join(' · '),
                          ),
                          trailing: channel.active
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.secondaryContainer,
                                    borderRadius: BorderRadius.circular(9999),
                                  ),
                                  child: Text(
                                    'LIVE',
                                    style: TextStyle(
                                      color: colors.onSecondaryContainer,
                                    ),
                                  ),
                                )
                              : null,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
