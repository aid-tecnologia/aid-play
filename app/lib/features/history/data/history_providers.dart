import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../domain/history_entry.dart';
import '../domain/history_repository.dart';
import 'history_local_source.dart';
import 'history_repository_impl.dart';

final historyLocalSourceProvider = FutureProvider<HistoryLocalSource>((
  ref,
) async {
  final database = await ref.watch(appDatabaseProvider.future);
  return SqliteHistoryLocalSource(database.database);
});

final historyRepositoryProvider = FutureProvider<HistoryRepository>((
  ref,
) async {
  final source = await ref.watch(historyLocalSourceProvider.future);
  final repository = HistoryRepositoryImpl(source);
  ref.onDispose(repository.dispose);
  return repository;
});

/// Histórico reativo (lista completa) para a tela de histórico.
final historyStreamProvider = StreamProvider<List<HistoryEntry>>((ref) async* {
  final repository = await ref.watch(historyRepositoryProvider.future);
  yield* repository.watchAll();
});

/// "Continuar assistindo": evento mais recente.
final lastWatchedProvider = FutureProvider<HistoryEntry?>((ref) async {
  final repository = await ref.watch(historyRepositoryProvider.future);
  return repository.last();
});
