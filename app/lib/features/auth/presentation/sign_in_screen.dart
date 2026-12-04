import 'package:aid_play/features/auth/data/auth_providers.dart';
import 'package:aid_play/core/sync/user_sync_service.dart';
import 'package:aid_play/features/auth/domain/auth_failure.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/back_guard.dart';

import 'auth_widgets.dart';

/// Tela de entrada fiel ao protótipo `aid_play_sign_in` (rota `/sign-in`).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberDevice = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = l10n.invalidCredentials);
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = l10n.enterDetails);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signIn(email, password);
      unawaited(_syncLocalData());
      if (!mounted) return;
      context.go('/');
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

  Future<void> _syncLocalData() async {
    try {
      final service = await ref.read(userSyncServiceProvider.future);
      final result = await service.migrate();
      if (!mounted || !result.hadConflicts) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.syncComplete)),
      );
    } catch (_) {
      // A sincronização é best-effort: o login não deve falhar por causa dela.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return BackGuard(
      fallbackLocation: '/',
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 8,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => context.go('/'),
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
                  '${l10n.appName} • ${l10n.signIn}',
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
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 4,
                          backgroundColor: colors.secondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.streamingNodeReady.toUpperCase(),
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.secondary,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () => context.go('/'),
                      child: Text(l10n.skip),
                    ),
                  ],
                ),
                const AuthHeroBadge(
                  icon: Icons.smart_display_rounded,
                  showOnlineDot: true,
                ),
                Text(
                  l10n.welcomeBack,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.cloudSyncBody,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                AuthStatusCard(
                  icon: Icons.cloud_sync_rounded,
                  title: l10n.aidCloudSync,
                  body: l10n.cloudSyncReadyBody,
                ),
                const SizedBox(height: 24),
                TextField(
                  key: const Key('sign-in-email'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: l10n.email,
                    prefixIcon: const Icon(Icons.alternate_email_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('sign-in-password'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: l10n.password,
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Checkbox(
                            value: _rememberDevice,
                            onChanged: (value) => setState(
                              () => _rememberDevice = value ?? false,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              l10n.rememberDevice,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/forgot-password'),
                      child: Text(l10n.forgotPassword),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  AuthErrorBanner(message: _error!),
                  const SizedBox(height: 12),
                ],
                AuthPrimaryButton(
                  label: l10n.signInToAidPlay,
                  loading: _loading,
                  onPressed: _submit,
                  icon: Icons.login_rounded,
                ),
                const SizedBox(height: 24),
                AuthDivider(label: l10n.orContinueWith),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: null,
                        child: const Text('Google'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: null,
                        child: const Text('Apple'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(l10n.comingSoon))),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: Text(l10n.tvCode),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.live_tv_rounded, color: colors.secondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.browseAsGuest,
                              style: textTheme.titleSmall,
                            ),
                            Text(
                              l10n.guestAccessBody,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go('/'),
                        child: Text(l10n.explore),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(l10n.noAccount, style: textTheme.bodyMedium),
                    TextButton(
                      onPressed: () => context.go('/sign-up'),
                      child: Text(l10n.signUp),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_person_rounded,
                      size: 16,
                      color: colors.secondary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.protectedBy,
                        textAlign: TextAlign.center,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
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
