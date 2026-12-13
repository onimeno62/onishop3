// Theme and appearance — D-154 approved controls (settings §14.17, §7;
// D-055, D-146).
//
// EXACTLY three approved mode choices: «روشن»، «تاریک»، «مطابق سیستم» —
// modes of the single D-146 skin. Each row carries a small static preview
// of the same skin in that mode (background, card, primary action, normal
// text). No palette grid, no custom color, no Skin selector, no wallpaper,
// no animated preview. Selecting updates the preview; Apply commits;
// leaving without applying preserves the previous mode.
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../app/theme/theme_controller.dart';
import '../../l10n/generated/app_localizations.dart';

class AppearanceSettingsPage extends StatefulWidget {
  const AppearanceSettingsPage({super.key});

  @override
  State<AppearanceSettingsPage> createState() =>
      _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<AppearanceSettingsPage> {
  AppThemeMode? _candidate;
  AppThemeMode? _committed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final controller = AppScope.of(context).theme;
    if (!mounted) return;
    setState(() {
      _committed = controller.value;
      _candidate = controller.value;
    });
  }

  Future<void> _apply() async {
    final services = AppScope.of(context);
    final controller = services.theme;
    try {
      await controller.apply(_candidate!);
      if (!mounted) return;
      setState(() => _committed = _candidate);
      services.notifyChanged();
      if (mounted) Navigator.of(context).pop();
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

  void _cancel() {
    // Leaving without applying restores the prior mode preview.
    setState(() => _candidate = _committed);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final candidate = _candidate;
    if (candidate == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final changed = candidate != _committed;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.appearancePageTitle,
            style: TextStyle(color: tokens.textPrimary, fontSize: 18)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(OniTokens.pageGutter),
                children: [
                  for (final mode in AppThemeMode.values)
                    Padding(
                      padding:
                          const EdgeInsets.only(bottom: OniTokens.space8),
                      child: _ModeRow(
                        tokens: tokens,
                        l10n: l10n,
                        label: switch (mode) {
                          AppThemeMode.light => l10n.appearanceModeLight,
                          AppThemeMode.dark => l10n.appearanceModeDark,
                          AppThemeMode.system => l10n.appearanceModeSystem,
                        },
                        selected: candidate == mode,
                        previewTokens: _previewTokens(mode),
                        onTap: () => setState(() => _candidate = mode),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(OniTokens.pageGutter),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: OniTokens.minTouchTarget,
                      child: OutlinedButton(
                        onPressed: changed ? _cancel : null,
                        child: Text(l10n.cancelAction),
                      ),
                    ),
                  ),
                  const SizedBox(width: OniTokens.space12),
                  Expanded(
                    child: SizedBox(
                      height: OniTokens.minTouchTarget,
                      child: FilledButton(
                        onPressed: changed ? _apply : null,
                        child: Text(l10n.appearanceApply),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  OniTokens _previewTokens(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return OniTokens.light;
      case AppThemeMode.dark:
        return OniTokens.dark;
      case AppThemeMode.system:
        // System preview follows the platform brightness of this context.
        return View.of(context).platformDispatcher.platformBrightness ==
                Brightness.dark
            ? OniTokens.dark
            : OniTokens.light;
    }
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({
    required this.tokens,
    required this.l10n,
    required this.label,
    required this.selected,
    required this.previewTokens,
    required this.onTap,
  });

  final OniTokens tokens;
  final AppLocalizations l10n;
  final String label;
  final bool selected;
  final OniTokens previewTokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(OniTokens.radiusControl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: OniTokens.minTouchTarget,
          ),
          padding: const EdgeInsets.all(OniTokens.space12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            border: Border.all(
                color: selected ? tokens.primary : tokens.border),
          ),
          child: Row(
            children: [
              // Small, static preview of the SAME approved skin in this
              // mode (D-154 §14.17): background, card, primary action,
              // normal text.
              Container(
                width: 84,
                height: 56,
                decoration: BoxDecoration(
                  color: previewTokens.background,
                  borderRadius:
                      BorderRadius.circular(OniTokens.radiusControl),
                  border: Border.all(color: tokens.border),
                ),
                padding: const EdgeInsets.all(6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: previewTokens.surface,
                          borderRadius: BorderRadius.circular(
                              OniTokens.radiusControl),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 28,
                              height: 10,
                              decoration: BoxDecoration(
                                color: previewTokens.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: previewTokens.textPrimary
                                    .withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OniTokens.space12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight:
                        selected ? FontWeight.w700 : FontWeight.w400,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              // Non-color selection indicator + text.
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: selected ? tokens.primary : tokens.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
