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
    // Nomes de países/idiomas/categorias também mudam fora do versionamento do
    // catálogo; mantê-los sempre atualizados dá rótulo às pills de filtro.
    await _syncReferences(manifest);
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

  /// Baixa os catálogos de referência e persiste os nomes das facetas.
  ///
  /// Nunca falha o sync: sem referências, as pills caem para os códigos crus.
  Future<void> _syncReferences(CatalogManifest manifest) async {
    const names = [
      'countries.json.gz',
      'languages.json.gz',
      'categories.json.gz',
    ];
    // Se o manifest não trouxer alguma referência, mantém a anterior em vez de
    // apagar os rótulos já carregados.
    for (final name in names) {
      if (manifest.checksums[name] == null) return;
    }
    final countries = <String, String>{};
    final countryFlags = <String, String>{};
    final languages = <String, String>{};
    final categories = <String, String>{};
    try {
      for (final item in await remote.fetchReference(
        'countries.json.gz',
        manifest.checksums['countries.json.gz']!,
      )) {
        if (item is! Map) continue;
        final code = item['code']?.toString();
        if (code == null || code.isEmpty) continue;
        countries[code] = item['name']?.toString() ?? code.toUpperCase();
        final flag = item['flag']?.toString();
        if (flag != null && flag.isNotEmpty) countryFlags[code] = flag;
      }
      for (final item in await remote.fetchReference(
        'languages.json.gz',
        manifest.checksums['languages.json.gz']!,
      )) {
        if (item is! Map) continue;
        final code = item['code']?.toString();
        if (code == null || code.isEmpty) continue;
        languages[code] = item['name']?.toString() ?? code.toUpperCase();
      }
      for (final item in await remote.fetchReference(
        'categories.json.gz',
        manifest.checksums['categories.json.gz']!,
      )) {
        if (item is! Map) continue;
        final id = item['id']?.toString();
        if (id == null || id.isEmpty) continue;
        categories[id] = item['name']?.toString() ?? id;
      }
    } catch (_) {
      return;
    }
    await local.replaceReferences(
      countries: countries,
      countryFlags: countryFlags,
      languages: languages,
      categories: categories,
    );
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
  Future<CatalogLabels> labels() => local.labels();

  @override
  Future<CatalogChannel?> channelById(String channelId) =>
      local.channelById(channelId);

  @override
  Future<List<CatalogStream>> streamsFor(String channelId) =>
      local.streamsFor(channelId);

  @override
  Future<void> clear() => local.clear();
}
