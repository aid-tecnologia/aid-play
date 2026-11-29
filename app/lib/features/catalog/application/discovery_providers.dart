import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ratings/data/rating_providers.dart';

/// Rankings agregados no servidor, sem PII (ADR-007).
///
/// As RPCs são criadas em `supabase/migrations/0002_discovery.sql`.
/// Se ainda não estiverem aplicadas, o app degrada para lista vazia e
/// mantém a ordenação local.
final popularChannelIdsProvider = FutureProvider<List<String>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const <String>[];
  try {
    final rows = await client.rpc(
      'get_popular_channels',
      params: {'p_limit': 30},
    );
    return (rows as List<dynamic>)
        .map((row) => (row as Map<String, dynamic>)['channel_id'] as String)
        .toList();
  } catch (_) {
    return const <String>[];
  }
});

final topRatedChannelIdsProvider = FutureProvider<List<String>>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const <String>[];
  try {
    final rows = await client.rpc(
      'get_top_rated_channels',
      params: {'p_limit': 30},
    );
    return (rows as List<dynamic>)
        .map((row) => (row as Map<String, dynamic>)['channel_id'] as String)
        .toList();
  } catch (_) {
    return const <String>[];
  }
});
