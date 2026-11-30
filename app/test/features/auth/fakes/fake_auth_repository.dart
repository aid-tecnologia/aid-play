import 'dart:async';

import 'package:aid_play/features/auth/domain/auth_failure.dart';
import 'package:aid_play/features/auth/domain/auth_repository.dart';
import 'package:aid_play/features/auth/domain/auth_user.dart';
import 'package:aid_play/l10n/app_localizations_pt.dart';

/// Repositório em memória para testes de domínio e de widget.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({Map<String, String>? accounts})
    : _accounts = <String, String>{
        'viewer@aidplay.tv': 'Senha123!',
        ...?accounts,
      };

  final StreamController<AuthUser?> _changes =
      StreamController<AuthUser?>.broadcast();
  final Map<String, String> _accounts;
  final Map<String, String> _displayNames = <String, String>{};

  AuthUser? _user;

  final List<String> signInAttempts = <String>[];
  final List<String> signUpAttempts = <String>[];
  final List<String> resetRequests = <String>[];
  final List<String> resends = <String>[];
  final List<String> verifiedCodes = <String>[];

  @override
  Stream<AuthUser?> authState() async* {
    yield _user;
    yield* _changes.stream;
  }

  @override
  AuthUser? currentUser() => _user;

  @override
  Future<void> signIn(String email, String password) async {
    signInAttempts.add(email);
    final expected = _accounts[email.trim()];
    if (expected == null || expected != password) {
      throw AuthFailure(
        AuthFailureCode.invalidCredentials,
        AppLocalizationsPtBr().invalidCredentials,
      );
    }
    _user = AuthUser(
      id: 'user-${email.trim()}',
      email: email.trim(),
      displayName: _displayNames[email.trim()],
      emailVerified: true,
    );
    _changes.add(_user);
  }

  @override
  Future<void> signUp(String email, String password, String displayName) async {
    signUpAttempts.add(email.trim());
    final address = email.trim();
    if (address.isEmpty || !address.contains('@')) {
      throw AuthFailure(
        AuthFailureCode.invalidEmail,
        AppLocalizationsPtBr().email,
      );
    }
    if (_accounts.containsKey(address)) {
      throw AuthFailure(
        AuthFailureCode.emailAlreadyInUse,
        AppLocalizationsPtBr().authError,
      );
    }
    _accounts[address] = password;
    _displayNames[address] = displayName;
    _user = AuthUser(
      id: 'user-$address',
      email: address,
      displayName: displayName,
      emailVerified: false,
    );
    _changes.add(_user);
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }

  @override
  Future<void> resetPassword(String email) async {
    resetRequests.add(email.trim());
    if (!_accounts.containsKey(email.trim())) {
      throw AuthFailure(
        AuthFailureCode.invalidEmail,
        AppLocalizationsPtBr().email,
      );
    }
  }

  @override
  Future<void> resendVerification({String? email}) async {
    resends.add(email?.trim() ?? _user?.email ?? '');
  }

  @override
  Future<void> verifyOtp({required String email, required String code}) async {
    verifiedCodes.add('$email:$code');
    if (code.trim().length != 6) {
      throw AuthFailure(
        AuthFailureCode.invalidCredentials,
        AppLocalizationsPtBr().authError,
      );
    }
    markVerified();
  }

  @override
  bool isEmailVerified() => _user?.emailVerified ?? false;

  @override
  Future<void> refreshSession() async {}

  /// Simula o clique no link de confirmação enviado por e-mail.
  void markVerified() {
    final user = _user;
    if (user == null) return;
    _user = user.copyWith(emailVerified: true);
    _changes.add(_user);
  }

  void dispose() => _changes.close();
}
