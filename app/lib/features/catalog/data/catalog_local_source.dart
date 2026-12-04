import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/catalog_models.dart';

/// Persistência local do catálogo (ADR-002): consultas paginadas sem rede.
abstract interface class CatalogLocalSource {
  Future<void> replaceAll({
    required List<CatalogChannel> channels,
    required List<CatalogStream> streams,
    required Map<String, String> aliases,
  });

  /// Atualiza o retrato de saúde das fontes e recalcula canais ativos.
  Future<void> updateStreamHealth(Map<String, String> failures);

  Future<CatalogPage> query(CatalogQuery query);

  Future<CatalogFacets> facets();

  /// Substitui os nomes de países/idiomas/categorias usados como rótulo.
  Future<void> replaceReferences({
    required Map<String, String> countries,
    required Map<String, String> countryFlags,
    required Map<String, String> languages,
    required Map<String, String> categories,
  });

  /// Nomes legíveis das facetas para exibição nas pills.
  Future<CatalogLabels> labels();

  Future<CatalogChannel?> channelById(String channelId);

  Future<List<CatalogStream>> streamsFor(String channelId);

  Future<String?> manifestVersion();

  Future<DateTime?> lastSyncedAt();

  Future<void> setManifest({
    required String version,
    required DateTime syncedAt,
  });

  Future<void> clear();
}

extension _Encode on List<String> {
  String get encoded => ';${join(';')};';
}

class SqliteCatalogSource implements CatalogLocalSource {
  SqliteCatalogSource(this._db);

  final Database _db;

  /// Fontes com timeout/erro de rede são mantidas: podem estar apenas lentas
  /// e ainda reproduzir. Só falhas permanentes desqualificam um canal.
  static const _permanentFailures = {
    'http_error',
    'invalid_playlist',
    'curated',
  };

  /// "Sem fonte" significa literalmente nenhuma transmissão listada. Um canal
  /// com transmissões é exibido como LIVE: se uma fonte falhar, o player faz
  /// fallback; a curadoria remove fontes mortas na próxima geração do catálogo.
  static const _recomputeActive = '''
    UPDATE channels SET active = CASE
      WHEN deprecated = 0
        AND EXISTS (
          SELECT 1 FROM streams s
          WHERE s.channel_id = channels.id
            AND lower(s.name) NOT LIKE '%geo-block%'
            AND lower(s.name) NOT LIKE '%geoblock%'
        )
      THEN 1 ELSE 0 END
  ''';

  static Future<SqliteCatalogSource> create() async {
    final directory = await getApplicationDocumentsDirectory();
    final db = await openDatabase(
      p.join(directory.path, 'aid_play_catalog.db'),
      version: 9,
      onCreate: (database, _) async {
        await _createSchema(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // O IPTV-org repete o mesmo `id` em fontes diferentes de um canal
          // (ex.: ESPN.br@SD em duas URLs). O PRIMARY KEY antigo fazia a
          // segunda fonte sobrescrever a primeira, deixando o player sem
          // alternativa quando a URL sobrevivente estava fora do ar.
          await database.execute('''
            CREATE TABLE streams_v2 (
              id TEXT NOT NULL,
              channel_id TEXT NOT NULL,
              name TEXT NOT NULL,
              url TEXT NOT NULL,
              format TEXT NOT NULL,
              PRIMARY KEY (channel_id, id, url)
            )
          ''');
          await database.execute('''
            INSERT INTO streams_v2 (id, channel_id, name, url, format)
            SELECT id, channel_id, name, url, format FROM streams
          ''');
          await database.execute('DROP TABLE streams');
          await database.execute('ALTER TABLE streams_v2 RENAME TO streams');
          await database.execute(
            'CREATE INDEX idx_streams_channel ON streams(channel_id)',
          );
          // Força o próximo sync a baixar os chunks e recuperar as fontes
          // perdidas pelo PRIMARY KEY antigo.
          await database.execute(
            "DELETE FROM meta WHERE key = 'manifest_version'",
          );
        }
        if (oldVersion < 5) {
          // Saúde das fontes passa a vir do relatório remoto, atualizado pelo
          // job diário. Recalcula os ativos assim que o sync buscar o relatório.
          await database.execute('''
            CREATE TABLE IF NOT EXISTS stream_health (
              url TEXT PRIMARY KEY,
              reason TEXT NOT NULL
            )
          ''');
          await database.execute(
            "DELETE FROM meta WHERE key = 'manifest_version'",
          );
          await database.execute(_recomputeActive);
        }
        if (oldVersion < 6) {
          // Regra ajustada: basta uma fonte funcionando para o canal aparecer.
          await database.execute(_recomputeActive);
        }
        if (oldVersion < 7) {
          // Timeout/erro de rede não são falhas definitivas: fontes lentas
          // ainda podem reproduzir (ex.: GloboNews responde em ~8 s).
          await database.execute(
            "DELETE FROM stream_health WHERE reason NOT IN "
            "('http_error', 'invalid_playlist', 'curated')",
          );
          await database.execute(_recomputeActive);
        }
        if (oldVersion < 8) {
          // Canais com transmissões listadas voltam a ser LIVE, mesmo que o
          // relatório de saúde marque alguma fonte como falha.
          await database.execute(_recomputeActive);
        }
        if (oldVersion < 9) {
          // Nomes de países/idiomas/categorias para rótulo das pills.
          await _createReferenceTables(database);
        }
      },
    );
    return SqliteCatalogSource(db);
  }

  static Future<void> _createReferenceTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS ref_countries (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        flag TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS ref_languages (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS ref_categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createSchema(Database database) async {
    await database.execute('''
      CREATE TABLE channels (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        country TEXT NOT NULL,
        languages TEXT NOT NULL,
        categories TEXT NOT NULL,
        logo TEXT NOT NULL,
        website TEXT NOT NULL,
        active INTEGER NOT NULL,
        deprecated INTEGER NOT NULL,
        replaced_by TEXT NOT NULL,
        last_checked TEXT,
        search_name TEXT NOT NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX idx_channels_country ON channels(country)',
    );
    await database.execute('''
      CREATE TABLE streams (
        id TEXT NOT NULL,
        channel_id TEXT NOT NULL,
        name TEXT NOT NULL,
        url TEXT NOT NULL,
        format TEXT NOT NULL,
        PRIMARY KEY (channel_id, id, url)
      )
    ''');
    await database.execute(
      'CREATE INDEX idx_streams_channel ON streams(channel_id)',
    );
    await database.execute(
      'CREATE TABLE aliases (old_id TEXT PRIMARY KEY, canonical_id TEXT NOT NULL)',
    );
    await database.execute(
      'CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await database.execute('''
      CREATE TABLE stream_health (
        url TEXT PRIMARY KEY,
        reason TEXT NOT NULL
      )
    ''');
    await _createReferenceTables(database);
  }

  @override
  Future<void> replaceAll({
    required List<CatalogChannel> channels,
    required List<CatalogStream> streams,
    required Map<String, String> aliases,
  }) async {
    final batch = _db.batch();
    batch.delete('channels');
    batch.delete('streams');
    batch.delete('aliases');
    for (final channel in channels) {
      batch.insert('channels', {
        'id': channel.id,
        'name': channel.name,
        'country': channel.country,
        'languages': channel.languages.encoded,
        'categories': channel.categories.encoded,
        'logo': channel.logo,
        'website': channel.website,
        'active': channel.active ? 1 : 0,
        'deprecated': channel.deprecated ? 1 : 0,
        'replaced_by': channel.replacedBy,
        'last_checked': channel.lastChecked?.toIso8601String(),
        'search_name': channel.name.toLowerCase(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final stream in streams) {
      batch.insert('streams', {
        'id': stream.id,
        'channel_id': stream.channelId,
        'name': stream.name,
        'url': stream.url,
        'format': stream.format,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    batch.execute(_recomputeActive);
    for (final entry in aliases.entries) {
      batch.insert('aliases', {
        'old_id': entry.key,
        'canonical_id': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> updateStreamHealth(Map<String, String> failures) async {
    final batch = _db.batch();
    batch.delete('stream_health');
    for (final entry in failures.entries) {
      if (!_permanentFailures.contains(entry.value)) continue;
      batch.insert('stream_health', {'url': entry.key, 'reason': entry.value});
    }
    batch.execute(_recomputeActive);
    await batch.commit(noResult: true);
  }

  @override
  Future<CatalogPage> query(CatalogQuery query) async {
    // Canais sem fonte boa continuam listados (com selo de indisponível);
    // `active DESC` mantém os que podem ser assistidos no topo.
    final buffer = StringBuffer();
    final arguments = <Object>[];

    final country = query.country;
    if (country != null && country.isNotEmpty) {
      buffer.write('country = ? AND ');
      arguments.add(country);
    }
    final language = query.language;
    if (language != null && language.isNotEmpty) {
      buffer.write('languages LIKE ? AND ');
      arguments.add('%;$language;%');
    }
    final category = query.category;
    if (category != null && category.isNotEmpty) {
      buffer.write('categories LIKE ? AND ');
      arguments.add('%;$category;%');
    }
    if (query.search.isNotEmpty) {
      buffer.write('search_name LIKE ? AND ');
      arguments.add('%${query.search.toLowerCase()}%');
    }
    final where = buffer.isEmpty
        ? ''
        : buffer.toString().substring(0, buffer.length - 5);

    final rows = await _db.query(
      'channels',
      where: where.isEmpty ? null : where,
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: 'active DESC, name COLLATE NOCASE ASC',
      limit: query.limit,
      offset: query.offset,
    );
    final counts = await _db.rawQuery(
      'SELECT COUNT(*) AS total FROM channels${where.isEmpty ? '' : ' WHERE $where'}',
      arguments.isEmpty ? null : arguments,
    );
    final total = (counts.first['total'] as int?) ?? 0;

    return CatalogPage(
      items: rows.map((row) => _channelFromRow(row)).toList(),
      total: total,
      offset: query.offset,
    );
  }

  @override
  Future<CatalogFacets> facets() async {
    final rows = await _db.query(
      'channels',
      columns: ['country', 'languages', 'categories'],
    );
    final countries = <String, int>{};
    final languages = <String, int>{};
    final categories = <String, int>{};
    for (final row in rows) {
      final country = row['country'] as String?;
      if (country != null && country.isNotEmpty) {
        countries[country] = (countries[country] ?? 0) + 1;
      }
      for (final language in _decode(row['languages'] as String?)) {
        languages[language] = (languages[language] ?? 0) + 1;
      }
      for (final category in _decode(row['categories'] as String?)) {
        categories[category] = (categories[category] ?? 0) + 1;
      }
    }
    return CatalogFacets(
      countries: Map.fromEntries(
        countries.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
      ),
      languages: Map.fromEntries(
        languages.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
      ),
      categories: Map.fromEntries(
        categories.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
      ),
    );
  }

  @override
  Future<void> replaceReferences({
    required Map<String, String> countries,
    required Map<String, String> countryFlags,
    required Map<String, String> languages,
    required Map<String, String> categories,
  }) async {
    final batch = _db.batch();
    batch.delete('ref_countries');
    batch.delete('ref_languages');
    batch.delete('ref_categories');
    for (final entry in countries.entries) {
      batch.insert('ref_countries', {
        'code': entry.key,
        'name': entry.value,
        'flag': countryFlags[entry.key] ?? '',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final entry in languages.entries) {
      batch.insert('ref_languages', {
        'code': entry.key,
        'name': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final entry in categories.entries) {
      batch.insert('ref_categories', {
        'id': entry.key,
        'name': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<CatalogLabels> labels() async {
    final countries = <String, String>{};
    final countryFlags = <String, String>{};
    for (final row in await _db.query('ref_countries')) {
      final code = row['code'] as String?;
      if (code == null) continue;
      countries[code] = (row['name'] as String?) ?? code;
      final flag = row['flag'] as String?;
      if (flag != null && flag.isNotEmpty) countryFlags[code] = flag;
    }
    final languages = <String, String>{};
    for (final row in await _db.query('ref_languages')) {
      final code = row['code'] as String?;
      if (code != null) languages[code] = (row['name'] as String?) ?? code;
    }
    final categories = <String, String>{};
    for (final row in await _db.query('ref_categories')) {
      final id = row['id'] as String?;
      if (id != null) categories[id] = (row['name'] as String?) ?? id;
    }
    return CatalogLabels(
      countries: countries,
      countryFlags: countryFlags,
      languages: languages,
      categories: categories,
    );
  }

  @override
  Future<CatalogChannel?> channelById(String channelId) async {
    final rows = await _db.query(
      'channels',
      where: 'id = ?',
      whereArgs: [channelId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _channelFromRow(rows.first);
  }

  @override
  Future<List<CatalogStream>> streamsFor(String channelId) async {
    final rows = await _db.query(
      'streams',
      where: 'channel_id = ?',
      whereArgs: [channelId],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows
        .map(
          (row) => CatalogStream(
            id: row['id'] as String,
            channelId: row['channel_id'] as String,
            name: row['name'] as String,
            url: row['url'] as String,
            format: row['format'] as String,
          ),
        )
        .toList();
  }

  @override
  Future<String?> manifestVersion() => _value('manifest_version');

  @override
  Future<DateTime?> lastSyncedAt() async {
    final value = await _value('last_synced_at');
    return value == null ? null : DateTime.tryParse(value);
  }

  @override
  Future<void> setManifest({
    required String version,
    required DateTime syncedAt,
  }) async {
    await _db.insert('meta', {
      'key': 'manifest_version',
      'value': version,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await _db.insert('meta', {
      'key': 'last_synced_at',
      'value': syncedAt.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> clear() async {
    await _db.delete('channels');
    await _db.delete('streams');
    await _db.delete('aliases');
    await _db.delete('meta');
    await _db.delete('stream_health');
  }

  Future<String?> _value(String key) async {
    final rows = await _db.query('meta', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  CatalogChannel _channelFromRow(Map<String, Object?> row) => CatalogChannel(
    id: row['id'] as String,
    name: row['name'] as String,
    country: row['country'] as String,
    languages: _decode(row['languages'] as String?),
    categories: _decode(row['categories'] as String?),
    logo: row['logo'] as String? ?? '',
    website: row['website'] as String? ?? '',
    active: row['active'] == 1,
    deprecated: row['deprecated'] == 1,
    replacedBy: row['replaced_by'] as String? ?? '',
    lastChecked: DateTime.tryParse(row['last_checked'] as String? ?? ''),
  );

  List<String> _decode(String? value) {
    if (value == null || value.length < 2) return const <String>[];
    return value
        .substring(1, value.length - 1)
        .split(';')
        .where((item) => item.isNotEmpty)
        .toList();
  }
}
