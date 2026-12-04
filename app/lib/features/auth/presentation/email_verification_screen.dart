import 'dart:async';

import 'package:aid_play/features/auth/data/auth_providers.dart';
import 'package:aid_play/features/auth/domain/auth_failure.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/back_guard.dart';

import 'auth_widgets.dart';

/// Verificação de e-mail após o cadastro (rota `/verify-email`).
class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({super.key, this.email});

  /// E-mail exibido no texto de ajuda (quando não há sessão ainda).
  final String? email;

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  final _codeController = TextEditingController();
  final _codeFocus = FocusNode();
  String _code = '';
  bool _loading = false;
  String? _error;
  String? _info;
  int _cooldown = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _codeController.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .resendVerification(
            email:
                widget.email ??
                ref.read(authRepositoryProvider).currentUser()?.email,
          );
      if (!mounted) return;
      setState(() => _info = l10n.verificationSent);
      _startCooldown();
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

  Future<void> _verify() async {
    final l10n = AppLocalizations.of(context)!;
    final repository = ref.read(authRepositoryProvider);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // O protótipo mostra um OTP de 6 dígitos; quando preenchido, validamos
      // o código. Com o campo vazio, mantemos o fluxo de link por e-mail.
      if (_code.length == 6) {
        final email = widget.email ?? repository.currentUser()?.email;
        if (email == null || email.isEmpty) {
          setState(() => _error = l10n.email);
          return;
        }
        await repository.verifyOtp(email: email, code: _code);
      }
      await repository.refreshSession();
      final verified = repository.isEmailVerified();
      if (!mounted) return;
      if (verified) {
        context.go('/');
      } else {
        setState(() => _error = l10n.verificationSent);
      }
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
    final email =
        widget.email ??
        ref.watch(authStateProvider).value?.email ??
        ref.read(authRepositoryProvider).currentUser()?.email ??
        l10n.email;

    return BackGuard(
      fallbackLocation: '/sign-in',
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => context.go('/sign-in'),
          ),
          title: Text(l10n.verifyEmail),
          actions: [
            IconButton(
              icon: const Icon(Icons.person_outline_rounded),
              onPressed: () => context.go('/profile'),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthHeroBadge(
                  icon: Icons.mark_email_unread_rounded,
                  showShield: true,
                ),
                const SizedBox(height: 4),
                Align(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 4,
                          backgroundColor: colors.secondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.verifyEmail,
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.verifyEmail,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '${l10n.verificationSent}: $email',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                GestureDetector(
                  onTap: () => _codeFocus.requestFocus(),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(6, (index) {
                          final filled = index < _code.length;
                          final active = index == _code.length;
                          return Container(
                            width: 46,
                            height: 56,
                            decoration: BoxDecoration(
                              color: active
                                  ? colors.surfaceContainerHighest
                                  : filled
                                  ? colors.surfaceContainerHigh
                                  : colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(14),
                              border: active
                                  ? Border.all(color: colors.primaryContainer)
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: filled
                                ? Text(
                                    _code[index],
                                    style: textTheme.headlineSmall,
                                  )
                                : active
                                ? Container(
                                    width: 2,
                                    height: 24,
                                    color: colors.primaryContainer,
                                  )
                                : CircleAvatar(
                                    radius: 4,
                                    backgroundColor: colors.outlineVariant,
                                  ),
                          );
                        }),
                      ),
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0,
                          child: TextField(
                            key: const Key('verification-code-field'),
                            controller: _codeController,
                            focusNode: _codeFocus,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            onChanged: (value) => setState(
                              () => _code = value.replaceAll(RegExp(r'\D'), ''),
                            ),
                            decoration: const InputDecoration(
                              counterText: '',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AuthStatusCard(
                  icon: Icons.schedule_rounded,
                  title: l10n.verificationSent,
                  body: l10n.email,
                  iconColor: colors.primary,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(l10n.resendCode, style: textTheme.bodyMedium),
                    TextButton(
                      onPressed: _loading || _cooldown > 0 ? null : _resend,
                      child: Text(
                        _cooldown > 0
                            ? l10n.resendIn(_cooldown)
                            : l10n.resendCode,
                      ),
                    ),
                  ],
                ),
                if (_info != null) ...[
                  AuthStatusCard(
                    icon: Icons.check_circle_outline_rounded,
                    title: l10n.checkEmail,
                    body: _info!,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_error != null) ...[
                  AuthErrorBanner(message: _error!),
                  const SizedBox(height: 12),
                ],
                AuthPrimaryButton(
                  label: _loading ? l10n.loading : l10n.verifyEmail,
                  loading: _loading,
                  onPressed: _verify,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.go('/settings'),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l10n.changeEmail),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: Text(l10n.support),
                            content: Text(l10n.comingSoon),
                            actions: [
                              IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                        ),
                        icon: const Icon(Icons.support_agent_outlined),
                        label: Text(l10n.support),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                AuthStatusCard(
                  icon: Icons.live_tv_rounded,
                  title: l10n.featuredLive,
                  body: l10n.sample1,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 14,
                      color: colors.secondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.verified,
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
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
