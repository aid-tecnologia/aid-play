import 'package:aid_play/features/catalog/data/catalog_local_source.dart';
import 'package:aid_play/features/catalog/data/catalog_remote_source.dart';
import 'package:aid_play/features/catalog/data/catalog_repository_impl.dart';
import 'package:aid_play/features/catalog/domain/catalog_models.dart';
import 'package:flutter_test/flutter_test.dart';

final _manifest = CatalogManifest(
  version: 'v1',
  generatedAt: '2026-11-29T00:00:00Z',
  encoding: 'gzip',
  counts: const {'channels': 1, 'streams': 1},
  chunks: const [
    CatalogChunk(
      kind: 'channels',
      country: 'br',
      path: 'channels/br.json.gz',
      count: 1,
      checksum: 'a',
    ),
    CatalogChunk(
      kind: 'streams',
      country: 'br',
      path: 'streams/br.json.gz',
      count: 1,
      checksum: 'b',
    ),
  ],
  checksums: const {
    'aliases.json.gz': 'c',
    'countries.json.gz': 'd',
    'languages.json.gz': 'e',
    'categories.json.gz': 'f',
  },
);

final _channels = [
  CatalogChannel.fromJson({
    'id': 'Globo.br',
    'name': 'Globo',
    'country': 'br',
    'languages': ['por'],
    'categories': ['news'],
    'logo': 'https://example.invalid/g.png',
    'website': '',
    'active': true,
    'lastChecked': '2026-11-29T00:00:00Z',
  }),
];

final _streams = [
  CatalogStream.fromJson({
    'id': 'Globo.br@HD',
    'channelId': 'Globo.br',
    'name': 'Globo HD',
    'url': 'https://example.invalid/g.m3u8',
    'format': 'hls',
  }),
];

class FakeRemote implements CatalogRemoteSource {
  FakeRemote({this.failChecksum = false, this.offline = false});

  bool failChecksum;
  bool offline;
  int downloads = 0;

  @override
  Future<CatalogManifest> fetchManifest() async {
    if (offline) throw StateError('sem rede');
    return _manifest;
  }

  @override
  Future<List<dynamic>> fetchChunk(CatalogChunk chunk) async {
    downloads++;
    if (failChecksum) {
      throw const CatalogChecksumException('channels/br.json.gz');
    }
    return switch (chunk.kind) {
      'channels' => _channels.map((item) => item.toJson()).toList(),
      'streams' => _streams.map((item) => item.toJson()).toList(),
      _ => throw StateError('chunk desconhecido'),
    };
  }

  @override
  Future<Map<String, String>> fetchAliases(String checksum) async => const {
    'Old.br': 'Globo.br',
  };

  @override
  Future<List<dynamic>> fetchReference(String path, String checksum) async =>
      switch (path) {
        'countries.json.gz' => const [
          {'code': 'br', 'name': 'Brazil', 'flag': '🇧🇷'},
        ],
        'languages.json.gz' => const [
          {'code': 'por', 'name': 'Portuguese'},
        ],
        'categories.json.gz' => const [
          {'id': 'news', 'name': 'News'},
        ],
        _ => const [],
      };

  @override
  Future<Map<String, String>> fetchInvalidStreams() async => const {};
}

class FakeLocal implements CatalogLocalSource {
  List<CatalogChannel> channels = [];
  List<CatalogStream> streams = [];
  Map<String, String> aliases = {};
  Map<String, String> streamHealth = {};
  Map<String, String> countries = {};
  Map<String, String> countryFlags = {};
  Map<String, String> languages = {};
  Map<String, String> categories = {};
  int healthUpdates = 0;
  String? version;
  DateTime? syncedAt;

  @override
  Future<void> replaceAll({
    required List<CatalogChannel> channels,
    required List<CatalogStream> streams,
    required Map<String, String> aliases,
  }) async {
    this.channels = channels;
    this.streams = streams;
    this.aliases = aliases;
  }

  @override
  Future<void> updateStreamHealth(Map<String, String> failures) async {
    streamHealth = failures;
    healthUpdates++;
  }

  @override
  Future<CatalogPage> query(CatalogQuery query) async {
    var items = channels.where((channel) {
      if (query.country != null && channel.country != query.country) {
        return false;
      }
      if (query.language != null &&
          !channel.languages.contains(query.language)) {
        return false;
      }
      if (query.category != null &&
          !channel.categories.contains(query.category)) {
        return false;
      }
      if (query.search.isNotEmpty &&
          !channel.name.toLowerCase().contains(query.search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    final total = items.length;
    items = items.skip(query.offset).take(query.limit).toList();
    return CatalogPage(items: items, total: total, offset: query.offset);
  }

  @override
  Future<CatalogFacets> facets() async => const CatalogFacets(
    countries: {'br': 1},
    languages: {'por': 1},
    categories: {'news': 1},
  );

  @override
  Future<void> replaceReferences({
    required Map<String, String> countries,
    required Map<String, String> countryFlags,
    required Map<String, String> languages,
    required Map<String, String> categories,
  }) async {
    this.countries = countries;
    this.countryFlags = countryFlags;
    this.languages = languages;
    this.categories = categories;
  }

  @override
  Future<CatalogLabels> labels() async => CatalogLabels(
    countries: countries,
    countryFlags: countryFlags,
    languages: languages,
    categories: categories,
  );

  @override
  Future<CatalogChannel?> channelById(String channelId) async {
    for (final channel in channels) {
      if (channel.id == channelId) return channel;
    }
    return null;
  }

  @override
  Future<List<CatalogStream>> streamsFor(String channelId) async =>
      streams.where((item) => item.channelId == channelId).toList();

  @override
  Future<String?> manifestVersion() async => version;

  @override
  Future<DateTime?> lastSyncedAt() async => syncedAt;

  @override
  Future<void> setManifest({
    required String version,
    required DateTime syncedAt,
  }) async {
    this.version = version;
    this.syncedAt = syncedAt;
  }

  @override
  Future<void> clear() async {
    channels = [];
    streams = [];
    aliases = {};
    version = null;
  }
}

void main() {
  test('sincroniza manifest, chunks e aliases uma única vez', () async {
    final remote = FakeRemote();
    final local = FakeLocal();
    final repository = CatalogRepositoryImpl(remote: remote, local: local);

    final manifest = await repository.sync();
    expect(manifest?.version, 'v1');
    expect(local.channels.single.id, 'Globo.br');
    expect(local.aliases['Old.br'], 'Globo.br');
    expect(local.version, 'v1');
    expect(remote.downloads, 2);
    expect((await repository.streamsFor('Globo.br')).single.format, 'hls');

    await repository.sync();
    expect(
      remote.downloads,
      2,
      reason: 'segunda sincronização reaproveita o cache',
    );
  });

  test('aplica filtros e paginação na consulta local', () async {
    final repository = CatalogRepositoryImpl(
      remote: FakeRemote(),
      local: FakeLocal(),
    );
    await repository.sync();

    final found = await repository.query(
      const CatalogQuery(
        country: 'br',
        language: 'por',
        category: 'news',
        search: 'globo',
      ),
    );
    expect(found.total, 1);
    expect(found.items.single.name, 'Globo');

    final empty = await repository.query(const CatalogQuery(country: 'us'));
    expect(empty.items, isEmpty);
  });

  test('checksum inválido preserva o cache em vez de propagar', () async {
    final local = FakeLocal();
    final repository = CatalogRepositoryImpl(
      remote: FakeRemote(failChecksum: true),
      local: local,
    );
    expect(await repository.sync(), isNull);
    expect(local.channels, isEmpty);
  });

  test('sem rede mantém o catálogo local consultável', () async {
    final local = FakeLocal();
    final online = CatalogRepositoryImpl(remote: FakeRemote(), local: local);
    await online.sync();
    expect(local.channels, isNotEmpty);

    final offline = CatalogRepositoryImpl(
      remote: FakeRemote(offline: true),
      local: local,
    );
    expect(await offline.sync(), isNull);
    final page = await offline.query(const CatalogQuery());
    expect(page.items.single.name, 'Globo');
    expect(local.channels, isNotEmpty);
  });

  test('persiste os nomes das facetas a partir das referências', () async {
    final repository = CatalogRepositoryImpl(
      remote: FakeRemote(),
      local: FakeLocal(),
    );
    await repository.sync();

    final labels = await repository.labels();
    expect(labels.countryName('br'), 'Brazil');
    expect(labels.flag('br'), '🇧🇷');
    expect(labels.languageName('por'), 'Portuguese');
    expect(labels.categoryName('news'), 'News');
    // Código sem nome conhecido cai para o próprio código em maiúsculas.
    expect(labels.languageName('jpn'), 'JPN');
    expect(labels.countryName('zz'), 'ZZ');
  });
}
