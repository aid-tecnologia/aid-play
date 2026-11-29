import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/live_badge.dart';
import '../../../shared/widgets/state_widgets.dart';
import '../application/catalog_providers.dart';

/// Detalhes do canal com streams disponíveis (avaliações vêm na Fase 5).
class ChannelDetailsScreen extends ConsumerWidget {
  const ChannelDetailsScreen({super.key, required this.channelId});

  final String channelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final channel = ref.watch(channelDetailsProvider(channelId));
    final streams = ref.watch(streamSourcesProvider(channelId));
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.channelDetails)),
      body: channel.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: '$error',
          onRetry: () => ref.invalidate(channelDetailsProvider(channelId)),
        ),
        data: (data) {
          if (data == null) {
            return EmptyState(
              title: l10n.emptyTitle,
              message: l10n.emptyMessage,
              icon: Icons.live_tv_rounded,
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Container(
                height: 200,
                color: colors.surfaceContainerHigh,
                child: data.logo.isEmpty
                    ? Icon(
                        Icons.live_tv_rounded,
                        size: 80,
                        color: colors.primary,
                      )
                    : Image.network(
                        data.logo,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.live_tv_rounded,
                          size: 80,
                          color: colors.primary,
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            data.name,
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                        ),
                        if (data.active) const LiveBadge(),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text(data.country.toUpperCase())),
                        ...data.languages.map(
                          (item) => Chip(label: Text(item)),
                        ),
                        ...data.categories.map(
                          (item) => ActionChip(
                            label: Text(item),
                            onPressed: () => context.go('/category/$item'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.watchLive)),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(l10n.watchLive),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  l10n.streams,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 8),
              streams.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: LoadingState(),
                ),
                error: (error, _) => ErrorState(message: '$error'),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyState(
                      title: l10n.noStreams,
                      message: l10n.emptyMessage,
                      icon: Icons.wifi_off_rounded,
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) => ListTile(
                      leading: const Icon(Icons.play_circle_outline_rounded),
                      title: Text(items[index].name),
                      subtitle: Text(items[index].format.toUpperCase()),
                      onTap: () {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(l10n.watchLive)));
                      },
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
