import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Estado observável do player, independente da biblioteca concreta (ADR-005).
enum PlaybackStatus { initial, loading, ready, buffering, paused, error }

class PlayerState {
  const PlayerState(this.status, [this.message]);

  final PlaybackStatus status;
  final String? message;
}

/// Porta de domínio do player — permite trocar `video_player` por Media3
/// sem afetar a tela nem as regras de fallback.
abstract interface class VideoPlayerPort {
  Stream<PlayerState> get state;

  bool get isPlaying;

  Duration get position;

  /// Proporção do vídeo (largura/altura); 16:9 quando desconhecida.
  double get aspectRatio;

  Future<void> prepare(String url);

  Future<void> play();

  Future<void> pause();

  Future<void> seekTo(Duration position);

  /// Volume de 0 (mudo) a 1. Usado pela prévia do hero, que roda sem áudio.
  Future<void> setVolume(double volume);

  /// Superfície de vídeo concreta (VideoPlayer no adapter real).
  Widget buildView();

  void dispose();
}
