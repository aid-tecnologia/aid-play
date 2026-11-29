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

  @override
  Stream<PlayerState> get state => _state.stream;

  @override
  bool get isPlaying => _controller?.value.isPlaying ?? false;

  @override
  Duration get position => _controller?.value.position ?? Duration.zero;

  @override
  Future<void> prepare(String url) async {
    _emit(const PlayerState(PlaybackStatus.loading));
    await _controller?.dispose();
    _controller = (factory ?? VideoPlayerController.networkUrl)(Uri.parse(url));
    _controller!.addListener(_onControllerChanged);
    try {
      await _controller!.initialize();
      _emit(
        PlayerState(
          _controller!.value.isPlaying
              ? PlaybackStatus.ready
              : PlaybackStatus.paused,
        ),
      );
    } catch (error) {
      _emit(PlayerState(PlaybackStatus.error, '$error'));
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
