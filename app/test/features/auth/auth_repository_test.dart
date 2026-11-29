import 'package:aid_play/features/auth/domain/auth_failure.dart';
import 'package:aid_play/features/auth/domain/auth_user.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  Future<List<AuthUser?>> observeEvents() async {
    final events = <AuthUser?>[];
    repository.authState().listen(events.add);
    await Future<void>.delayed(Duration.zero);
    return events;
  }

  test('login válido autentica e publica o usuário', () async {
    final events = await observeEvents();

    await repository.signIn('viewer@aidplay.tv', 'Senha123!');

    expect(repository.currentUser, isNotNull);
    expect(repository.currentUser()!.email, 'viewer@aidplay.tv');
    expect(repository.currentUser()!.emailVerified, isTrue);
    expect(repository.isEmailVerified(), isTrue);
    expect(events.last, isA<AuthUser>());
    expect(repository.signInAttempts, ['viewer@aidplay.tv']);
  });

  test('login inválido lança falha sem abrir sessão', () async {
    await expectLater(
      repository.signIn('viewer@aidplay.tv', 'errada'),
      throwsA(
        isA<AuthFailure>().having(
          (failure) => failure.code,
          'code',
          AuthFailureCode.invalidCredentials,
        ),
      ),
    );
    expect(repository.currentUser(), isNull);
    expect(repository.isEmailVerified(), isFalse);
  });

  test('cadastro cria usuário pendente de verificação', () async {
    final events = await observeEvents();

    await repository.signUp('nova@aidplay.tv', 'Senha123!', 'Nova Viewer');

    expect(repository.signUpAttempts, ['nova@aidplay.tv']);
    expect(repository.currentUser, isNotNull);
    expect(repository.currentUser()!.displayName, 'Nova Viewer');
    expect(repository.currentUser()!.emailVerified, isFalse);
    expect(repository.isEmailVerified(), isFalse);
    expect(events.last!.emailVerified, isFalse);

    await expectLater(
      repository.signIn('nova@aidplay.tv', 'senha-errada'),
      throwsA(isA<AuthFailure>()),
    );
  });

  test('logout remove o usuário e emite sessão vazia', () async {
    final events = await observeEvents();
    await repository.signIn('viewer@aidplay.tv', 'Senha123!');

    await repository.signOut();

    expect(repository.currentUser(), isNull);
    expect(events.last, isNull);
  });

  test(
    'recuperação de senha registra e-mail e rejeita conta inexistente',
    () async {
      await repository.resetPassword('viewer@aidplay.tv');
      expect(repository.resetRequests, ['viewer@aidplay.tv']);

      await expectLater(
        repository.resetPassword('desconhecida@aidplay.tv'),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.code,
            'code',
            AuthFailureCode.invalidEmail,
          ),
        ),
      );
    },
  );

  test('reenvio usa o e-mail da sessão atual', () async {
    await repository.signUp('nova@aidplay.tv', 'Senha123!', 'Nova Viewer');

    await repository.resendVerification();
    await repository.resendVerification(email: 'outro@aidplay.tv');

    expect(repository.resends, ['nova@aidplay.tv', 'outro@aidplay.tv']);
  });

  test('verificação de e-mail atualiza o estado observado', () async {
    final events = await observeEvents();
    await repository.signUp('nova@aidplay.tv', 'Senha123!', 'Nova Viewer');

    repository.markVerified();
    await Future<void>.delayed(Duration.zero);

    expect(repository.isEmailVerified(), isTrue);
    expect(repository.currentUser()!.emailVerified, isTrue);
    expect(events.last!.emailVerified, isTrue);
  });
}
