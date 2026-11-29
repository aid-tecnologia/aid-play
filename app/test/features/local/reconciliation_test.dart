import 'package:aid_play/features/favorites/domain/favorite_channel.dart';
import 'package:aid_play/features/history/domain/history_entry.dart';
import 'package:aid_play/features/sync/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';

FavoriteChannel _favorite(String id, DateTime date, [String? name]) =>
    FavoriteChannel(id: id, name: name ?? id, logo: '', createdAt: date);

HistoryEntry _entry(String channelId, DateTime date, [int? id]) => HistoryEntry(
  id: id,
  channelId: channelId,
  name: channelId,
  logo: '',
  watchedAt: date,
);

RatingSnapshot _rating(String id, double score, DateTime date) =>
    RatingSnapshot(id: id, score: score, updatedAt: date);

void main() {
  test('favoritos: união por channel_id preservando o mais recente', () {
    final d1 = DateTime.utc(2026, 1, 1);
    final d2 = DateTime.utc(2026, 2, 1);
    final d3 = DateTime.utc(2026, 3, 1);
    final d4 = DateTime.utc(2026, 4, 1);

    final local = [_favorite('a', d1, 'local'), _favorite('b', d3)];
    final remote = [_favorite('a', d2, 'remoto'), _favorite('c', d4)];

    final merged = reconcileFavorites(local, remote);

    expect(merged.map((item) => item.id), ['c', 'b', 'a']);
    expect(merged.lastWhere((item) => item.id == 'a').name, 'remoto');
    expect(reconcileFavorites(merged, remote), merged);
    expect(reconcileFavorites(merged, merged), merged);
  });

  test('histórico: união por canal mantendo o watched_at mais recente', () {
    final d1 = DateTime.utc(2026, 1, 1);
    final d2 = DateTime.utc(2026, 2, 1);
    final d3 = DateTime.utc(2026, 3, 1);
    final d4 = DateTime.utc(2026, 4, 1);
    final d5 = DateTime.utc(2026, 5, 1);

    final local = [_entry('a', d1, 1), _entry('b', d4, 2)];
    final remote = [_entry('a', d3, 3), _entry('a', d5, 4), _entry('c', d2, 5)];

    final merged = reconcileHistory(local, remote);

    expect(merged.map((item) => item.channelId), ['a', 'b', 'c']);
    expect(merged.first.watchedAt, d5);
    expect(merged.first.id, 4);
    expect(reconcileHistory(merged, remote), merged);
    expect(reconcileHistory(merged, merged), merged);
  });

  test('avaliações: last-write-wins por updatedAt', () {
    final d1 = DateTime.utc(2026, 1, 1);
    final d2 = DateTime.utc(2026, 2, 1);
    final d3 = DateTime.utc(2026, 3, 1);
    final d4 = DateTime.utc(2026, 4, 1);

    final local = [_rating('x', 1, d1), _rating('y', 4, d3)];
    final remote = [_rating('x', 5, d2), _rating('z', 3, d4)];

    final merged = reconcileRatings(local, remote);

    expect(merged.map((item) => item.id), ['z', 'y', 'x']);
    expect(
      merged.lastWhere((item) => item.id == 'x').score,
      5,
      reason: 'remoto mais recente vence',
    );
    expect(reconcileRatings(merged, remote), merged);
    expect(reconcileRatings(merged, merged), merged);
  });

  test('empate de timestamp prefere o registro local', () {
    final date = DateTime.utc(2026, 1, 1);
    expect(
      reconcileFavorites(
        [_favorite('a', date, 'local')],
        [_favorite('a', date, 'remoto')],
      ).single.name,
      'local',
    );
    expect(
      reconcileRatings(
        [_rating('a', 2, date)],
        [_rating('a', 5, date)],
      ).single.score,
      2,
    );
  });

  test('listas vazias permanecem vazias', () {
    expect(reconcileFavorites(const [], const []), isEmpty);
    expect(reconcileHistory(const [], const []), isEmpty);
    expect(reconcileRatings(const [], const []), isEmpty);
  });
}
