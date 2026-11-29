import 'package:aid_play/features/ratings/data/community_unavailable_repositories.dart';
import 'package:aid_play/features/ratings/data/rating_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/report.dart';
import '../domain/report_repository.dart';
import 'report_repository_impl.dart';

/// Repositório de denúncias — substituível em testes com `overrides`.
final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const UnavailableReportRepository();
  final repository = SupabaseReportRepository(client: client);
  ref.onDispose(repository.dispose);
  return repository;
});

/// Denúncias feitas pelo usuário autenticado.
final reportsStreamProvider = StreamProvider<List<Report>>((ref) {
  return ref.watch(reportRepositoryProvider).watchMine();
});

/// Parâmetros da checagem "este usuário já denunciou este alvo?".
typedef ReportTargetKey = ({String targetType, String targetId});

/// `true` quando o usuário já denunciou o alvo (evita duplicar o diálogo).
final hasReportedProvider = FutureProvider.family<bool, ReportTargetKey>((
  ref,
  key,
) async {
  final report = await ref
      .watch(reportRepositoryProvider)
      .findMine(targetType: key.targetType, targetId: key.targetId);
  return report != null;
});
