import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guardas estáticos para correções que só se observam no aparelho/catálogo:
/// - fontes com o mesmo `id` (ESPN.br@SD) não podem se sobrescrever no SQLite;
/// - streams HTTP do catálogo precisam de cleartext permitido no Android.
void main() {
  test('streams usam chave composta e forçam re-sync na migração', () {
    final source = File('lib/features/catalog/data/catalog_local_source.dart')
        .readAsStringSync();
    expect(source, contains('PRIMARY KEY (channel_id, id, url)'));
    expect(source, contains("DELETE FROM meta WHERE key = 'manifest_version'"));
  });

  test(
    'canais sem fonte reproduzível são desativados e saem das listagens',
    () {
      final source = File('lib/features/catalog/data/catalog_local_source.dart')
          .readAsStringSync();
      expect(source, contains("lower(s.name) NOT LIKE '%geo-block%'"));
      expect(source, contains("lower(s.name) NOT LIKE '%geoblock%'"));
      expect(source, contains('lower(s.name) NOT LIKE \'%geo-block%\''));
      // Canais sem transmissões continuam listados (com selo), não filtrados.
      expect(source, contains("final buffer = StringBuffer();"));
    },
  );

  test('saúde das fontes vem do relatório remoto e controla o active', () {
    final local = File('lib/features/catalog/data/catalog_local_source.dart')
        .readAsStringSync();
    expect(local, contains('CREATE TABLE stream_health'));
    expect(local, contains('batch.execute(_recomputeActive)'));
    expect(local, contains('if (oldVersion < 5)'));
    expect(local, contains('if (oldVersion < 6)'));
    expect(local, contains('if (oldVersion < 7)'));
    expect(local, contains('if (oldVersion < 8)'));
    expect(local, contains("_permanentFailures.contains(entry.value)"));

    final remote = File('lib/features/catalog/data/catalog_remote_source.dart')
        .readAsStringSync();
    expect(remote, contains('fetchInvalidStreams'));
    expect(remote, contains('invalid-streams.json'));

    final repository = File(
      'lib/features/catalog/data/catalog_repository_impl.dart',
    ).readAsStringSync();
    expect(repository, contains('local.updateStreamHealth'));

    expect(
      File('../catalog/reports/invalid-streams.json').existsSync(),
      isTrue,
    );
    expect(
      File('../catalog/curation/blocked-streams.json').existsSync(),
      isTrue,
    );
  });

  test('Android permite cleartext para as fontes HTTP do catálogo', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(
      manifest,
      contains('android:networkSecurityConfig="@xml/network_security_config"'),
    );
    final config = File(
      'android/app/src/main/res/xml/network_security_config.xml',
    ).readAsStringSync();
    expect(config, contains('cleartextTrafficPermitted="true"'));
  });
}
