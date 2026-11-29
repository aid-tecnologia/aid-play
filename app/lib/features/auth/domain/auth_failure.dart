/// Códigos estáveis de falha de autenticação para a UI decidir o feedback.
enum AuthFailureCode {
  invalidCredentials,
  emailNotVerified,
  invalidEmail,
  weakPassword,
  emailAlreadyInUse,
  generic,
}

/// Falha de autenticação já traduzida para pt-BR (ADR-006).
///
/// A mensagem é curta e vem dos valores das chaves ARB; o [code] permite que
/// as telas reajam sem comparar textos.
class AuthFailure implements Exception {
  const AuthFailure(this.code, this.message);

  final AuthFailureCode code;
  final String message;

  @override
  String toString() => 'AuthFailure(${code.name}): $message';
}
