// Optional module toggles — D-154 approved controls (settings §14.15,
// §5, design §20.4, SKILL rule 9).
//
// The list shows exactly the approved Stage 1 configurable modules
// (cheques, installments); Stage 2 modules are never shown. Each row names
// the affected entry points; a disable action passes the impact-preview
// confirmation (§5) — with no open documents in this build the preview
// lists the hidden creation paths. Data is never deleted; re-enabling
// restores historical access.
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../features/settings/module_catalog_service.dart';
import '../../l10n/generated/app_localizations.dart';

class ModuleSettingsPage extends StatefulWidget {
  const ModuleSettingsPage({super.key});

  @override
  State<ModuleSettingsPage> createState() => _ModuleSettingsPageState();
}

class _ModuleSettingsPageState extends State<ModuleSettingsPage> {
  List<ModuleState>? _modules;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final modules = AppScope.of(context).modules;
    if (modules == null) return;
    final list = await modules.stage1Modules();
    if (!mounted) return;
    setState(() => _modules = list);
  }

  Future<void> _toggle(ModuleState module, bool newValue) async {
    final modules = AppScope.of(context).modules;
    final l10n = AppLocalizations.of(context)!;
    if (modules == null) return;
    if (!module.isEnabled && !newValue) {
      // Disabling is the potentially unsafe direction: confirm first.
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.moduleDisableConfirmTitle),
          content: Text(l10n.moduleDisableConfirmBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancelAction),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.confirmAction),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    try {
      await modules.setEnabled(module.moduleKey, newValue);
      await AppScope.of(context).notifyChangedAsync();
      await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.settingsSaveFailed)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final modules = _modules;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.modulesPageTitle,
            style: TextStyle(color: tokens.textPrimary, fontSize: 18)),
      ),
      body: SafeArea(
        child: modules == null
            ? const Center(
                child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 2)))
            : ListView(
                padding: const EdgeInsets.all(OniTokens.pageGutter),
                children: [
                  for (final module in modules)
                    Padding(
                      padding:
                          const EdgeInsets.only(bottom: OniTokens.space8),
                      child: _ModuleRow(
                        tokens: tokens,
                        title: module.moduleKey == 'cheques'
                            ? l10n.moduleChequesTitle
                            : l10n.moduleInstallmentsTitle,
                        effect: module.moduleKey == 'cheques'
                            ? l10n.moduleChequesEffect
                            : l10n.moduleInstallmentsEffect,
                        value: module.isEnabled,
                        onChanged: (v) => _toggle(module, v),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _ModuleRow extends StatelessWidget {
  const _ModuleRow({
    required this.tokens,
    required this.title,
    required this.effect,
    required this.value,
    required this.onChanged,
  });

  final OniTokens tokens;
  final String title;
  final String effect;
  final bool value;
  final ValueChanged<bool> onChanged;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary)),
                const SizedBox(height: OniTokens.space4),
                Text(effect,
                    style: TextStyle(
                        fontSize: 11,
                        color: tokens.textSecondary,
                        height: 1.6)),
              ],
            ),
          ),
          const SizedBox(width: OniTokens.space8),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
