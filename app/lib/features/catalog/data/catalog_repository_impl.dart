import '../domain/catalog_models.dart';
import '../domain/catalog_repository.dart';
import 'catalog_local_source.dart';
import 'catalog_remote_source.dart';

/// Orquestra manifest + chunks, checksum e persistência local.
class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl({required this.remote, required this.local});

  /// Países carregados no primeiro uso — evita centenas de requisições (ADR-002).
  /// Um conjunto vazio explícito em `sync` significa "todos os países".
  static const defaultCountries = <String>{
    'br',
    'us',
    'uk',
    'pt',
    'es',
    'fr',
    'de',
    'it',
    'jp',
  };

  final CatalogRemoteSource remote;
  final CatalogLocalSource local;

  @override
  Future<CatalogManifest?> sync({
    Set<String>? countries,
    bool force = false,
  }) async {
    final CatalogManifest manifest;
    try {
      manifest = await remote.fetchManifest();
    } catch (_) {
      // Sem rede: mantém o catálogo já persistido e segue em modo offline.
      return null;
    }
    // O relatório de saúde muda mais vezes que o catálogo; buscar sempre mantém
    // a visibilidade dos canais sincronizada com a curadoria mais recente.
    try {
      await local.updateStreamHealth(await remote.fetchInvalidStreams());
    } catch (_) {
      // Sem relatório, mantém o último retrato de saúde conhecido.
    }
    final cached = await local.manifestVersion();
    if (!force && cached == manifest.version) return manifest;

    final selected = countries == null
        ? manifest.chunks
              .where((chunk) => defaultCountries.contains(chunk.country))
              .toList()
        : countries.isEmpty
        ? manifest.chunks
        : manifest.chunks
              .where((chunk) => countries.contains(chunk.country))
              .toList();

    final channels = <CatalogChannel>[];
    final streams = <CatalogStream>[];
    try {
      for (final chunk in selected) {
        final items = await remote.fetchChunk(chunk);
        switch (chunk.kind) {
          case 'channels':
            channels.addAll(
              items.whereType<Map<String, dynamic>>().map(
                CatalogChannel.fromJson,
              ),
            );
          case 'streams':
            streams.addAll(
              items.whereType<Map<String, dynamic>>().map(
                CatalogStream.fromJson,
              ),
            );
        }
      }
    } catch (_) {
      // Um chunk corrompido/inacessível não deve apagar o cache existente.
      return null;
    }

    final aliasesChecksum = manifest.checksums['aliases.json.gz'];
    Map<String, String> aliases = const <String, String>{};
    if (aliasesChecksum != null) {
      try {
        aliases = await remote.fetchAliases(aliasesChecksum);
      } catch (_) {
        // Alias indisponível não deve impedir o uso do catálogo em cache.
      }
    }

    await local.replaceAll(
      channels: channels,
      streams: streams,
      aliases: aliases,
    );
    await local.setManifest(
      version: manifest.version,
      syncedAt: DateTime.now().toUtc(),
    );
    return manifest;
  }

  @override
  Future<CatalogManifest?> cachedManifest() async {
    final version = await local.manifestVersion();
    if (version == null) return null;
    final manifest = await remote.fetchManifest();
    return manifest.version == version ? manifest : null;
  }

  @override
  Future<CatalogPage> query(CatalogQuery query) => local.query(query);

  @override
  Future<CatalogFacets> facets() => local.facets();

  @override
  Future<CatalogChannel?> channelById(String channelId) =>
      local.channelById(channelId);

  @override
  Future<List<CatalogStream>> streamsFor(String channelId) =>
      local.streamsFor(channelId);

  @override
  Future<void> clear() => local.clear();
}
