/// Usuário autenticado do AID Play, desacoplado do cliente Supabase.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.displayName,
    this.emailVerified = false,
  });

  final String id;
  final String email;
  final String? displayName;
  final bool emailVerified;

  AuthUser copyWith({
    String? id,
    String? email,
    String? displayName,
    bool? emailVerified,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      emailVerified: emailVerified ?? this.emailVerified,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AuthUser &&
        other.id == id &&
        other.email == email &&
        other.displayName == displayName &&
        other.emailVerified == emailVerified;
  }

  @override
  int get hashCode => Object.hash(id, email, displayName, emailVerified);

  @override
  String toString() =>
      'AuthUser(id: $id, email: $email, displayName: $displayName, '
      'emailVerified: $emailVerified)';
}
