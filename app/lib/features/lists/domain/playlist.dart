// Modelos das listas personalizadas (Fase 6).
//
// Os campos espelham as colunas `playlists` e `playlist_channels` do
// Supabase. Nenhuma lista é criada antes do login (ADR-003).

/// Valor gravado em `playlists.visibility`.
enum PlaylistVisibility {
  private,
  public;

  String get wireName => name;
}

/// Interpreta o valor do banco; valores desconhecidos ficam privados.
PlaylistVisibility playlistVisibilityFromWire(String value) {
  return PlaylistVisibility.values.asNameMap()[value] ??
      PlaylistVisibility.private;
}

/// Uma lista pertencente a um usuário autenticado.
class Playlist {
  const Playlist({
    required this.id,
    required this.userId,
    required this.name,
    required this.visibility,
    required this.createdAt,
  });

  factory Playlist.fromJson(Map<String, Object?> json) => Playlist(
    id: json['id']! as String,
    userId: json['user_id']! as String,
    name: json['name']! as String,
    visibility: playlistVisibilityFromWire(
      json['visibility'] as String? ?? PlaylistVisibility.private.wireName,
    ),
    createdAt:
        DateTime.tryParse(json['created_at']?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
  );

  final String id;
  final String userId;
  final String name;
  final PlaylistVisibility visibility;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'visibility': visibility.wireName,
    'created_at': createdAt.toIso8601String(),
  };

  Playlist copyWith({
    String? id,
    String? userId,
    String? name,
    PlaylistVisibility? visibility,
    DateTime? createdAt,
  }) {
    return Playlist(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      visibility: visibility ?? this.visibility,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Playlist &&
          other.id == id &&
          other.userId == userId &&
          other.name == name &&
          other.visibility == visibility &&
          other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, userId, name, visibility, createdAt);

  @override
  String toString() => 'Playlist($id, $name, ${visibility.wireName})';
}

/// Canal dentro de uma lista, ordenado por [position].
class PlaylistChannel {
  const PlaylistChannel({
    required this.playlistId,
    required this.channelId,
    required this.position,
  });

  factory PlaylistChannel.fromJson(Map<String, Object?> json) =>
      PlaylistChannel(
        playlistId: json['playlist_id']! as String,
        channelId: json['channel_id']! as String,
        position: (json['position'] as num?)?.toInt() ?? 0,
      );

  final String playlistId;
  final String channelId;
  final int position;

  Map<String, Object?> toJson() => {
    'playlist_id': playlistId,
    'channel_id': channelId,
    'position': position,
  };

  PlaylistChannel copyWith({
    String? playlistId,
    String? channelId,
    int? position,
  }) {
    return PlaylistChannel(
      playlistId: playlistId ?? this.playlistId,
      channelId: channelId ?? this.channelId,
      position: position ?? this.position,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlaylistChannel &&
          other.playlistId == playlistId &&
          other.channelId == channelId &&
          other.position == position;

  @override
  int get hashCode => Object.hash(playlistId, channelId, position);

  @override
  String toString() => 'PlaylistChannel($playlistId, $channelId, $position)';
}
