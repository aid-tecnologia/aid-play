import '../favorites/domain/favorite_channel.dart';
import '../history/domain/history_entry.dart';

/// Snapshot de avaliação usado na reconciliação last-write-wins (ADR-003).
/// A persistência de avaliações chega na Fase 5; aqui a função é pura.
class RatingSnapshot {
  const RatingSnapshot({
    required this.id,
    required this.score,
    required this.updatedAt,
  });

  final String id;
  final double score;
  final DateTime updatedAt;

  factory RatingSnapshot.fromJson(Map<String, dynamic> json) => RatingSnapshot(
    id: (json['id'] ?? '').toString(),
    score: (json['score'] as num?)?.toDouble() ?? 0,
    updatedAt:
        DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
        DateTime.utc(1970),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'score': score,
    'updatedAt': updatedAt.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RatingSnapshot &&
          other.id == id &&
          other.score == score &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, score, updatedAt);
}

/// União por `channel_id`. Em caso de conflito vence o `created_at` mais recente
/// (empate: mantém o registro local). Resultado ordenado e idempotente.
List<FavoriteChannel> reconcileFavorites(
  List<FavoriteChannel> local,
  List<FavoriteChannel> remote,
) {
  final byId = <String, FavoriteChannel>{};
  for (final favorite in local) {
    _putFavorite(byId, favorite);
  }
  for (final favorite in remote) {
    _putFavorite(byId, favorite);
  }
  final result = byId.values.toList()
    ..sort((a, b) {
      final byDate = b.createdAt.compareTo(a.createdAt);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
  return List.unmodifiable(result);
}

/// União por `channel_id` mantendo apenas o `watched_at` mais recente por canal.
/// O `id` do registro vencedor é preservado; resultado ordenado e idempotente.
List<HistoryEntry> reconcileHistory(
  List<HistoryEntry> local,
  List<HistoryEntry> remote,
) {
  final byChannel = <String, HistoryEntry>{};
  for (final entry in local) {
    _putHistory(byChannel, entry);
  }
  for (final entry in remote) {
    _putHistory(byChannel, entry);
  }
  final result = byChannel.values.toList()
    ..sort((a, b) {
      final byDate = b.watchedAt.compareTo(a.watchedAt);
      if (byDate != 0) return byDate;
      final byChannelId = a.channelId.compareTo(b.channelId);
      if (byChannelId != 0) return byChannelId;
      return (a.id ?? 0).compareTo(b.id ?? 0);
    });
  return List.unmodifiable(result);
}

/// Last-write-wins por `updatedAt` (empate: mantém o registro local).
/// Resultado ordenado por data decrescente e idempotente.
List<RatingSnapshot> reconcileRatings(
  List<RatingSnapshot> local,
  List<RatingSnapshot> remote,
) {
  final byId = <String, RatingSnapshot>{};
  for (final rating in local) {
    _putRating(byId, rating);
  }
  for (final rating in remote) {
    _putRating(byId, rating);
  }
  final result = byId.values.toList()
    ..sort((a, b) {
      final byDate = b.updatedAt.compareTo(a.updatedAt);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
  return List.unmodifiable(result);
}

void _putFavorite(Map<String, FavoriteChannel> target, FavoriteChannel item) {
  final current = target[item.id];
  if (current == null || item.createdAt.isAfter(current.createdAt)) {
    target[item.id] = item;
  }
}

void _putHistory(Map<String, HistoryEntry> target, HistoryEntry item) {
  final current = target[item.channelId];
  if (current == null || item.watchedAt.isAfter(current.watchedAt)) {
    target[item.channelId] = item;
  }
}

void _putRating(Map<String, RatingSnapshot> target, RatingSnapshot item) {
  final current = target[item.id];
  if (current == null || item.updatedAt.isAfter(current.updatedAt)) {
    target[item.id] = item;
  }
}
