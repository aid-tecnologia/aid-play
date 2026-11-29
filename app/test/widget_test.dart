import 'package:aid_play/app.dart';
import 'package:aid_play/features/catalog/presentation/catalog_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('AID Play inicializa com o tema e a home', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: AidPlayApp()));

    expect(find.text('AID Play'), findsOneWidget);
    expect(find.byIcon(Icons.live_tv_rounded), findsOneWidget);
    expect(find.text('Infraestrutura das Fases 0 e 1 pronta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('botão do catálogo navega sem erro de Navigator', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: AidPlayApp()));

    await tester.tap(find.byTooltip('Catálogo'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final exception = tester.takeException();
    expect(
      exception,
      isNull,
      reason: 'navegação para o catálogo falhou: $exception',
    );
    expect(find.byType(CatalogScreen), findsOneWidget);
  });
}
