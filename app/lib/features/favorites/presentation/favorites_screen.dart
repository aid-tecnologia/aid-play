import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_widgets.dart';
import '../data/favorites_providers.dart';

/// Aba Favoritos — dados locais do dispositivo (ADR-003).
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final favorites = ref.watch(favoritesStreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.favorites)),
      body: favorites.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(message: l10n.errorGeneric),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              title: l10n.noFavorites,
              message: l10n.emptyMessage,
              icon: Icons.favorite_border_rounded,
              onAction: () => context.push('/explore'),
              actionLabel: l10n.explore,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, index) {
              final favorite = items[index];
              return ListTile(
                leading: favorite.logo.isEmpty
                    ? const Icon(Icons.live_tv_rounded)
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          favorite.logo,
                          width: 48,
                          height: 48,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.live_tv_rounded),
                        ),
                      ),
                title: Text(favorite.name),
                subtitle: Text(l10n.syncedLocally),
                trailing: IconButton(
                  icon: const Icon(Icons.favorite_rounded),
                  tooltip: l10n.favoriteRemoved,
                  onPressed: () async {
                    final repository = await ref.read(
                      favoriteRepositoryProvider.future,
                    );
                    await repository.remove(favorite.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.favoriteRemoved)),
                      );
                    }
                  },
                ),
                onTap: () => context.push('/channel/${favorite.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
