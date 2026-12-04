import 'package:aid_play/shared/widgets/app_logo.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Header canônico das telas (specs `aid_play_*`): voltar, logo, título,
/// busca e avatar na mesma ordem e com o mesmo espaçamento.
///
/// Telas raiz (home, explore, perfil, histórico) não mostram voltar; telas
/// internas mostram. O avatar é um placeholder com a cor primária até o
/// catálogo/backend expor a foto do usuário.
class AidAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AidAppBar({
    super.key,
    required this.title,
    this.showBack = false,
    this.showLogo = false,
    this.showSearch = false,
    this.showAvatar = false,
    this.actions = const <Widget>[],
    this.onSearch,
    this.onAvatar,
    this.backRoute,
    this.logoSize = 32,
  });

  final String title;
  final bool showBack;
  final bool showLogo;
  final bool showSearch;
  final bool showAvatar;
  final List<Widget> actions;
  final VoidCallback? onSearch;
  final VoidCallback? onAvatar;

  /// Rota fixa para o voltar (telas de auth usam `go`). Sem ela, usa `pop`.
  final String? backRoute;

  final double logoSize;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  void _goBack(BuildContext context) {
    if (backRoute != null) {
      context.go(backRoute!);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final left = <Widget>[
      if (showBack)
        IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => _goBack(context),
        ),
      if (showLogo)
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AppLogo(size: logoSize),
          ),
        ),
    ];

    final right = <Widget>[
      if (showSearch)
        IconButton(
          tooltip: MaterialLocalizations.of(context).searchFieldLabel,
          icon: const Icon(Icons.search_rounded),
          onPressed: onSearch ?? () => context.push('/explore'),
        ),
      ...actions,
      if (showAvatar)
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: GestureDetector(
            onTap: onAvatar,
            child: CircleAvatar(
              radius: 16,
              backgroundColor: colors.primary,
              child: Icon(
                Icons.person_rounded,
                size: 20,
                color: colors.onPrimary,
              ),
            ),
          ),
        ),
    ];

    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Row(
        children: [
          ...left,
          Expanded(child: Text(title, overflow: TextOverflow.ellipsis)),
        ],
      ),
      actions: right.isEmpty ? null : right,
    );
  }
}
