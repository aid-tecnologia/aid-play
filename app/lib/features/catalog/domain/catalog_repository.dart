import 'catalog_models.dart';

/// Porta de domínio: desacopla regras de negócio de SQLite/Supabase/HTTP.
abstract interface class CatalogRepository {
  /// Baixa o manifest e os chunks de interesse, validando checksums.
  Future<CatalogManifest?> sync({Set<String>? countries, bool force = false});

  Future<CatalogManifest?> cachedManifest();

  Future<CatalogPage> query(CatalogQuery query);

  Future<CatalogFacets> facets();

  Future<CatalogLabels> labels();

  Future<CatalogChannel?> channelById(String channelId);

  Future<List<CatalogStream>> streamsFor(String channelId);

  Future<void> clear();
}
