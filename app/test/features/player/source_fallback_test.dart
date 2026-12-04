import 'package:aid_play/features/player/application/player_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_video_player.dart';
import '../../helpers/pump_app.dart';

/// Fallback de fontes do player (ADR-005): avança entre as fontes e, quando
/// todas falham, recomeça da Fonte 1 por um número limitado de rodadas —
/// falhas transitórias não devem travar o player na última fonte
/// (pendência registrada em `docs/product/e2e-report.md`).
void main() {
  testWidgets('falha na fonte 1 cai para a fonte 2', (tester) async {
    final port = FakeVideoPlayerPort(failFirstSource: true);
    await pumpApp(
      tester,
      location: '/player/Globo.br',
      overrides: [
        videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
      ],
    );
    await settle(tester);
    await startPlayback(tester);

    expect(port.preparedUrls, hasLength(2));
    expect(port.preparedUrls.last, contains('globo-backup'));
    expect(port.isPlaying, isTrue);
  });

  testWidgets('falha na fonte 2 volta automaticamente para a fonte 1', (
    tester,
  ) async {
    final port = FakeVideoPlayerPort(failSecondSource: true);
    await pumpApp(
      tester,
      location: '/player/Globo.br',
      overrides: [
        videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
      ],
    );
    await settle(tester);
    await startPlayback(tester);

    // Troca manual para a Fonte 2, que falha; o fallback deve voltar.
    // (Sem pumpAndSettle: o ponto pulsante do LIVE anima infinitamente.)
    await tester.ensureVisible(find.textContaining('2 •'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('2 •'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    expect(port.preparedUrls, hasLength(3));
    expect(port.preparedUrls.last, contains('globo.m3u8'));
    expect(port.preparedUrls.last, isNot(contains('backup')));
  });

  testWidgets(
    'com todas as fontes falhando, recomeca da fonte 1 por rodadas limitadas',
    (tester) async {
      final port = FakeVideoPlayerPort(failAll: true);
      await pumpApp(
        tester,
        location: '/player/Globo.br',
        overrides: [
          videoPlayerPortProvider('Globo.br').overrideWith((ref) => port),
        ],
      );
      await startPlayback(tester);
      // 3 rodadas × 2 fontes = 6 preparos; depois disso o erro permanece
      // em vez de girar em loop.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      expect(port.preparedUrls, hasLength(6));
      expect(port.preparedUrls[0], contains('globo.m3u8'));
      expect(port.preparedUrls[1], contains('backup'));
      expect(port.preparedUrls[4], contains('globo.m3u8'));
      expect(port.preparedUrls[5], contains('backup'));
    },
  );
}
