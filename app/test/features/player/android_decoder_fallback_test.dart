import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guarda o patch do fork local do `video_player_android` (ADR-005).
///
/// O comportamento em si só pode ser verificado em um aparelho com codec de
/// hardware que falha (ver docs/product/player-validation.md); este teste evita
/// que o patch seja perdido ao atualizar o plugin.
void main() {
  const files = [
    'plugins/video_player_android/android/src/main/kotlin/io/flutter/plugins/videoplayer/texture/TextureVideoPlayer.kt',
    'plugins/video_player_android/android/src/main/kotlin/io/flutter/plugins/videoplayer/platformview/PlatformViewVideoPlayer.kt',
  ];

  for (final path in files) {
    test('$path habilita fallback de decodificador', () {
      final source = File(path).readAsStringSync();
      expect(
        source,
        contains('import androidx.media3.exoplayer.DefaultRenderersFactory'),
      );
      expect(source, contains('setEnableDecoderFallback(true)'));
    });
  }
}
