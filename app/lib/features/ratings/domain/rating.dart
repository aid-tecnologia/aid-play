/// Avaliação de um canal feita por um usuário (uma por usuário/canal).
class Rating {
  const Rating({
    required this.id,
    required this.userId,
    required this.channelId,
    required this.score,
    required this.createdAt,
    required this.updatedAt,
    this.authorName = '',
  });

  final String id;
  final String userId;
  final String channelId;

  /// Nota de 1 a 5 estrelas.
  final int score;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Nome vindo de `profiles.display_name` (ou `username`); vazio para anônimo.
  final String authorName;

  factory Rating.fromJson(Map<String, Object?> json, {String authorName = ''}) {
    final createdAt = DateTime.parse(json['created_at']! as String);
    return Rating(
      id: json['id']! as String,
      userId: json['user_id']! as String,
      channelId: json['channel_id']! as String,
      score: (json['score']! as num).toInt(),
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
    'score': score,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  Rating copyWith({
    String? id,
    String? userId,
    String? channelId,
    int? score,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? authorName,
  }) {
    return Rating(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      channelId: channelId ?? this.channelId,
      score: score ?? this.score,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      authorName: authorName ?? this.authorName,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Rating &&
          other.id == id &&
          other.userId == userId &&
          other.channelId == channelId &&
          other.score == score &&
          other.createdAt == createdAt &&
          other.updatedAt == updatedAt &&
          other.authorName == authorName;

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    channelId,
    score,
    createdAt,
    updatedAt,
    authorName,
  );

  @override
  String toString() => 'Rating($channelId, $userId, $score estrelas)';
}

/// Agregação exibida no topo da tela de avaliações (ADR-007).
class RatingSummary {
  const RatingSummary({
    required this.average,
    required this.count,
    required this.distribution,
  });

  /// Média das notas, ou zero quando não há avaliações.
  final double average;

  /// Quantidade de avaliações consideradas.
  final int count;

  /// Mapa fixo `1..5 -> quantidade`, incluindo as notas com zero ocorrências.
  final Map<int, int> distribution;

  factory RatingSummary.fromRatings(Iterable<Rating> ratings) {
    final counts = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    var total = 0;
    var quantity = 0;
    for (final rating in ratings) {
      total += rating.score;
      quantity++;
      counts[rating.score] = (counts[rating.score] ?? 0) + 1;
    }
    return RatingSummary(
      average: quantity == 0 ? 0 : total / quantity,
      count: quantity,
      distribution: counts,
    );
  }

  /// Fração `0..1` de avaliações com a nota [score]; zero quando não há dados.
  double percentage(int score) =>
      count == 0 ? 0 : (distribution[score] ?? 0) / count;

  /// Média pronta para exibição com uma casa decimal (ex.: `4.8`).
  String get formattedAverage => average.toStringAsFixed(1);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RatingSummary &&
          other.average == average &&
          other.count == count &&
          _sameDistribution(other.distribution, distribution);

  @override
  int get hashCode => Object.hash(
    average,
    count,
    distribution[1],
    distribution[2],
    distribution[3],
    distribution[4],
    distribution[5],
  );

  static bool _sameDistribution(Map<int, int> a, Map<int, int> b) {
    for (var score = 1; score <= 5; score++) {
      if ((a[score] ?? 0) != (b[score] ?? 0)) return false;
    }
    return true;
  }

  @override
  String toString() =>
      'RatingSummary(average: $formattedAverage, count: $count)';
}
