import 'package:aid_play/features/catalog/domain/catalog_models.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/country_flag.dart';
import 'live_badge.dart';
import 'unavailable_badge.dart';

/// Linha de canal para listas verticais (busca, resultados, favoritos).
///
/// O [trailing], quando informado, substitui o badge LIVE padrão.
class ChannelTile extends StatelessWidget {
  const ChannelTile({
    super.key,
    required this.channel,
    this.onTap,
    this.showLive = true,
    this.trailing,
    this.rating,
  });

  final CatalogChannel channel;
  final VoidCallback? onTap;
  final bool showLive;
  final Widget? trailing;
  final String? rating;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final trailingWidget =
        trailing ??
        (showLive
            ? (channel.active
                ? const LiveBadge()
                : const UnavailableBadge())
            : null);
    final subtitle = [
      '${countryFlag(channel.country)} ${channel.country.toUpperCase()}',
      ...channel.languages,
      if (rating != null) '★ $rating',
    ].join(' · ');

    return SafeArea(
      top: false,
      bottom: false,
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  _ChannelLogo(logo: channel.logo),
                  const SizedBox(width: 12),
                  Expanded(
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
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (trailingWidget != null) ...[
                    const SizedBox(width: 8),
                    trailingWidget,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChannelLogo extends StatelessWidget {
  const _ChannelLogo({required this.logo});

  final String logo;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = Icon(
      Icons.live_tv_rounded,
      color: colors.onSurfaceVariant,
      size: 24,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 48,
        height: 48,
        color: colors.surfaceContainerHigh,
        child: logo.isEmpty
            ? Center(child: placeholder)
            : Image.network(
                logo,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(child: placeholder),
              ),
      ),
    );
  }
}
