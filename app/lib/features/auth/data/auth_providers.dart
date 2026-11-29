import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import 'supabase_auth_repository.dart';

/// Repositório de autenticação usado pelas telas e pelo bootstrap.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepository();
});

/// Estado de autenticação reativo (usuário atual + mudanças de sessão).
final authStateProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authRepositoryProvider).authState();
});
