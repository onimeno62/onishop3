// Notifications & alerts — Assistant controls (settings §14.13/§14.10;
// D-150 C-10/C-14, D-153).
//
// Exactly the approved control set: assistant enable/disable, toggles for
// the supported D-150 message categories (subject to source-module
// availability), and the Android notification preference/permission
// group. No schedule, quiet hours, threshold editor, model selector,
// per-domain permission matrix or chat control exists. Category rows
// appear only while the assistant is enabled; the cheque category row is
// HIDDEN while the cheque module is disabled (SKILL rule 9) — never a
// disabled toggle pretending to work.
//
// Honest status boundary: OS notification delivery is not engineered in
// this build, so the permission row reports its explicit unset state
// instead of a fabricated granted/denied value (assistant contract §5).
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'settings_service.dart' show SettingKeys;

class NotificationsSettingsPage extends StatefulWidget {
  const NotificationsSettingsPage({super.key});

  @override
  State<NotificationsSettingsPage> createState() =>
      _NotificationsSettingsPageState();
}

class _NotificationsSettingsPageState
    extends State<NotificationsSettingsPage> {
  bool? _assistantEnabled;
  bool? _chequeModuleEnabled;
  Map<String, String> _categories = const {};
  bool? _notificationsPref;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final services = AppScope.of(context);
    final settings = services.settings;
    final modules = services.modules;
    if (settings == null) return;
    final values = await settings.readAll();
    bool? chequeEnabled;
    if (modules != null) {
      chequeEnabled = await modules.isEnabled('cheques');
    }
    if (!mounted) return;
    setState(() {
      _assistantEnabled = values[SettingKeys.assistantEnabled] != '0';
      _chequeModuleEnabled = chequeEnabled;
      _categories = values;
      _notificationsPref =
          values[SettingKeys.notificationsEnabled] == '1';
    });
  }

  Future<void> _write(String key, String value) async {
    final services = AppScope.of(context);
    try {
      await services.settings?.write(key, value);
      services.notifyChanged();
      await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(AppLocalizations.of(context)!.settingsSaveFailed)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final assistantEnabled = _assistantEnabled;
    if (assistantEnabled == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.assistantSettingsTitle,
            style: TextStyle(color: tokens.textPrimary, fontSize: 18)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(OniTokens.pageGutter),
          children: [
            // Master switch: full-width row (D-153 §14.13).
            _Row(
              tokens: tokens,
              icon: Icons.auto_awesome_outlined,
              title: l10n.assistantEnableLabel,
              subtitle: l10n.assistantEnableSubtitle,
              trailing: Switch(
                value: assistantEnabled,
                onChanged: (v) => _write(
                    SettingKeys.assistantEnabled, v ? '1' : '0'),
              ),
            ),
            const SizedBox(height: OniTokens.space12),
            // Category controls appear only when enabled (D-153 §14.13).
            if (assistantEnabled) ...[
              Text(l10n.assistantCategoriesLabel,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary)),
              const SizedBox(height: OniTokens.space8),
              _CategoryRow(
                tokens: tokens,
                l10n: l10n,
                icon: Icons.inventory_2_outlined,
                title: l10n.categoryLowStock,
                value:
                    _categories[SettingKeys.assistantCategoryLowStock] != '0',
                onChanged: (v) => _write(
                    SettingKeys.assistantCategoryLowStock, v ? '1' : '0'),
              ),
              _CategoryRow(
                tokens: tokens,
                l10n: l10n,
                icon: Icons.trending_flat_outlined,
                title: l10n.categoryLowMovement,
                value: _categories[
                        SettingKeys.assistantCategoryLowMovement] !=
                    '0',
                onChanged: (v) => _write(
                    SettingKeys.assistantCategoryLowMovement,
                    v ? '1' : '0'),
              ),
              // Cheque category: hidden while the cheque module is off
              // (SKILL rule 9) — historical data stays; no disabled row.
              if (_chequeModuleEnabled == true)
                _CategoryRow(
                  tokens: tokens,
                  l10n: l10n,
                  icon: Icons.event_note_outlined,
                  title: l10n.categoryDueCheque,
                  subtitle: l10n.categoryDueChequeRequiresModule,
                  value: _categories[
                          SettingKeys.assistantCategoryDueCheque] !=
                      '0',
                  onChanged: (v) => _write(
                      SettingKeys.assistantCategoryDueCheque,
                      v ? '1' : '0'),
                ),
              _CategoryRow(
                tokens: tokens,
                l10n: l10n,
                icon: Icons.task_outlined,
                title: l10n.categoryIncompleteOps,
                value: _categories[
                        SettingKeys.assistantCategoryIncompleteOps] !=
                    '0',
                onChanged: (v) => _write(
                    SettingKeys.assistantCategoryIncompleteOps,
                    v ? '1' : '0'),
              ),
            ],
            const SizedBox(height: OniTokens.space16),
            Text(l10n.notificationsGroupLabel,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary)),
            const SizedBox(height: OniTokens.space8),
            _Row(
              tokens: tokens,
              icon: Icons.notifications_none_outlined,
              title: l10n.notificationsPrefLabel,
              trailing: Switch(
                value: _notificationsPref ?? false,
                // Delivery/permission is not engineered in this build; the
                // preference persists without claiming a granted state.
                onChanged: (v) => _write(
                    SettingKeys.notificationsEnabled, v ? '1' : '0'),
              ),
            ),
            _Row(
              tokens: tokens,
              icon: Icons.privacy_tip_outlined,
              title: l10n.notificationsPermissionLabel,
              subtitle: l10n.notificationsPermissionUnset,
            ),
            const SizedBox(height: OniTokens.space16),
            Text(l10n.assistantSettingsNote,
                style: TextStyle(
                    fontSize: 11,
                    color: tokens.textSecondary,
                    height: 1.7)),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.tokens,
    required this.l10n,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final OniTokens tokens;
  final AppLocalizations l10n;
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return _Row(
      tokens: tokens,
      icon: icon,
      title: title,
      subtitle: subtitle,
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.tokens,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final OniTokens tokens;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints:
          const BoxConstraints(minHeight: OniTokens.minTouchTarget),
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: tokens.textPrimary),
          const SizedBox(width: OniTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary)),
                if (subtitle != null)
                  Text(subtitle!,
                      style: TextStyle(
                          fontSize: 11,
                          color: tokens.textSecondary,
                          height: 1.6)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
