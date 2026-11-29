import 'dart:async';

import '../domain/favorite_channel.dart';
import '../domain/favorite_repository.dart';
import 'favorites_local_source.dart';

/// Repository local: notifica os listeners depois de cada mutação.
class FavoriteRepositoryImpl implements FavoriteRepository {
  FavoriteRepositoryImpl(this._source) {
    _changes.onListen = () => unawaited(_notify());
  }

  final FavoritesLocalSource _source;
  final StreamController<List<FavoriteChannel>> _changes =
      StreamController<List<FavoriteChannel>>.broadcast();

  @override
  Stream<List<FavoriteChannel>> watchAll() => _changes.stream;

  @override
  Future<List<FavoriteChannel>> all() => _source.all();

  @override
  Future<bool> isFavorite(String channelId) => _source.isFavorite(channelId);

  @override
  Future<void> add(FavoriteChannel favorite) async {
    await _source.add(favorite);
    await _notify();
  }

  @override
  Future<void> remove(String channelId) async {
    await _source.remove(channelId);
    await _notify();
  }

  @override
  Future<void> clear() async {
    await _source.clear();
    await _notify();
  }

  @override
  Future<void> replaceAll(List<FavoriteChannel> favorites) async {
    await _source.replaceAll(favorites);
    await _notify();
  }

  /// Fecha o controller de streams (chamado quando o provider é descartado).
  void dispose() {
    _changes.close();
  }

  Future<void> _notify() async {
    if (_changes.isClosed) return;
    _changes.add(await _source.all());
  }
}
