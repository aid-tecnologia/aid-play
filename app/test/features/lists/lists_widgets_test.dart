import 'package:aid_play/core/theme/app_theme.dart';
import 'package:aid_play/features/lists/data/playlist_providers.dart';
import 'package:aid_play/features/lists/presentation/add_to_list_sheet.dart';
import 'package:aid_play/features/lists/presentation/create_list_sheet.dart';
import 'package:aid_play/features/lists/presentation/lists_screen.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes/memory_playlist_repository.dart';

Widget _harness({
  required Widget child,
  required MemoryPlaylistRepository repository,
}) {
  return ProviderScope(
    overrides: [
      playlistRepositoryProvider.overrideWithValue(repository),
      playlistCurrentUserIdProvider.overrideWithValue('user-a'),
    ],
    child: MaterialApp(
      theme: AppTheme.dark,
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

Widget _opener(void Function(BuildContext context) onPressed) {
  return Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: FilledButton(
          onPressed: () => onPressed(context),
          child: const Text('abrir'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('CreateListSheet cria lista pública', (tester) async {
    final repository = MemoryPlaylistRepository();
    await tester.pumpWidget(
      _harness(
        repository: repository,
        child: _opener((context) => CreateListSheet.show<void>(context)),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Notícias');
    await tester.tap(find.text('Pública'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Criar lista'));
    await tester.pumpAndSettle();

    expect(repository.items, hasLength(1));
    expect(repository.items.single.name, 'Notícias');
    expect(repository.items.single.visibility, PlaylistVisibility.public);
    expect(find.text('Lista criada'), findsWidgets);
  });

  testWidgets('ListsScreen alterna visibilidade e exclui lista', (
    tester,
  ) async {
    final repository = MemoryPlaylistRepository();
    await repository.create(
      name: 'Esportes',
      visibility: PlaylistVisibility.private,
    );
    await tester.pumpWidget(
      _harness(repository: repository, child: const ListsScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Esportes'), findsWidgets);
    await tester.tap(find.byIcon(Icons.public_rounded));
    await tester.pumpAndSettle();
    expect(repository.items.single.visibility, PlaylistVisibility.public);

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir lista'));
    await tester.pumpAndSettle();
    expect(repository.items, isEmpty);
  });

  testWidgets('AddToListSheet adiciona e remove o canal', (tester) async {
    final repository = MemoryPlaylistRepository();
    final playlist = await repository.create(
      name: 'Filmes',
      visibility: PlaylistVisibility.private,
    );
    await tester.pumpWidget(
      _harness(
        repository: repository,
        child: _opener(
          (context) =>
              AddToListSheet.show<void>(context, channelId: 'channel-1'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'Filmes'));
    await tester.pumpAndSettle();
    expect(await repository.channels(playlist.id), hasLength(1));

    await tester.tap(find.widgetWithText(ListTile, 'Filmes'));
    await tester.pumpAndSettle();
    expect(await repository.channels(playlist.id), isEmpty);
  });
}
