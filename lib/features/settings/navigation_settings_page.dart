// Navigation slot and Home customization — D-154 approved controls
// (settings §14.16, §6; dashboard-and-navigation §4.2).
//
// Two titled sections: bottom navigation (three fixed destinations, the
// configurable fourth slot and More, with a live preview; selecting uses
// the approved destination catalog; a destination without a real route is
// not selectable) and Home cards/shortcuts (the approved enable/disable
// list; financial cards keep their approved data definitions and are not
// reorderable in this build — §11.1 keeps their order fixed pending owner
// review).
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'settings_service.dart' show SettingKeys;

class NavigationSettingsPage extends StatefulWidget {
  const NavigationSettingsPage({
    super.key,
    this.showAsSlotPicker = false,
    this.onDestinationChanged,
  });

  /// Rendered as the shell's unset-fourth-slot page: a compact picker that
  /// returns to the shell once a destination is chosen.
  final bool showAsSlotPicker;
  final VoidCallback? onDestinationChanged;

  @override
  State<NavigationSettingsPage> createState() =>
      _NavigationSettingsPageState();
}

class _NavigationSettingsPageState extends State<NavigationSettingsPage> {
  String? _fourthDestination;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final settings = AppScope.of(context).settings;
    if (settings == null) return;
    final stored = await settings.read(SettingKeys.navFourthDestination);
    if (!mounted) return;
    setState(() => _fourthDestination = stored);
  }

  Future<void> _selectFourth(String? value) async {
    final services = AppScope.of(context);
    final settings = services.settings;
    if (settings == null) return;
    try {
      await settings.write(SettingKeys.navFourthDestination, value ?? '');
      services.notifyChanged();
      await _load();
      widget.onDestinationChanged?.call();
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
    final showPreview = !widget.showAsSlotPicker;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.navigationPageTitle,
            style: TextStyle(color: tokens.textPrimary, fontSize: 18)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(OniTokens.pageGutter),
          children: [
            Text(l10n.navSectionBottomNav,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary)),
            const SizedBox(height: OniTokens.space8),
            if (showPreview) ...[
              _BottomNavPreview(
                tokens: tokens,
                l10n: l10n,
                fourthStoredValue: _fourthDestination,
              ),
              const SizedBox(height: OniTokens.space12),
            ],
            _DestinationCatalog(
              tokens: tokens,
              l10n: l10n,
              selected: _fourthDestination,
              onSelect: _selectFourth,
            ),
            if (showPreview) ...[
              const SizedBox(height: OniTokens.space16),
              Text(l10n.homeCustomizationSection,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary)),
              const SizedBox(height: OniTokens.space8),
              _GreetingToggle(tokens: tokens, l10n: l10n),
              const SizedBox(height: OniTokens.space12),
              _ShortcutCatalog(tokens: tokens, l10n: l10n),
            ],
          ],
        ),
      ),
    );
  }
}

/// Live preview of the bottom bar: the selected fourth destination is
/// removed from More inside the preview as well (§14.16).
class _BottomNavPreview extends StatelessWidget {
  const _BottomNavPreview({
    required this.tokens,
    required this.l10n,
    required this.fourthStoredValue,
  });

  final OniTokens tokens;
  final AppLocalizations l10n;
  final String? fourthStoredValue;

  String _label(String? stored) {
    final destination = fourthSlotByStoredValue(stored);
    if (destination == null) return l10n.navFourthUnset;
    return switch (destination.routeId) {
      RouteIds.assistant => l10n.assistantCardTitle,
      RouteIds.settings => l10n.moreRowSettings,
      RouteIds.about => l10n.moreRowAbout,
      _ => l10n.navFourthUnset,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.navPreviewLabel,
              style: TextStyle(
                  fontSize: 11, color: tokens.textSecondary)),
          const SizedBox(height: OniTokens.space8),
          Container(
            padding:
                const EdgeInsets.symmetric(vertical: OniTokens.space8),
            decoration: BoxDecoration(
              color: tokens.surfaceSecondary,
              borderRadius:
                  BorderRadius.circular(OniTokens.radiusControl),
            ),
            child: Row(
              children: [
                _previewSlot(l10n.navHome, Icons.home_outlined),
                _previewSlot(l10n.navSales, Icons.receipt_long_outlined),
                _previewSlot(l10n.navProducts, Icons.inventory_2_outlined),
                _previewSlot(
                    _label(fourthStoredValue), Icons.star_border_outlined),
                _previewSlot(l10n.navMore, Icons.grid_view_outlined),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewSlot(String label, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: tokens.textSecondary),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// The approved destination catalog = enterable More destinations only
/// (assistant, settings, about). No unavailable destination is selectable
/// and no fifth slot exists (§14.16).
class _DestinationCatalog extends StatelessWidget {
  const _DestinationCatalog({
    required this.tokens,
    required this.l10n,
    required this.selected,
    required this.onSelect,
  });

  final OniTokens tokens;
  final AppLocalizations l10n;
  final String? selected;
  final ValueChanged<String?> onSelect;

  String _label(ShellDestination destination) {
    return switch (destination.routeId) {
      RouteIds.assistant => l10n.assistantCardTitle,
      RouteIds.settings => l10n.moreRowSettings,
      RouteIds.about => l10n.moreRowAbout,
      _ => l10n.navFourthUnset,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.fourthSlotSettingLabel,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary)),
          const SizedBox(height: OniTokens.space4),
          // The tiles paint on THIS Material (a decorated Container alone
          // would hide ListTile ink/backgrounds and break its tap ink).
          //
          // The group is RadioGroup<String> with '' as the explicit unset
          // sentinel — RadioListTile<String> must find a RadioGroup<String>
          // ancestor (a String? group would not match and taps would be
          // silently ignored).
          Material(
            type: MaterialType.transparency,
            child: RadioGroup<String>(
              groupValue:
                  (selected == null || selected!.isEmpty) ? '' : selected,
              onChanged: (v) => onSelect(v),
              child: Column(
                children: [
                  // «تنظیم نشده» keeps the slot honest until the user
                  // chooses.
                  SizedBox(
                    height: OniTokens.minTouchTarget,
                    child: RadioListTile<String>(
                      value: '',
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.fourthSlotUnsetValue,
                          style: TextStyle(
                              fontSize: 13, color: tokens.textPrimary)),
                      controlAffinity: ListTileControlAffinity.trailing,
                    ),
                  ),
                  for (final destination in fourthSlotCatalog)
                    SizedBox(
                      height: OniTokens.minTouchTarget,
                      child: RadioListTile<String>(
                        value: destination.id,
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_label(destination),
                            style: TextStyle(
                                fontSize: 13, color: tokens.textPrimary)),
                        controlAffinity: ListTileControlAffinity.trailing,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GreetingToggle extends StatefulWidget {
  const _GreetingToggle({required this.tokens, required this.l10n});

  final OniTokens tokens;
  final AppLocalizations l10n;

  @override
  State<_GreetingToggle> createState() => _GreetingToggleState();
}

class _GreetingToggleState extends State<_GreetingToggle> {
  bool? _value;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final settings = AppScope.of(context).settings;
    if (settings == null) return;
    final stored = await settings.read(SettingKeys.greetingEnabled);
    if (!mounted) return;
    setState(() => _value = stored != '0');
  }

  @override
  Widget build(BuildContext context) {
    if (_value == null) return const SizedBox.shrink();
    return _SwitchRow(
      tokens: widget.tokens,
      label: widget.l10n.greetingToggleLabel,
      value: _value!,
      onChanged: (v) async {
        setState(() => _value = v);
        final services = AppScope.of(context);
        await services.settings
            ?.write(SettingKeys.greetingEnabled, v ? '1' : '0');
        services.notifyChanged();
      },
    );
  }
}

/// Approved shortcut catalog (design §13 / home §11.2). In this build none
/// of the four approved shortcuts has a real route, so each row shows its
/// disabled state WITH the explicit reason (settings §6 permits listing
/// unavailable options with their reason); no fake switch is offered.
class _ShortcutCatalog extends StatelessWidget {
  const _ShortcutCatalog({required this.tokens, required this.l10n});

  final OniTokens tokens;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final shortcuts = [
      (l10n.shortcutNewSale, Icons.point_of_sale_outlined),
      (l10n.shortcutAddProduct, Icons.add_box_outlined),
      (l10n.shortcutReceive, Icons.call_received_outlined),
      (l10n.shortcutScan, Icons.qr_code_scanner_outlined),
    ];
    return Container(
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.shortcutsCatalogLabel,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary)),
          const SizedBox(height: OniTokens.space4),
          for (final (label, icon) in shortcuts)
            Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: OniTokens.space4),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: tokens.textSecondary),
                  const SizedBox(width: OniTokens.space8),
                  Expanded(
                    child: Text(label,
                        style: TextStyle(
                            fontSize: 13, color: tokens.textSecondary)),
                  ),
                  Icon(Icons.block_outlined,
                      size: 16, color: tokens.textSecondary),
                  const SizedBox(width: OniTokens.space4),
                  Flexible(
                    child: Text(
                      l10n.shortcutUnavailableReason,
                      style: TextStyle(
                          fontSize: 10,
                          color: tokens.textSecondary,
                          height: 1.5),
                      textAlign: TextAlign.end,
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

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.tokens,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final OniTokens tokens;
  final String label;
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
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary)),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
