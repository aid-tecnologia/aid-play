import 'report.dart';

/// Porta de domínio das denúncias: uma por usuário e alvo.
abstract interface class ReportRepository {
  /// Denúncias do usuário autenticado, com o estado inicial incluído.
  Stream<List<Report>> watchMine();

  /// Lista das próprias denúncias (RLS impede ler as de outros usuários).
  Future<List<Report>> listMine();

  /// Retorna a denúncia anterior do usuário para o mesmo alvo, se houver.
  Future<Report?> findMine({
    required String targetType,
    required String targetId,
  });

  /// Cria a denúncia com `status = open`.
  ///
  /// Idempotente: se o usuário já denunciou o alvo, retorna a denúncia
  /// existente em vez de duplicar (UNIQUE user_id/target_type/target_id).
  Future<Report> create({
    required String targetType,
    required String targetId,
    required String reason,
    String? description,
  });
}
