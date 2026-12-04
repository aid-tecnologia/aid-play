import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../domain/video_player_port.dart';

/// Implementação com `video_player` (ExoPlayer no Android, AVPlayer no iOS).
class VideoPlayerAdapter implements VideoPlayerPort {
  VideoPlayerAdapter({this.factory});

  /// Fábrica injetável para testes unitários.
  final VideoPlayerController Function(Uri url)? factory;

  final _state = StreamController<PlayerState>.broadcast();
  VideoPlayerController? _controller;
  PlayerState _last = const PlayerState(PlaybackStatus.initial);

  /// Volume desejado; aplicado ao controller assim que ele é criado, já que
  /// `setVolume` antes de `prepare` encontraria o controller nulo.
  double _volume = 1;

  @override
  Stream<PlayerState> get state => _state.stream;

  @override
  bool get isPlaying => _controller?.value.isPlaying ?? false;

  @override
  Duration get position => _controller?.value.position ?? Duration.zero;

  @override
  double get aspectRatio {
    final ratio = _controller?.value.aspectRatio ?? 0;
    return ratio > 0 ? ratio : 16 / 9;
  }

  @override
  Future<void> prepare(String url) async {
    _emit(const PlayerState(PlaybackStatus.loading));
    final previous = _controller;
    previous?.removeListener(_onControllerChanged);
    final controller = (factory ?? VideoPlayerController.networkUrl)(
      Uri.parse(url),
    );
    _controller = controller;
    controller.addListener(_onControllerChanged);
    try {
      await controller.initialize();
      await controller.setVolume(_volume);
      _emit(
        PlayerState(
          controller.value.isPlaying
              ? PlaybackStatus.ready
              : PlaybackStatus.paused,
        ),
      );
    } catch (error) {
      _emit(PlayerState(PlaybackStatus.error, '$error'));
    }
    if (previous != null && !identical(previous, controller)) {
      // O VideoPlayer widget ainda pode referenciar o controller antigo neste
      // frame; descartá-lo antes da reconstrução gera "No active player with ID".
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_state.isClosed) unawaited(previous.dispose());
      });
    }
  }

  void _onControllerChanged() {
    final controller = _controller;
    if (controller == null) return;
    if (controller.value.hasError) {
      _emit(
        PlayerState(
          PlaybackStatus.error,
          controller.value.errorDescription ?? 'Falha ao reproduzir',
        ),
      );
      return;
    }
    if (controller.value.isBuffering) {
      _emit(const PlayerState(PlaybackStatus.buffering));
      return;
    }
    _emit(
      PlayerState(
        controller.value.isPlaying
            ? PlaybackStatus.ready
            : PlaybackStatus.paused,
      ),
    );
  }

  void _emit(PlayerState next) {
    if (next.status == _last.status && next.message == _last.message) return;
    _last = next;
    if (!_state.isClosed) {
      _state.add(next);
    }
  }

  @override
  Future<void> play() async {
    await _controller?.play();
  }

  @override
  Future<void> pause() async {
    await _controller?.pause();
  }

  @override
  Future<void> seekTo(Duration position) async {
    await _controller?.seekTo(position);
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
    await _controller?.setVolume(volume);
  }

  @override
  Widget buildView() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const ColoredBox(color: Colors.black);
    }
    return SizedBox.expand(child: VideoPlayer(controller));
  }

  @override
  void dispose() {
    if (_state.isClosed) return;
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    _controller = null;
    _state.close();
  }
}
