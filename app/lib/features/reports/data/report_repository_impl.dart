import 'dart:async';

import 'package:aid_play/features/ratings/data/community_supabase_helpers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/report.dart';
import '../domain/report_repository.dart';

/// Denúncias no Supabase: `UNIQUE (user_id, target_type, target_id)` impede
/// duplicatas. A checagem prévia mantém a operação idempotente; a corrida é
/// absorvida pelo código `23505` do Postgres.
class SupabaseReportRepository implements ReportRepository {
  SupabaseReportRepository({required this.client});

  final SupabaseClient client;

  static const _columns =
      'id,user_id,target_type,target_id,reason,description,status,created_at';

  StreamController<List<Report>>? _controller;

  @override
  Stream<List<Report>> watchMine() {
    final controller = _controller ??= StreamController<List<Report>>.broadcast(
      onListen: () => _push(initial: true),
    );
    return controller.stream;
  }

  @override
  Future<List<Report>> listMine() async {
    final userId = requireCommunityUserId(client);
    final rows = await client
        .from('reports')
        .select(_columns)
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.map(Report.fromJson).toList();
  }

  @override
  Future<Report?> findMine({
    required String targetType,
    required String targetId,
  }) async {
    final userId = requireCommunityUserId(client);
    final row = await client
        .from('reports')
        .select(_columns)
        .eq('user_id', userId)
        .eq('target_type', targetType)
        .eq('target_id', targetId)
        .maybeSingle();
    return row == null ? null : Report.fromJson(row);
  }

  @override
  Future<Report> create({
    required String targetType,
    required String targetId,
    required String reason,
    String? description,
  }) async {
    final userId = requireCommunityUserId(client);
    final existing = await findMine(targetType: targetType, targetId: targetId);
    if (existing != null) return existing;

    final payload = <String, Object?>{
      'user_id': userId,
      'target_type': targetType,
      'target_id': targetId,
      'reason': reason,
      'description': description?.trim().isEmpty == true ? null : description,
      'status': ReportStatuses.open,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };

    Map<String, Object?> row;
    try {
      row = await client
          .from('reports')
          .insert(payload)
          .select(_columns)
          .single();
    } on PostgrestException catch (error) {
      if (error.code != '23505') rethrow;
      final winner = await findMine(targetType: targetType, targetId: targetId);
      if (winner == null) rethrow;
      return winner;
    }
    final report = Report.fromJson(row);
    _push();
    return report;
  }

  void _push({bool initial = false}) {
    final controller = _controller;
    if (controller == null) return;
    pushToListeners(controller, listMine, requireListener: !initial);
  }

  /// Fecha o controlador quando o provider é descartado.
  Future<void> dispose() async {
    final controller = _controller;
    _controller = null;
    if (controller != null && !controller.isClosed) await controller.close();
  }
}
