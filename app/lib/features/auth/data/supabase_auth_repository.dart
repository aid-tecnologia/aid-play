import 'package:aid_play/l10n/app_localizations_pt.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Implementação Supabase Auth da porta de autenticação (ADR-006, ADR-008).
///
/// Nenhuma chave privilegiada é usada: apenas o cliente anônimo inicializado
/// no bootstrap. Erros do Supabase são convertidos em [AuthFailure] com
/// mensagens curtas lidas dos ARB.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({SupabaseClient? client})
    : _auth = (client ?? Supabase.instance.client).auth;

  final GoTrueClient _auth;

  @override
  Stream<AuthUser?> authState() async* {
    yield _mapUser(_auth.currentUser);
    yield* _auth.onAuthStateChange.map(
      (state) => _mapUser(state.session?.user),
    );
  }

  @override
  AuthUser? currentUser() => _mapUser(_auth.currentUser);

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithPassword(email: email.trim(), password: password);
    } catch (error) {
      throw _translate(error);
    }
  }

  @override
  Future<void> signUp(String email, String password, String displayName) async {
    try {
      await _auth.signUp(
        email: email.trim(),
        password: password,
        data: {'display_name': displayName.trim()},
      );
    } catch (error) {
      throw _translate(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (error) {
      throw _translate(error);
    }
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _auth.resetPasswordForEmail(email.trim());
    } catch (error) {
      throw _translate(error);
    }
  }

  @override
  Future<void> resendVerification({String? email}) async {
    final address = email?.trim() ?? _auth.currentUser?.email;
    if (address == null || address.isEmpty) {
      final l10n = AppLocalizationsPtBr();
      throw AuthFailure(AuthFailureCode.invalidEmail, l10n.email);
    }
    try {
      await _auth.resend(type: OtpType.signup, email: address);
    } catch (error) {
      throw _translate(error);
    }
  }

  @override
  Future<void> verifyOtp({required String email, required String code}) async {
    try {
      await _auth.verifyOTP(
        type: OtpType.signup,
        email: email.trim(),
        token: code.trim(),
      );
    } catch (error) {
      throw _translate(error);
    }
  }

  @override
  bool isEmailVerified() => _auth.currentUser?.emailConfirmedAt != null;

  @override
  Future<void> refreshSession() async {
    await _auth.refreshSession();
  }

  AuthUser? _mapUser(User? user) {
    if (user == null) return null;
    final metadata = user.userMetadata;
    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      displayName:
          metadata?['display_name'] as String? ?? metadata?['name'] as String?,
      emailVerified: user.emailConfirmedAt != null,
    );
  }

  AuthFailure _translate(Object error) {
    final l10n = AppLocalizationsPtBr();
    if (error is! AuthException) {
      return AuthFailure(AuthFailureCode.generic, l10n.authError);
    }

    final code = error.code?.toLowerCase() ?? '';
    final message = error.message.toLowerCase();

    if (code.contains('invalid_credentials') ||
        code == 'invalid_grant' ||
        message.contains('invalid login credentials') ||
        message.contains('invalid credentials')) {
      return AuthFailure(
        AuthFailureCode.invalidCredentials,
        l10n.invalidCredentials,
      );
    }
    if (code.contains('email_not_confirmed') ||
        message.contains('email not confirmed')) {
      return AuthFailure(AuthFailureCode.emailNotVerified, l10n.verifyEmail);
    }
    if (code.contains('email_exists') || code.contains('user_already_exists')) {
      return AuthFailure(
        AuthFailureCode.emailAlreadyInUse,
        '${l10n.email}: ${l10n.authError}',
      );
    }
    if (code.contains('weak_password')) {
      return AuthFailure(
        AuthFailureCode.weakPassword,
        '${l10n.password}: ${l10n.authError}',
      );
    }
    if (code.contains('validation_failed') ||
        code.contains('email_address_invalid') ||
        code.contains('invalid_email')) {
      return AuthFailure(
        AuthFailureCode.invalidEmail,
        '${l10n.email}: ${l10n.authError}',
      );
    }
    return AuthFailure(AuthFailureCode.generic, l10n.authError);
  }
}
