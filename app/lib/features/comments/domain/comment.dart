/// Estado de moderação de um comentário (ADR-004).
enum CommentStatus {
  visible,
  hidden,
  removed;

  /// Valor gravado na coluna `comments.status` do Supabase.
  String get wireName => name;
}

/// Interpreta o valor do banco; valores desconhecidos são tratados como oculto
/// para não exibir conteúdo não classificado.
CommentStatus commentStatusFromWire(String value) {
  return CommentStatus.values.asNameMap()[value] ?? CommentStatus.hidden;
}

/// Comentário da comunidade em um canal.
class Comment {
  const Comment({
    required this.id,
    required this.userId,
    required this.channelId,
    required this.content,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.authorName = '',
  });

  final String id;
  final String userId;
  final String channelId;
  final String content;
  final CommentStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String authorName;

  factory Comment.fromJson(
    Map<String, Object?> json, {
    String authorName = '',
  }) {
    final createdAt = DateTime.parse(json['created_at']! as String);
    return Comment(
      id: json['id']! as String,
      userId: json['user_id']! as String,
      channelId: json['channel_id']! as String,
      content: json['content']! as String,
      status: commentStatusFromWire(json['status'] as String? ?? 'visible'),
      createdAt: createdAt,
      updatedAt: json['updated_at'] == null
          ? createdAt
          : DateTime.parse(json['updated_at']! as String),
      authorName: authorName,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'user_id': userId,
    'channel_id': channelId,
    'content': content,
    'status': status.wireName,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  Comment copyWith({
    String? id,
    String? userId,
    String? channelId,
    String? content,
    CommentStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? authorName,
  }) {
    return Comment(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      channelId: channelId ?? this.channelId,
      content: content ?? this.content,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      authorName: authorName ?? this.authorName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Comment &&
          other.id == id &&
          other.userId == userId &&
          other.channelId == channelId &&
          other.content == content &&
          other.status == status &&
          other.createdAt == createdAt &&
          other.updatedAt == updatedAt &&
          other.authorName == authorName;

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    channelId,
    content,
    status,
    createdAt,
    updatedAt,
    authorName,
  );

  @override
  String toString() => 'Comment($channelId, $userId, ${content.length} chars)';
}
