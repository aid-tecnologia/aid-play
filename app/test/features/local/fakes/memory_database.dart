import 'package:sqflite/sqflite.dart';

/// Banco em memória mínimo para testar os SQL sources sem plugin nativo.
/// Implementa apenas o subconjunto de `Database` usado pela camada de dados.
class MemoryDatabase implements Database {
  final Map<String, List<Map<String, Object?>>> tables = {};
  final List<String> statements = <String>[];
  final List<ConflictAlgorithm?> insertAlgorithms = <ConflictAlgorithm?>[];

  int _nextId = 0;

  @override
  String get path => ':memory:';

  @override
  bool get isOpen => true;

  @override
  Future<void> close() async {}

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    statements.add(sql);
    final match = RegExp(
      r'DROP TABLE IF EXISTS (\w+)',
      caseSensitive: false,
    ).firstMatch(sql);
    if (match != null) tables.remove(match.group(1));
  }

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    insertAlgorithms.add(conflictAlgorithm);
    final rows = tables.putIfAbsent(table, () => <Map<String, Object?>>[]);
    if (table == 'favorites') {
      rows.removeWhere((row) => row['channel_id'] == values['channel_id']);
      rows.add(Map<String, Object?>.from(values));
      return 1;
    }
    final row = Map<String, Object?>.from(values);
    if (row['id'] == null) row['id'] = ++_nextId;
    rows.add(row);
    return row['id']! as int;
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    var rows = List<Map<String, Object?>>.from(tables[table] ?? const []);

    if (where != null && whereArgs != null && whereArgs.isNotEmpty) {
      final field = where.split(' ').first;
      rows = rows.where((row) => row[field] == whereArgs.first).toList();
    }

    if (orderBy != null) {
      final clauses = orderBy.split(',').map((part) => part.trim()).toList();
      rows.sort((a, b) {
        for (final clause in clauses) {
          final parts = clause.split(RegExp(r'\s+'));
          final field = parts.first;
          final descending =
              parts.length > 1 && parts[1].toUpperCase() == 'DESC';
          final comparison = _compare(a[field], b[field]);
          if (comparison != 0) return descending ? -comparison : comparison;
        }
        return 0;
      });
    }

    if (offset != null && offset > 0) {
      rows = rows.skip(offset).toList();
    }
    if (limit != null) {
      rows = rows.take(limit).toList();
    }
    if (columns != null) {
      rows = rows
          .map(
            (row) => {
              for (final column in columns)
                if (row.containsKey(column)) column: row[column],
            },
          )
          .toList();
    }
    return rows;
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final rows = tables[table] ?? <Map<String, Object?>>[];
    final before = rows.length;
    if (where == null || whereArgs == null || whereArgs.isEmpty) {
      rows.clear();
    } else {
      final field = where.split(' ').first;
      rows.removeWhere((row) => row[field] == whereArgs.first);
    }
    return before - rows.length;
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    final match = RegExp(r'FROM\s+(\w+)', caseSensitive: false).firstMatch(sql);
    if (sql.contains('COUNT(*)') && match != null) {
      return [
        {'total': tables[match.group(1)]?.length ?? 0},
      ];
    }
    throw UnsupportedError('rawQuery não suportado no fake: $sql');
  }

  @override
  NoSuchMethodError noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);

  int _compare(Object? a, Object? b) {
    if (a == b) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    if (a is num && b is num) return a.compareTo(b);
    return a.toString().compareTo(b.toString());
  }
}
