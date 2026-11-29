import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/channel_tile.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../application/catalog_providers.dart';
import '../domain/catalog_models.dart';

/// Lista filtrada por categoria ou país, com paginação incremental.
class ChannelListScreen extends ConsumerStatefulWidget {
  const ChannelListScreen({
    super.key,
    this.category,
    this.country,
    this.language,
  });

  final String? category;
  final String? country;
  final String? language;

  @override
  ConsumerState<ChannelListScreen> createState() => _ChannelListScreenState();
}

class _ChannelListScreenState extends ConsumerState<ChannelListScreen> {
  int _limit = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = CatalogQuery(
      category: widget.category,
      country: widget.country,
      language: widget.language,
      limit: _limit,
    );
    final page = ref.watch(catalogPageProvider(query));
    final title =
        widget.category ?? widget.country?.toUpperCase() ?? l10n.liveChannels;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: page.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: '$error',
          onRetry: () => ref.invalidate(catalogManifestProvider),
        ),
        data: (result) {
          if (result.items.isEmpty) {
            return EmptyState(
              title: l10n.emptyTitle,
              message: l10n.emptyMessage,
              icon: Icons.live_tv_rounded,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount:
                result.items.length +
                (result.items.length < result.total ? 1 : 0),
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, index) {
              if (index == result.items.length) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: OutlinedButton(
                    onPressed: () => setState(() => _limit += 20),
                    child: Text(l10n.seeAll),
                  ),
                );
              }
              final channel = result.items[index];
              return ChannelTile(
                channel: channel,
                onTap: () => context.push('/channel/${channel.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
