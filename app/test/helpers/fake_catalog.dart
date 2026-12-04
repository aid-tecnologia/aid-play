import 'package:aid_play/features/catalog/domain/catalog_models.dart';
import 'package:aid_play/features/catalog/domain/catalog_repository.dart';

final _channels = [
  CatalogChannel(
    id: 'Globo.br',
    name: 'Globo',
    country: 'br',
    languages: const ['por'],
    categories: const ['news', 'general'],
    logo: '',
    website: '',
    active: true,
    deprecated: false,
    replacedBy: '',
    lastChecked: DateTime.utc(2026, 11, 29),
  ),
  CatalogChannel(
    id: 'CNN.us',
    name: 'CNN International',
    country: 'us',
    languages: const ['eng'],
    categories: const ['news'],
    logo: '',
    website: '',
    active: true,
    deprecated: false,
    replacedBy: '',
    lastChecked: DateTime.utc(2026, 11, 29),
  ),
];

final _streams = [
  CatalogStream(
    id: 'Globo.br@HD',
    channelId: 'Globo.br',
    name: 'Globo HD',
    url: 'https://example.invalid/globo.m3u8',
    format: 'hls',
  ),
  CatalogStream(
    id: 'Globo.br@SD',
    channelId: 'Globo.br',
    name: 'Globo SD (backup)',
    url: 'https://example.invalid/globo-backup.m3u8',
    format: 'hls',
  ),
];

const _manifest = CatalogManifest(
  version: 'test',
  generatedAt: '2026-11-29T00:00:00Z',
  encoding: 'gzip',
  counts: {'channels': 2, 'streams': 1},
  chunks: [],
  checksums: {},
);

/// Repositório em memória para widget tests (sem SQLite, rede ou path_provider).
class FakeCatalogRepository implements CatalogRepository {
  @override
  Future<CatalogManifest?> sync({
    Set<String>? countries,
    bool force = false,
  }) async => _manifest;

  @override
  Future<CatalogManifest?> cachedManifest() async => _manifest;

  @override
  Future<CatalogPage> query(CatalogQuery query) async {
    var items = _channels.where((channel) {
      if (query.country != null && channel.country != query.country) {
        return false;
      }
      if (query.category != null &&
          !channel.categories.contains(query.category)) {
        return false;
      }
      if (query.language != null &&
          !channel.languages.contains(query.language)) {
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
    countries: {'br': 1, 'us': 1},
    languages: {'por': 1, 'eng': 1},
    categories: {'news': 2, 'general': 1},
  );

  @override
  Future<CatalogLabels> labels() async => const CatalogLabels(
    countries: {'br': 'Brazil', 'us': 'United States'},
    countryFlags: {'br': '🇧🇷', 'us': '🇺🇸'},
    languages: {'por': 'Portuguese', 'eng': 'English'},
    categories: {'news': 'News', 'general': 'General'},
  );

  @override
  Future<CatalogChannel?> channelById(String channelId) async {
    for (final channel in _channels) {
      if (channel.id == channelId) {
        return channel;
      }
    }
    return null;
  }

  @override
  Future<List<CatalogStream>> streamsFor(String channelId) async =>
      _streams.where((item) => item.channelId == channelId).toList();

  @override
  Future<void> clear() async {}
}
