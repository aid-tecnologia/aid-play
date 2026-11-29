/// Um evento de reprodução no histórico local.
/// [id] permanece nulo até o registro ser inserido no SQLite.
class HistoryEntry {
  const HistoryEntry({
    this.id,
    required this.channelId,
    required this.name,
    required this.logo,
    required this.watchedAt,
  });

  final int? id;
  final String channelId;
  final String name;
  final String logo;
  final DateTime watchedAt;

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    id: json['id'] == null ? null : int.tryParse(json['id'].toString()),
    channelId: (json['channelId'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    logo: (json['logo'] ?? '').toString(),
    watchedAt:
        DateTime.tryParse((json['watchedAt'] ?? '').toString()) ??
        DateTime.utc(1970),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'channelId': channelId,
    'name': name,
    'logo': logo,
    'watchedAt': watchedAt.toIso8601String(),
  };

  HistoryEntry copyWith({
    int? id,
    String? channelId,
    String? name,
    String? logo,
    DateTime? watchedAt,
  }) => HistoryEntry(
    id: id ?? this.id,
    channelId: channelId ?? this.channelId,
    name: name ?? this.name,
    logo: logo ?? this.logo,
    watchedAt: watchedAt ?? this.watchedAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HistoryEntry &&
          other.id == id &&
          other.channelId == channelId &&
          other.name == name &&
          other.logo == logo &&
          other.watchedAt == watchedAt;

  @override
  int get hashCode => Object.hash(id, channelId, name, logo, watchedAt);
}
