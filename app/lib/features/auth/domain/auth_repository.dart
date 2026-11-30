import 'auth_user.dart';

/// Porta de domínio da autenticação: a UI não conhece Supabase.
abstract interface class AuthRepository {
  /// Emite o usuário atual e cada mudança de estado de autenticação.
  Stream<AuthUser?> authState();

  /// Usuário autenticado neste instante, ou `null` quando não há sessão.
  AuthUser? currentUser();

  Future<void> signIn(String email, String password);

  Future<void> signUp(String email, String password, String displayName);

  Future<void> signOut();

  Future<void> resetPassword(String email);

  /// Reenvia o e-mail de confirmação de cadastro.
  ///
  /// O e-mail é opcional porque normalmente já existe uma sessão recém-criada.
  Future<void> resendVerification({String? email});

  /// Verifica o código de 6 dígitos enviado por e-mail (OTP de cadastro).
  Future<void> verifyOtp({required String email, required String code});

  bool isEmailVerified();

  /// Atualiza a sessão após o usuário confirmar o e-mail no navegador.
  Future<void> refreshSession();
}
