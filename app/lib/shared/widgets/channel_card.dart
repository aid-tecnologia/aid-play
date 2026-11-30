import 'package:aid_play/features/catalog/domain/catalog_models.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/country_flag.dart';
import 'live_badge.dart';
import 'unavailable_badge.dart';

/// Cartão de canal para grades de 2 colunas (Home, Explore, detalhes).
///
/// Capa 16:9 com scrims, badge LIVE sobreposto, nome e categoria.
class ChannelCard extends StatelessWidget {
  const ChannelCard({
    super.key,
    required this.channel,
    this.onTap,
    this.width,
    this.rating,
  });

  final CatalogChannel channel;
  final VoidCallback? onTap;
  final double? width;

  /// Média formatada (ex.: `4.8`); omitida quando o canal não tem notas.
  final String? rating;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final category = channel.categories.isEmpty ? '' : channel.categories.first;

    return SizedBox(
      width: width,
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: _Cover(logo: channel.logo),
                  ),
                  // Scrim superior: garante legibilidade do badge.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.surface.withValues(alpha: 0.55),
                            Colors.transparent,
                          ],
                          stops: const [0, 0.45],
                        ),
                      ),
                    ),
                  ),
                  // Scrim inferior: transição suave para o corpo do cartão.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            colors.surfaceContainer.withValues(alpha: 0.65),
                          ],
                          stops: const [0.55, 1],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: channel.active
                        ? const LiveBadge()
                        : const UnavailableBadge(),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      channel.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${countryFlag(channel.country)} $category',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (rating != null) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: colors.tertiary,
                          ),
                          Text(
                            rating!,
                            style: textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.tertiary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.logo});

  final String logo;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final Widget placeholder = Center(
      child: Icon(Icons.live_tv_rounded, color: colors.onSurfaceVariant),
    );

    if (logo.isEmpty) {
      return ColoredBox(color: colors.surfaceContainerHigh, child: placeholder);
    }

    return ColoredBox(
      color: colors.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Image.network(
          logo,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => placeholder,
        ),
      ),
    );
  }
}
