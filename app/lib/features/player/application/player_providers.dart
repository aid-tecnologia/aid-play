import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/video_player_adapter.dart';
import '../domain/video_player_port.dart';

/// Uma instância por canal. Invalide ao sair da tela para liberar o controller.
final videoPlayerPortProvider = Provider.family<VideoPlayerPort, String>((
  ref,
  channelId,
) {
  final port = VideoPlayerAdapter();
  ref.onDispose(port.dispose);
  return port;
});

/// Liga/desliga a prévia de vídeo do hero da Home (ADR-011). Desligada nos
/// testes e em builds sem suporte, para não abrir um controller real.
final heroPreviewEnabledProvider = Provider<bool>((ref) => true);
