import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/community_exceptions.dart';

/// Exige sessão ativa para escritas da comunidade.
String requireCommunityUserId(SupabaseClient client) {
  final userId = client.auth.currentUser?.id;
  if (userId == null) throw const CommunityAuthException();
  return userId;
}

/// Nomes de exibição dos autores, consultados em `profiles` (leitura pública).
///
/// `ratings.user_id` e `comments.user_id` referenciam `auth.users`, não
/// `profiles`, então um join PostgREST não é confiável; buscamos os perfis
/// separadamente e resolvemos em memória.
Future<Map<String, String>> fetchAuthorNames(
  SupabaseClient client,
  Iterable<String> userIds,
) async {
  final ids = userIds.toSet();
  if (ids.isEmpty) return <String, String>{};
  final rows = await client
      .from('profiles')
      .select('id,display_name,username')
      .inFilter('id', ids.toList());
  return <String, String>{
    for (final row in rows)
      row['id']
          as String: (row['display_name'] as String?)?.trim().isNotEmpty == true
          ? row['display_name'] as String
          : (row['username'] as String? ?? ''),
  };
}

/// Publica o estado atual em um controller de broadcast.
///
/// [requireListener] é `false` no `onListen`: nesse instante `hasListener`
/// ainda pode ser falso, e o estado inicial precisa ser emitido (ADR-003).
void pushToListeners<T>(
  StreamController<T> controller,
  Future<T> Function() load, {
  bool requireListener = true,
}) {
  if (controller.isClosed || (requireListener && !controller.hasListener)) {
    return;
  }
  unawaited(() async {
    try {
      if (!controller.isClosed) controller.add(await load());
    } catch (error, stackTrace) {
      if (!controller.isClosed) controller.addError(error, stackTrace);
    }
  }());
}
