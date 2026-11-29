// ignore_for_file: avoid_print
// Verificação manual do cliente HTTP do catálogo (requer rede).
// Executar: dart run tool/verify_catalog.dart
import 'package:aid_play/features/catalog/data/catalog_remote_source.dart';

Future<void> main() async {
  final source = HttpCatalogRemoteSource();
  final manifest = await source.fetchManifest();
  print('versão: ${manifest.version}');
  print('canais: ${manifest.counts['channels']}, streams: ${manifest.counts['streams']}');

  final chunk = manifest.chunks.firstWhere(
    (item) => item.kind == 'channels' && item.country == 'br',
  );
  final channels = await source.fetchChunk(chunk);
  print('chunk br: ${channels.length} canais (checksum conferido)');

  final aliases = await source.fetchAliases(manifest.checksums['aliases.json.gz']!);
  print('aliases: ${aliases.length}');
}
