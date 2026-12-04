import 'dart:convert';
import 'dart:io' as io;

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../domain/catalog_models.dart';

/// Implementação HTTP do catálogo publicado pelo GitHub Actions.
abstract interface class CatalogRemoteSource {
  Future<CatalogManifest> fetchManifest();

  Future<List<dynamic>> fetchChunk(CatalogChunk chunk);

  /// Baixa um catálogo de referência (países/idiomas/categorias) por checksum.
  Future<List<dynamic>> fetchReference(String path, String checksum);

  Future<Map<String, String>> fetchAliases(String checksum);

  /// Retrato de saúde das fontes (URL → motivo da falha), publicado pelo job diário.
  Future<Map<String, String>> fetchInvalidStreams();
}

class CatalogChecksumException implements Exception {
  const CatalogChecksumException(this.path);

  final String path;

  @override
  String toString() => 'Checksum inválido para $path';
}

class HttpCatalogRemoteSource implements CatalogRemoteSource {
  HttpCatalogRemoteSource({Dio? dio, this.baseUrl = defaultBaseUrl})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
            ),
          );

  static const defaultBaseUrl =
      'https://raw.githubusercontent.com/aid-tecnologia/aid-play/main/catalog/generated';
  static const reportsBaseUrl =
      'https://raw.githubusercontent.com/aid-tecnologia/aid-play/main/catalog/reports';

  final Dio _dio;
  final String baseUrl;

  @override
  Future<CatalogManifest> fetchManifest() async {
    final response = await _dio.get<String>(
      '$baseUrl/manifest.json',
      options: Options(responseType: ResponseType.plain),
    );
    final decoded = jsonDecode(response.data!) as Map<String, dynamic>;
    return CatalogManifest.fromJson(decoded);
  }

  @override
  Future<List<dynamic>> fetchChunk(CatalogChunk chunk) async {
    final bytes = await _download(chunk.path, chunk.checksum);
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! List<dynamic>) {
      throw FormatException('Chunk não é uma lista: ${chunk.path}');
    }
    return decoded;
  }

  @override
  Future<Map<String, String>> fetchInvalidStreams() async {
    final response = await _dio.get<String>(
      '$reportsBaseUrl/invalid-streams.json',
      options: Options(responseType: ResponseType.plain),
    );
    final decoded = jsonDecode(response.data!) as List<dynamic>;
    return {
      for (final item in decoded)
        if (item is Map<String, dynamic> && item['url'] is String)
          item['url'] as String: (item['reason'] as String?) ?? '',
    };
  }

  @override
  Future<Map<String, String>> fetchAliases(String checksum) async {
    final bytes = await _download('aliases.json.gz', checksum);
    final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    return decoded.map((key, value) => MapEntry(key, value.toString()));
  }

  @override
  Future<List<dynamic>> fetchReference(String path, String checksum) async {
    final bytes = await _download(path, checksum);
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! List<dynamic>) {
      throw FormatException('Referência não é uma lista: $path');
    }
    return decoded;
  }

  Future<List<int>> _download(String path, String expectedChecksum) async {
    final response = await _dio.get<List<int>>(
      '$baseUrl/$path',
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data!;
    if (sha256.convert(bytes).toString() != expectedChecksum) {
      throw CatalogChecksumException(path);
    }
    return io.gzip.decode(bytes);
  }
}
