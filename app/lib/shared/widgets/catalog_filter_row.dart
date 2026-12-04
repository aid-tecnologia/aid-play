import 'package:aid_play/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Linha horizontal de pills de filtro: pill "Todos" + um conjunto de valores
/// com rótulo legível. Usada no Explorar e na lista de categoria/país para que
/// todas as facetas (categoria, país, idioma) apareçam por inteiro.
class CatalogFilterRow extends StatelessWidget {
  const CatalogFilterRow({
    super.key,
    required this.label,
    required this.values,
    required this.labelFor,
    required this.selected,
    required this.onSelected,
  });

  final String label;

  /// Códigos filtrados (enviados de volta em [onSelected]).
  final List<String> values;

  /// Converte o código num rótulo legível ("English", "🇺🇸 United States").
  final String Function(String value) labelFor;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(l10n.all),
                    selected: selected == null,
                    onSelected: (_) => onSelected(null),
                  ),
                ),
                for (final value in values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(labelFor(value)),
                      selected: selected == value,
                      onSelected: (_) =>
                          onSelected(selected == value ? null : value),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
