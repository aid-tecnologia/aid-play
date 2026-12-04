import 'dart:async';

import 'package:aid_play/features/player/domain/video_player_port.dart';
import 'package:material_ui/material_ui.dart';

/// Porta falsa para widget tests — sem plugin de vídeo nem rede.
class FakeVideoPlayerPort implements VideoPlayerPort {
  FakeVideoPlayerPort({
    this.failFirstSource = false,
    this.failSecondSource = false,
    this.failAll = false,
  });

  final bool failFirstSource;
  final bool failSecondSource;
  final bool failAll;
  final _state = StreamController<PlayerState>.broadcast();

  final List<String> preparedUrls = [];
  bool _isPlaying = false;

  @override
  Stream<PlayerState> get state => _state.stream;

  @override
  bool get isPlaying => _isPlaying;

  @override
  Duration get position => Duration.zero;

  @override
  double get aspectRatio => 16 / 9;

  @override
  Future<void> prepare(String url) async {
    preparedUrls.add(url);
    _state.add(const PlayerState(PlaybackStatus.loading));
    final shouldFail =
        failAll ||
        (failFirstSource && preparedUrls.length == 1) ||
        (failSecondSource && preparedUrls.length == 2);
    if (shouldFail) {
      _state.add(const PlayerState(PlaybackStatus.error, 'Fonte indisponível'));
    } else {
      _state.add(const PlayerState(PlaybackStatus.ready));
    }
  }

  @override
  Future<void> play() async => _isPlaying = true;

  @override
  Future<void> pause() async => _isPlaying = false;

  @override
  Future<void> seekTo(Duration position) async {}

  @override
  Future<void> setVolume(double volume) async => this.volume = volume;

  double volume = 1;

  @override
  Widget buildView() =>
      const KeyedSubtree(key: Key('fake-video-view'), child: SizedBox.expand());

  @override
  void dispose() => _state.close();
}
