import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Moderação administrativa via RPC (ADR-004).
/// Nenhuma chave privilegiada fica no app: a RPC valida `is_admin()` no banco.
class ModerationRepository {
  const ModerationRepository(this._client);

  final SupabaseClient _client;

  Future<bool> isAdmin() async {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    try {
      final row = await _client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .single();
      return row['role'] == 'admin';
    } catch (_) {
      return false;
    }
  }

  Future<void> setCommentStatus(String commentId, String status) async {
    await _client.rpc(
      'set_comment_status',
      params: {'p_comment_id': commentId, 'p_status': status},
    );
  }
}

final moderationRepositoryProvider = Provider<ModerationRepository>((ref) {
  return ModerationRepository(Supabase.instance.client);
});

final isAdminProvider = FutureProvider<bool>((ref) {
  return ref.watch(moderationRepositoryProvider).isAdmin();
});
