/// Denúncia enviada por um usuário autenticado (ADR-004).
class Report {
  const Report({
    required this.id,
    required this.userId,
    required this.targetType,
    required this.targetId,
    required this.reason,
    this.description,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String userId;

  /// `channel`, `stream`, `comment`, `rating` etc. (texto livre no Supabase).
  final String targetType;
  final String targetId;

  /// Um de `ReportReasons.values`.
  final String reason;
  final String? description;

  /// `open` na criação; a moderação muda para `resolved`/`dismissed`.
  final String status;
  final DateTime createdAt;

  factory Report.fromJson(Map<String, Object?> json) {
    return Report(
      id: json['id']! as String,
      userId: json['user_id']! as String,
      targetType: json['target_type']! as String,
      targetId: json['target_id']! as String,
      reason: json['reason'] as String? ?? ReportReasons.other,
      description: json['description'] as String?,
      status: json['status'] as String? ?? ReportStatuses.open,
      createdAt: DateTime.parse(json['created_at']! as String),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'user_id': userId,
    'target_type': targetType,
    'target_id': targetId,
    'reason': reason,
    'description': description,
    'status': status,
    'created_at': createdAt.toIso8601String(),
  };

  bool get isOpen => status == ReportStatuses.open;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Report &&
          other.id == id &&
          other.userId == userId &&
          other.targetType == targetType &&
          other.targetId == targetId &&
          other.reason == reason &&
          other.description == description &&
          other.status == status &&
          other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    targetType,
    targetId,
    reason,
    description,
    status,
    createdAt,
  );

  @override
  String toString() => 'Report($targetType/$targetId, $reason, $status)';
}

/// Valores gravados em `reports.target_type`.
abstract final class ReportTargetTypes {
  static const channel = 'channel';
  static const stream = 'stream';
  static const comment = 'comment';
  static const rating = 'rating';
}

/// Motivos oferecidos no diálogo de denúncia.
abstract final class ReportReasons {
  static const spam = 'spam';
  static const inappropriate = 'inappropriate';
  static const brokenStream = 'brokenStream';
  static const other = 'other';

  static const values = <String>[spam, inappropriate, brokenStream, other];
}

/// Valores de `reports.status`.
abstract final class ReportStatuses {
  static const open = 'open';
  static const resolved = 'resolved';
  static const dismissed = 'dismissed';
}
