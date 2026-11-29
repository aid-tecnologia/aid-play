import 'history_entry.dart';

/// Porta de domínio do histórico de reprodução.
abstract interface class HistoryRepository {
  /// Emite o histórico completo sempre que um evento é registrado/limpo.
  Stream<List<HistoryEntry>> watchAll();

  /// Emite no máximo [limit] eventos (padrão: "continuar assistindo").
  Stream<List<HistoryEntry>> watchRecent([int limit = 20]);

  /// Lista completa, ordenada por `watched_at DESC`.
  Future<List<HistoryEntry>> all();

  Future<List<HistoryEntry>> recent([int limit = 20]);

  Future<HistoryEntry?> last();

  Future<void> record(HistoryEntry entry);

  Future<void> clear();

  Future<int> count();

  /// Substitui o conteúdo local — usado pela reconciliação (ADR-003).
  Future<void> replaceAll(List<HistoryEntry> entries);
}
