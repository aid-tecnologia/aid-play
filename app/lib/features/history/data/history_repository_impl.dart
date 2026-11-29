import 'dart:async';

import '../domain/history_entry.dart';
import '../domain/history_repository.dart';
import 'history_local_source.dart';

/// Repository local: notifica os listeners depois de cada mutação.
class HistoryRepositoryImpl implements HistoryRepository {
  HistoryRepositoryImpl(this._source) {
    _changes.onListen = () => unawaited(_notify());
  }

  final HistoryLocalSource _source;
  final StreamController<List<HistoryEntry>> _changes =
      StreamController<List<HistoryEntry>>.broadcast();

  @override
  Stream<List<HistoryEntry>> watchAll() => _changes.stream;

  @override
  Stream<List<HistoryEntry>> watchRecent([int limit = 20]) =>
      _changes.stream.map((entries) => entries.take(limit).toList());

  @override
  Future<List<HistoryEntry>> all() => _source.all();

  @override
  Future<List<HistoryEntry>> recent([int limit = 20]) => _source.recent(limit);

  @override
  Future<HistoryEntry?> last() => _source.last();

  @override
  Future<void> record(HistoryEntry entry) async {
    await _source.record(entry);
    await _notify();
  }

  @override
  Future<void> clear() async {
    await _source.clear();
    await _notify();
  }

  @override
  Future<int> count() => _source.count();

  @override
  Future<void> replaceAll(List<HistoryEntry> entries) async {
    await _source.replaceAll(entries);
    await _notify();
  }

  /// Fecha o controller de streams (chamado quando o provider é descartado).
  void dispose() {
    _changes.close();
  }

  Future<void> _notify() async {
    if (_changes.isClosed) return;
    _changes.add(await _source.all());
  }
}
