import 'package:aid_play/core/preferences/preferences_providers.dart';
import 'package:aid_play/core/sync/user_sync_service.dart';
import 'package:aid_play/features/catalog/application/catalog_providers.dart';
import 'package:aid_play/l10n/app_localizations.dart';
import 'package:aid_play/shared/widgets/app_logo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  final _toggles = <String, bool>{
    _lowLatency: true,
    _autoReconnect: true,
    _hardwareAcceleration: true,
    _wifiOnly: false,
    _autoRotate: true,
  };
  String _quality = 'auto';
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _load();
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
    });
  }

  Future<void> _setBool(String key, bool value) async {
    setState(() => _toggles[key] = value);
    final prefs = await ref.read(appPreferencesProvider.future);
    await prefs.setBool(key, value);
  }

  Future<void> _setQuality(String value) async {
    setState(() => _quality = value);
    final prefs = await ref.read(appPreferencesProvider.future);
    await prefs.setString(_qualityKey, value);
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

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarLogo(),
        title: Text(l10n.settings),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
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
                onChanged: _setQuality,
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
                Text(
                  l10n.versionLabel,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant),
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
            segments: items
                .map(
                  (item) => ButtonSegment<T>(
                    value: item.value,
                    label: Text(item.label),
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
