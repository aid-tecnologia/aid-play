import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences/preferences_providers.dart';
import '../favorites/data/favorites_providers.dart';
import '../history/data/history_providers.dart';
import 'sync_coordinator.dart';

/// Provider preparado, sem chamada automática a `migrate()` na Fase 4.
/// A integração com o Supabase (Fase 5) injetará as listas remotas.
final syncCoordinatorProvider = FutureProvider<SyncCoordinator>((ref) async {
  final preferences = await ref.watch(appPreferencesProvider.future);
  final favorites = await ref.watch(favoriteRepositoryProvider.future);
  final history = await ref.watch(historyRepositoryProvider.future);
  return SyncCoordinator(
    preferences: preferences,
    favorites: favorites,
    history: history,
  );
});
