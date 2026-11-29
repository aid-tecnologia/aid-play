/// Canal salvo nos favoritos locais. `id` é o `channel_id` do catálogo.
class FavoriteChannel {
  const FavoriteChannel({
    required this.id,
    required this.name,
    required this.logo,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String logo;
  final DateTime createdAt;

  /// Nome do campo no SQLite/Supabase — útil na reconciliação (ADR-003).
  String get channelId => id;

  factory FavoriteChannel.fromJson(Map<String, dynamic> json) =>
      FavoriteChannel(
        id: (json['id'] ?? json['channelId'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        logo: (json['logo'] ?? '').toString(),
        createdAt:
            DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
            DateTime.utc(1970),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'logo': logo,
    'createdAt': createdAt.toIso8601String(),
  };

  FavoriteChannel copyWith({
    String? id,
    String? name,
    String? logo,
    DateTime? createdAt,
  }) => FavoriteChannel(
    id: id ?? this.id,
    name: name ?? this.name,
    logo: logo ?? this.logo,
    createdAt: createdAt ?? this.createdAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FavoriteChannel &&
          other.id == id &&
          other.name == name &&
          other.logo == logo &&
          other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, name, logo, createdAt);
}
