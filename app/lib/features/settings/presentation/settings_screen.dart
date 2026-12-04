import 'package:aid_play/core/preferences/preferences_providers.dart';
import 'package:aid_play/core/sync/user_sync_service.dart';
import 'package:aid_play/features/auth/data/auth_providers.dart';
import 'package:aid_play/features/catalog/application/catalog_providers.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/utils/app_version.dart';
import 'package:aid_play/shared/widgets/aid_app_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Configurações locais persistidas com SharedPreferences (spec aid_play_settings).
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const _lowLatency = 'settings_low_latency';
  static const _autoReconnect = 'settings_auto_reconnect';
  static const _hardwareAcceleration = 'settings_hardware_acceleration';
  static const _wifiOnly = 'settings_wifi_only';
  static const _autoRotate = 'settings_auto_rotate';
  static const _qualityKey = 'settings_quality';
  static const _bufferKey = 'settings_buffer_size';
  static const _ambienceKey = 'settings_ambience';
  static const _epgDensityKey = 'settings_epg_density';
  static const _userAgentKey = 'settings_user_agent';
  static const _subtitleSizeKey = 'settings_subtitle_size';
  static const _subtitleFontKey = 'settings_subtitle_font';
  static const _subtitleScrimKey = 'settings_subtitle_scrim';

  final _toggles = <String, bool>{
    _lowLatency: true,
    _autoReconnect: true,
    _hardwareAcceleration: true,
    _wifiOnly: false,
    _autoRotate: true,
  };
  String _quality = 'auto';
  String _buffer = 'balanced';
  String _ambience = 'cinema';
  String _epgDensity = 'comfortable';
  String _subtitleSize = 'medium';
  String _subtitleFont = 'sans';
  String _subtitleScrim = 'soft';
  final _userAgentController = TextEditingController();
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _userAgentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await ref.read(appPreferencesProvider.future);
    final values = <String, bool>{};
    for (final entry in _toggles.entries) {
      values[entry.key] = prefs.getBool(entry.key) ?? entry.value;
    }
    if (!mounted) return;
    setState(() {
      _toggles.addAll(values);
      _quality = prefs.getString(_qualityKey) ?? _quality;
      _buffer = prefs.getString(_bufferKey) ?? _buffer;
      _ambience = prefs.getString(_ambienceKey) ?? _ambience;
      _epgDensity = prefs.getString(_epgDensityKey) ?? _epgDensity;
      _userAgentController.text = prefs.getString(_userAgentKey) ?? '';
      _subtitleSize = prefs.getString(_subtitleSizeKey) ?? _subtitleSize;
      _subtitleFont = prefs.getString(_subtitleFontKey) ?? _subtitleFont;
      _subtitleScrim = prefs.getString(_subtitleScrimKey) ?? _subtitleScrim;
    });
  }

  Future<void> _setBool(String key, bool value) async {
    setState(() => _toggles[key] = value);
    final prefs = await ref.read(appPreferencesProvider.future);
    await prefs.setBool(key, value);
  }

  Future<void> _setString(String key, String value) async {
    setState(() {
      switch (key) {
        case _qualityKey:
          _quality = value;
        case _bufferKey:
          _buffer = value;
        case _ambienceKey:
          _ambience = value;
        case _epgDensityKey:
          _epgDensity = value;
        case _subtitleSizeKey:
          _subtitleSize = value;
        case _subtitleFontKey:
          _subtitleFont = value;
        case _subtitleScrimKey:
          _subtitleScrim = value;
      }
    });
    final prefs = await ref.read(appPreferencesProvider.future);
    await prefs.setString(key, value);
  }

  Future<void> _saveUserAgent() async {
    final prefs = await ref.read(appPreferencesProvider.future);
    await prefs.setString(_userAgentKey, _userAgentController.text.trim());
  }

  Future<void> _syncNow() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _syncing = true);
    try {
      final service = await ref.read(userSyncServiceProvider.future);
      final result = await service.migrate();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.alreadyMigrated
                ? '${l10n.lastSynced}: ${result.migratedAt ?? l10n.today}'
                : '${l10n.syncComplete}: ${result.favoritesCount} ${l10n.favoritesCountLabel}',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.syncFailed)));
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _clearCache() async {
    final l10n = AppLocalizations.of(context)!;
    final repository = await ref.read(catalogRepositoryProvider.future);
    await repository.clear();
    if (!mounted) return;
    ref.invalidate(catalogManifestProvider);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.clearCache)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final user = ref.watch(authStateProvider).value;

    return Scaffold(
      appBar: AidAppBar(title: l10n.settings, showBack: true, showAvatar: true),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: colors.surfaceContainerHighest,
                    child: Icon(Icons.person_rounded, color: colors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(l10n.proMember),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.workspace_premium_rounded,
                              size: 16,
                              color: colors.tertiary,
                            ),
                          ],
                        ),
                        Text(
                          user?.email ?? l10n.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.manageAccount,
                    icon: const Icon(Icons.manage_accounts_rounded),
                    onPressed: () => context.push('/profile'),
                  ),
                ],
              ),
            ),
          ),
          _Section(
            title: l10n.playbackStream,
            children: [
              _Segmented<String>(
                label: l10n.defaultQuality,
                value: _quality,
                items: [
                  (value: 'auto', label: l10n.qualityAuto),
                  (value: '720p', label: '720p'),
                  (value: '1080p', label: '1080p'),
                  (value: '4k', label: '4K'),
                ],
                onChanged: (value) => _setString(_qualityKey, value),
              ),
              _Segmented<String>(
                label: l10n.bufferSize,
                value: _buffer,
                items: [
                  (value: 'small', label: '64 MB'),
                  (value: 'balanced', label: l10n.balanced),
                  (value: 'large', label: '256 MB'),
                ],
                onChanged: (value) => _setString(_bufferKey, value),
              ),
              _Toggle(
                icon: Icons.hardware_rounded,
                title: l10n.hardwareAcceleration,
                value: _toggles[_hardwareAcceleration] ?? true,
                onChanged: (value) => _setBool(_hardwareAcceleration, value),
              ),
              _Toggle(
                icon: Icons.bolt_rounded,
                title: l10n.lowLatency,
                value: _toggles[_lowLatency] ?? true,
                onChanged: (value) => _setBool(_lowLatency, value),
              ),
              _Toggle(
                icon: Icons.repeat_rounded,
                title: l10n.autoReconnect,
                value: _toggles[_autoReconnect] ?? true,
                onChanged: (value) => _setBool(_autoReconnect, value),
              ),
            ],
          ),
          _Section(
            title: l10n.networkData,
            children: [
              _Toggle(
                icon: Icons.wifi_rounded,
                title: l10n.wifiOnly,
                value: _toggles[_wifiOnly] ?? false,
                onChanged: (value) => _setBool(_wifiOnly, value),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.customUserAgent,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _userAgentController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'AID Play / Android',
                        filled: true,
                        fillColor: colors.surfaceContainerHigh,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _saveUserAgent,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: Text(l10n.save),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          _Section(
            title: l10n.interfaceDisplay,
            children: [
              _Toggle(
                icon: Icons.screen_rotation_rounded,
                title: l10n.fullscreenAutoRotate,
                value: _toggles[_autoRotate] ?? true,
                onChanged: (value) => _setBool(_autoRotate, value),
              ),
              ListTile(
                leading: Icon(Icons.dark_mode_rounded, color: colors.primary),
                title: Text(l10n.appearanceTheme),
                subtitle: Text(l10n.cinemaDark),
              ),
              _Segmented<String>(
                label: l10n.playerAmbience,
                value: _ambience,
                items: [
                  (value: 'cinema', label: l10n.cinemaDark),
                  (value: 'oled', label: l10n.oledPureBlack),
                ],
                onChanged: (value) => _setString(_ambienceKey, value),
              ),
              _Segmented<String>(
                label: l10n.epgDensity,
                value: _epgDensity,
                items: [
                  (value: 'compact', label: l10n.compact),
                  (value: 'comfortable', label: l10n.comfortable),
                ],
                onChanged: (value) => _setString(_epgDensityKey, value),
              ),
            ],
          ),
          _Section(
            title: l10n.audioSubtitles,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'GOAAAL!',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colors.onSurface,
                      backgroundColor: colors.surface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
              _Segmented<String>(
                label: l10n.subtitleSize,
                value: _subtitleSize,
                items: [
                  (value: 'small', label: l10n.small),
                  (value: 'medium', label: l10n.medium),
                  (value: 'large', label: l10n.large),
                ],
                onChanged: (value) => _setString(_subtitleSizeKey, value),
              ),
              _Segmented<String>(
                label: l10n.subtitleFont,
                value: _subtitleFont,
                items: [
                  (value: 'sans', label: 'Inter'),
                  (value: 'serif', label: 'Serif'),
                ],
                onChanged: (value) => _setString(_subtitleFontKey, value),
              ),
              _Segmented<String>(
                label: l10n.subtitleScrim,
                value: _subtitleScrim,
                items: [
                  (value: 'soft', label: l10n.subtle),
                  (value: 'strong', label: l10n.strong),
                ],
                onChanged: (value) => _setString(_subtitleScrimKey, value),
              ),
            ],
          ),
          _Section(
            title: l10n.accountSync,
            children: [
              ListTile(
                leading: Icon(Icons.cloud_sync_rounded, color: colors.primary),
                title: Text(l10n.syncNow),
                subtitle: Text(l10n.syncedLocally),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _syncing ? null : _syncNow,
              ),
              ListTile(
                leading: Icon(Icons.storage_rounded, color: colors.primary),
                title: Text(l10n.clearCache),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _clearCache,
              ),
            ],
          ),
          _Section(
            title: l10n.aboutLegal,
            children: [
              for (final label in [
                l10n.termsOfUse,
                l10n.privacyPolicy,
                l10n.licenses,
              ])
                ListTile(
                  leading: Icon(Icons.gavel_rounded, color: colors.primary),
                  title: Text(label),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(l10n.comingSoon))),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.live_tv_rounded, size: 40, color: colors.primary),
                const SizedBox(height: 8),
                Text(
                  l10n.appName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                FutureBuilder<String>(
                  future: AppVersion.load(),
                  builder: (context, snapshot) => Text(
                    l10n.versionLabel(snapshot.data ?? 'v'),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<({T value, String label})> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<T>(
            // O ícone de seleção rouba largura e força rótulos longos como
            // "Automática"/"Equilibrado" a quebrar em três linhas.
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            segments: items
                .map(
                  (item) => ButtonSegment<T>(
                    value: item.value,
                    label: Text(item.label, maxLines: 1),
                  ),
                )
                .toList(),
            selected: {value},
            onSelectionChanged: (selected) => onChanged(selected.first),
          ),
        ],
      ),
    );
  }
}
