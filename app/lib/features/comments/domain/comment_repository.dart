import 'comment.dart';

/// Porta de domínio dos comentários (CRUD próprio + denúncia).
abstract interface class CommentRepository {
  /// Comentários visíveis do canal, com o estado inicial incluído.
  Stream<List<Comment>> watchByChannel(String channelId);

  /// Apenas comentários com `status = visible` (RLS pública no Supabase).
  Future<List<Comment>> listByChannel(String channelId);

  /// Comentários visíveis de um usuário, em qualquer canal (para o perfil).
  Future<List<Comment>> listMine(String userId);

  /// Publica um comentário com `status = visible`.
  Future<Comment> create({required String channelId, required String content});

  /// Edita somente um comentário do usuário autenticado.
  Future<Comment> update({required String id, required String content});

  /// Exclui somente um comentário do usuário autenticado.
  Future<void> delete(String id);

  /// Atalho usado pela seção de comentários: cria uma denúncia do comentário.
  ///
  /// Delegado a `ReportRepository`, mantendo a unicidade por usuário/alvo.
  Future<void> report({
    required String commentId,
    required String reason,
    String? description,
  });
}
