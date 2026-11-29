import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../domain/favorite_channel.dart';
import '../domain/favorite_repository.dart';
import 'favorites_local_source.dart';
import 'favorites_repository_impl.dart';

final favoritesLocalSourceProvider = FutureProvider<FavoritesLocalSource>((
  ref,
) async {
  final database = await ref.watch(appDatabaseProvider.future);
  return SqliteFavoritesLocalSource(database.database);
});

final favoriteRepositoryProvider = FutureProvider<FavoriteRepository>((
  ref,
) async {
  final source = await ref.watch(favoritesLocalSourceProvider.future);
  final repository = FavoriteRepositoryImpl(source);
  ref.onDispose(repository.dispose);
  return repository;
});

/// Lista reativa de favoritos para as telas.
final favoritesStreamProvider = StreamProvider<List<FavoriteChannel>>((
  ref,
) async* {
  final repository = await ref.watch(favoriteRepositoryProvider.future);
  yield* repository.watchAll();
});
