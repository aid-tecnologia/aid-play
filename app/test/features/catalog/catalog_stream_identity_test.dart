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

  test('canais sem fonte reproduzível são desativados e saem das listagens', () {
    final source = File(
      'lib/features/catalog/data/catalog_local_source.dart',
    ).readAsStringSync();
    expect(source, contains("lower(name) NOT LIKE '%geo-block%'"));
    expect(source, contains("lower(name) NOT LIKE '%geoblock%'"));
    expect(source, contains("StringBuffer('active = 1 AND ')"));
  });

  test('lista curada de fontes mortas é aplicada no app e no importador', () {
    final source = File(
      'lib/features/catalog/data/catalog_local_source.dart',
    ).readAsStringSync();
    expect(source, contains("rootBundle.loadString('assets/blocked_streams.json')"));
    expect(source, contains('if (oldVersion < 4)'));
    expect(source, contains('blockedUrls.contains(stream.url)'));

    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/blocked_streams.json'));
    expect(File('assets/blocked_streams.json').existsSync(), isTrue);
    expect(File('../catalog/curation/blocked-streams.json').existsSync(), isTrue);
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
