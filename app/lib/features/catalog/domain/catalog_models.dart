// Modelos do catálogo. Os campos espelham `catalog/generated/manifest.json`
// e os chunks gzip gerados pelo importador (ADR-002).

import '../../../shared/utils/country_flag.dart';

String _text(dynamic value) => value?.toString() ?? '';

List<String> _stringList(dynamic value) => value is List
    ? value.map((item) => item.toString()).toList()
    : const <String>[];

bool _bool(dynamic value) => value == true || value == 1 || value == 'true';

class CatalogChannel {
  const CatalogChannel({
    required this.id,
    required this.name,
    required this.country,
    required this.languages,
    required this.categories,
    required this.logo,
    required this.website,
    required this.active,
    required this.deprecated,
    required this.replacedBy,
    required this.lastChecked,
  });

  final String id;
  final String name;
  final String country;
  final List<String> languages;
  final List<String> categories;
  final String logo;
  final String website;
  final bool active;
  final bool deprecated;
  final String replacedBy;
  final DateTime? lastChecked;

  factory CatalogChannel.fromJson(Map<String, dynamic> json) => CatalogChannel(
    id: _text(json['id']),
    name: _text(json['name']),
    country: _text(json['country']),
    languages: _stringList(json['languages']),
    categories: _stringList(json['categories']),
    logo: _text(json['logo']),
    website: _text(json['website']),
    active: _bool(json['active']),
    deprecated: _bool(json['deprecated']),
    replacedBy: _text(json['replacedBy']),
    lastChecked: DateTime.tryParse(_text(json['lastChecked'])),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'country': country,
    'languages': languages,
    'categories': categories,
    'logo': logo,
    'website': website,
    'active': active,
    'deprecated': deprecated,
    'replacedBy': replacedBy,
    'lastChecked': lastChecked?.toIso8601String(),
  };
}

/// Linha secundária derivada dos dados do catálogo (ex.: `UK • general`),
/// usada em banners de canal — modal de avaliação e player.
extension CatalogChannelMeta on CatalogChannel {
  String get metaLine {
    final country = this.country.toUpperCase();
    if (categories.isEmpty) return country;
    return '$country • ${categories.first}';
  }
}

class CatalogStream {
  const CatalogStream({
    required this.id,
    required this.channelId,
    required this.name,
    required this.url,
    required this.format,
  });

  final String id;
  final String channelId;
  final String name;
  final String url;
  final String format;

  factory CatalogStream.fromJson(Map<String, dynamic> json) => CatalogStream(
    id: _text(json['id']),
    channelId: _text(json['channelId']),
    name: _text(json['name']),
    url: _text(json['url']),
    format: _text(json['format']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'channelId': channelId,
    'name': name,
    'url': url,
    'format': format,
  };
}

class CatalogChunk {
  const CatalogChunk({
    required this.kind,
    required this.country,
    required this.path,
    required this.count,
    required this.checksum,
  });

  final String kind;
  final String country;
  final String path;
  final int count;
  final String checksum;

  factory CatalogChunk.fromJson(Map<String, dynamic> json) => CatalogChunk(
    kind: _text(json['kind']),
    country: _text(json['country']),
    path: _text(json['path']),
    count: (json['count'] as num?)?.toInt() ?? 0,
    checksum: _text(json['checksum']),
  );
}

class CatalogManifest {
  const CatalogManifest({
    required this.version,
    required this.generatedAt,
    required this.encoding,
    required this.counts,
    required this.chunks,
    required this.checksums,
  });

  final String version;
  final String generatedAt;
  final String encoding;
  final Map<String, int> counts;
  final List<CatalogChunk> chunks;
  final Map<String, String> checksums;

  factory CatalogManifest.fromJson(Map<String, dynamic> json) =>
      CatalogManifest(
        version: _text(json['version']),
        generatedAt: _text(json['generatedAt']),
        encoding: _text(json['encoding']),
        counts: (json['counts'] as Map<String, dynamic>? ?? const {}).map(
          (key, value) => MapEntry(key, (value as num).toInt()),
        ),
        chunks: (json['chunks'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CatalogChunk.fromJson)
            .toList(),
        checksums: (json['checksums'] as Map<String, dynamic>? ?? const {}).map(
          (key, value) => MapEntry(key, value.toString()),
        ),
      );
}

class CatalogQuery {
  const CatalogQuery({
    this.country,
    this.language,
    this.category,
    this.search = '',
    this.offset = 0,
    this.limit = 20,
  });

  final String? country;
  final String? language;
  final String? category;
  final String search;
  final int offset;
  final int limit;

  CatalogQuery copyWith({
    String? country,
    String? language,
    String? category,
    String? search,
    int? offset,
    int? limit,
  }) => CatalogQuery(
    country: country ?? this.country,
    language: language ?? this.language,
    category: category ?? this.category,
    search: search ?? this.search,
    offset: offset ?? this.offset,
    limit: limit ?? this.limit,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatalogQuery &&
          other.country == country &&
          other.language == language &&
          other.category == category &&
          other.search == search &&
          other.offset == offset &&
          other.limit == limit;

  @override
  int get hashCode =>
      Object.hash(country, language, category, search, offset, limit);
}

class CatalogFacets {
  const CatalogFacets({
    required this.countries,
    required this.languages,
    required this.categories,
  });

  final Map<String, int> countries;
  final Map<String, int> languages;
  final Map<String, int> categories;
}

/// Nomes legíveis das facetas, carregados dos catálogos de referência
/// (`countries/languages/categories.json.gz`). Os canais guardam só os
/// códigos; estas tabelas dão o rótulo exibido nas pills de filtro.
class CatalogLabels {
  const CatalogLabels({
    this.countries = const {},
    this.countryFlags = const {},
    this.languages = const {},
    this.categories = const {},
  });

  /// Código ISO 3166-1 do país → nome ("United States").
  final Map<String, String> countries;

  /// Código do país → emoji da bandeira, quando o catálogo o fornece.
  final Map<String, String> countryFlags;

  /// Código ISO 639 do idioma → nome ("English").
  final Map<String, String> languages;

  /// Id da categoria → nome ("General").
  final Map<String, String> categories;

  static const empty = CatalogLabels();

  String countryName(String code) => countries[code] ?? code.toUpperCase();

  String languageName(String code) => languages[code] ?? code.toUpperCase();

  String categoryName(String id) => categories[id] ?? id;

  String flag(String code) => countryFlags[code] ?? countryFlag(code);
}

class CatalogPage {
  const CatalogPage({
    required this.items,
    required this.total,
    required this.offset,
  });

  final List<CatalogChannel> items;
  final int total;
  final int offset;
}
