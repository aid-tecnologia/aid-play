import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/catalog_local_source.dart';
import '../data/catalog_remote_source.dart';
import '../data/catalog_repository_impl.dart';
import '../domain/catalog_models.dart';
import '../domain/catalog_repository.dart';

final catalogRepositoryProvider = FutureProvider<CatalogRepository>((
  ref,
) async {
  final local = await SqliteCatalogSource.create();
  return CatalogRepositoryImpl(remote: HttpCatalogRemoteSource(), local: local);
});

final catalogFacetsProvider = FutureProvider<CatalogFacets>((ref) async {
  final repository = await ref.watch(catalogRepositoryProvider.future);
  await ref.watch(catalogManifestProvider.future);
  return repository.facets();
});

/// Nomes legíveis (país/idioma/categoria) para as pills de filtro.
final catalogLabelsProvider = FutureProvider<CatalogLabels>((ref) async {
  final repository = await ref.watch(catalogRepositoryProvider.future);
  await ref.watch(catalogManifestProvider.future);
  return repository.labels();
});

final catalogManifestProvider = FutureProvider<CatalogManifest?>((ref) async {
  final repository = await ref.watch(catalogRepositoryProvider.future);
  return repository.sync();
});

final catalogPageProvider = FutureProvider.family<CatalogPage, CatalogQuery>((
  ref,
  query,
) async {
  final repository = await ref.watch(catalogRepositoryProvider.future);
  await ref.watch(catalogManifestProvider.future);
  return repository.query(query);
});

final channelDetailsProvider = FutureProvider.family<CatalogChannel?, String>((
  ref,
  channelId,
) async {
  final repository = await ref.watch(catalogRepositoryProvider.future);
  await ref.watch(catalogManifestProvider.future);
  return repository.channelById(channelId);
});

final streamSourcesProvider =
    FutureProvider.family<List<CatalogStream>, String>((ref, channelId) async {
      final repository = await ref.watch(catalogRepositoryProvider.future);
      return repository.streamsFor(channelId);
    });

class CatalogQueryNotifier extends Notifier<CatalogQuery> {
  @override
  CatalogQuery build() => const CatalogQuery();

  // `copyWith` não limpa campos nulos (usa `??`), então os filtros são
  // reescritos por completo para permitir voltar ao "Todos" (ADR-011).
  void setCountry(String? value) => state = CatalogQuery(
    country: value,
    language: state.language,
    category: state.category,
    search: state.search,
    limit: state.limit,
  );

  void setLanguage(String? value) => state = CatalogQuery(
    language: value,
    country: state.country,
    category: state.category,
    search: state.search,
    limit: state.limit,
  );

  void setCategory(String? value) => state = CatalogQuery(
    category: value,
    country: state.country,
    language: state.language,
    search: state.search,
    limit: state.limit,
  );

  void setSearch(String value) =>
      state = state.copyWith(search: value, offset: 0);

  void nextPage() => state = state.copyWith(offset: state.offset + state.limit);
}

final catalogQueryProvider =
    NotifierProvider<CatalogQueryNotifier, CatalogQuery>(
      CatalogQueryNotifier.new,
    );
