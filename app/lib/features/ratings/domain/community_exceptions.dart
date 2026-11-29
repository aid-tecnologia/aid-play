/// Exceções amigáveis compartilhadas pelas três features da comunidade
/// (avaliações, comentários e denúncias).
///
/// A UI traduz esses estados para `AppLocalizations.loginRequired` e
/// `AppLocalizations.errorGeneric`, nunca exibindo detalhes técnicos do
/// Supabase ao usuário.
class CommunityAuthException implements Exception {
  const CommunityAuthException([
    this.message = 'Entre na sua conta para continuar.',
  ]);

  final String message;

  @override
  String toString() => 'CommunityAuthException: $message';
}

/// Lançada quando o registro existe, mas não pertence ao usuário autenticado.
class CommunityPermissionException implements Exception {
  const CommunityPermissionException([
    this.message = 'Você só pode alterar o seu próprio conteúdo.',
  ]);

  final String message;

  @override
  String toString() => 'CommunityPermissionException: $message';
}
