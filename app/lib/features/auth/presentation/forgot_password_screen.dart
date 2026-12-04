import 'package:aid_play/features/auth/data/auth_providers.dart';
import 'package:aid_play/features/auth/domain/auth_failure.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/back_guard.dart';

import 'auth_widgets.dart';

/// Recuperação de senha (rota `/forgot-password`).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = l10n.invalidCredentials);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).resetPassword(email);
      if (!mounted) return;
      setState(() => _sent = true);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => _error = failure.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = l10n.authError);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BackGuard(
      fallbackLocation: '/sign-in',
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 8,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => context.go('/sign-in'),
          ),
          title: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: const AppLogo(size: 30),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${l10n.appName} • ${l10n.forgotPassword}',
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.help_outline_rounded),
              onPressed: () {},
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthHeroBadge(icon: Icons.lock_reset_rounded),
                const SizedBox(height: 8),
                Text(
                  l10n.forgotPassword,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.recoveryBody,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                if (_sent) ...[
                  Container(
                    key: const Key('check-email-card'),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.mark_email_read_rounded,
                          size: 44,
                          color: colors.secondary,
                        ),
                        const SizedBox(height: 12),
                        Text(l10n.checkEmail, style: textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(
                          l10n.verificationSent,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  AuthPrimaryButton(
                    label: l10n.signIn,
                    onPressed: () => context.go('/sign-in'),
                  ),
                ] else ...[
                  TextField(
                    key: const Key('forgot-email'),
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: l10n.email,
                      prefixIcon: const Icon(Icons.mail_outline_rounded),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.cancel_outlined),
                        onPressed: () => _emailController.clear(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AuthStatusCard(
                    icon: Icons.info_outline_rounded,
                    title: l10n.checkEmail,
                    body: l10n.checkSpam,
                    iconColor: colors.primary,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    AuthErrorBanner(message: _error!),
                  ],
                  const SizedBox(height: 20),
                  AuthPrimaryButton(
                    label: l10n.sendResetLink,
                    loading: _loading,
                    onPressed: _submit,
                    icon: Icons.send_rounded,
                  ),
                  const SizedBox(height: 24),
                  AuthDivider(label: l10n.tryAnotherWay),
                  const SizedBox(height: 16),
                  AuthStatusCard(
                    icon: Icons.auto_awesome_outlined,
                    title: l10n.magicLink,
                    body: l10n.magicLinkBody,
                  ),
                  const SizedBox(height: 12),
                  AuthStatusCard(
                    icon: Icons.sms_outlined,
                    title: l10n.smsPhoneVerification,
                    body: l10n.smsPhoneVerificationBody,
                    iconColor: colors.primary,
                  ),
                  const SizedBox(height: 12),
                  AuthStatusCard(
                    icon: Icons.tv_rounded,
                    title: l10n.connectAndroidTv,
                    body: l10n.connectAndroidTvBody,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        l10n.rememberPassword,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go('/sign-in'),
                        child: Text(l10n.backToSignIn),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.support_agent_rounded,
                      size: 16,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.needHelp,
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    TextButton(
                      onPressed: () => ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(l10n.comingSoon))),
                      child: Text(l10n.contactSupport),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
