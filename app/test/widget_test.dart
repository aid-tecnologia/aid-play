import 'package:aid_play/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('AID Play inicializa com o tema e o ambiente dev', (
    tester,
  ) async {
    await tester.pumpWidget(const AidPlayApp());

    expect(find.text('AID Play'), findsOneWidget);
    expect(find.byIcon(Icons.live_tv_rounded), findsOneWidget);
    expect(find.text('Ambiente: dev'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
