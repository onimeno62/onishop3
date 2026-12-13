// Regional display settings — D-154 approved controls (settings §14.14,
// §4; D-011/D-103/D-056/D-106).
//
// Approved order: currency display, language, calendar, digits, number
// separators, optional three-zero entry helper. Full-width labeled rows,
// current value visible, single-select via a dialog list where the
// selected value has a check + text. Toman/Rial carries the approved
// integer-Rial storage note; calendar carries the no-rewrite note.
// Changes persist immediately (§4) and never rewrite stored amounts or
// document dates.
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'settings_service.dart' show SettingKeys;

class RegionalSettingsPage extends StatefulWidget {
  const RegionalSettingsPage({super.key});

  @override
  State<RegionalSettingsPage> createState() => _RegionalSettingsPageState();
}

class _RegionalSettingsPageState extends State<RegionalSettingsPage> {
  String? _currencyUnit;
  String? _digitStyle;
  String? _calendar;
  bool? _thousandSeparator;
  bool? _threeZeroHelper;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final settings = AppScope.of(context).settings;
    if (settings == null) return;
    final values = await settings.readAll();
    if (!mounted) return;
    setState(() {
      _currencyUnit = values[SettingKeys.currencyUnit] ?? 'TOMAN';
      _digitStyle = values[SettingKeys.digitStyle] ?? 'persian';
      _calendar = values[SettingKeys.calendarDisplay] ?? 'jalali';
      _thousandSeparator = values[SettingKeys.thousandSeparator] != 'off';
      _threeZeroHelper = values[SettingKeys.threeZeroHelper] == 'on';
    });
  }

  Future<void> _write(String key, String value) async {
    final services = AppScope.of(context);
    final settings = services.settings;
    if (settings == null) return;
    try {
      await settings.write(key, value);
      await services.refreshDisplay();
      services.notifyChanged();
    } catch (_) {
      // Save failure keeps the previous valid setting (§10).
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(AppLocalizations.of(context)!.settingsSaveFailed)),
        );
      }
      await _load();
    }
  }

  Future<void> _pickSingleSelect(
    BuildContext context, {
    required String title,
    required List<(String label, String value)> options,
    required String selected,
    required ValueChanged<String> onSelect,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final picked = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(title),
        children: [
          RadioGroup<String>(
            groupValue: selected,
            onChanged: (v) => Navigator.of(dialogContext).pop(v),
            child: Column(
              children: [
                for (final (label, value) in options)
                  RadioListTile<String>(
                    value: value,
                    title: Row(
                      children: [
                        Text(label),
                        if (value == selected) ...[
                          const SizedBox(width: 8),
                          // Non-color selection indicator + text
                          // (D-154 §14.14).
                          Icon(Icons.check,
                              size: 16, color: tokens.primary),
                          Text(
                            l10n.selectedIndicator,
                            style: TextStyle(
                                fontSize: 11,
                                color: tokens.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (picked != null && picked != selected) onSelect(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    if (_currencyUnit == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final currencyLabel =
        _currencyUnit == 'RIAL' ? l10n.currencyRial : l10n.currencyToman;
    final digitLabel =
        _digitStyle == 'latin' ? l10n.digitsLatin : l10n.digitsPersian;
    final calendarLabel = _calendar == 'gregorian'
        ? l10n.calendarGregorian
        : l10n.calendarJalali;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.regionalPageTitle,
            style: TextStyle(color: tokens.textPrimary, fontSize: 18)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(OniTokens.pageGutter),
          children: [
            _PrefRow(
              tokens: tokens,
              icon: Icons.payments_outlined,
              label: l10n.currencyLabel,
              value: currencyLabel,
              note: l10n.noteStorageRial,
              onTap: () => _pickSingleSelect(
                context,
                title: l10n.currencyLabel,
                options: [
                  (l10n.currencyToman, 'TOMAN'),
                  (l10n.currencyRial, 'RIAL'),
                ],
                selected: _currencyUnit!,
                onSelect: (v) {
                  setState(() => _currencyUnit = v);
                  _write(SettingKeys.currencyUnit, v);
                },
              ),
            ),
            const SizedBox(height: OniTokens.space8),
            _PrefRow(
              tokens: tokens,
              icon: Icons.translate_outlined,
              label: l10n.languageLabel,
              value: l10n.languagePersian,
              note: l10n.languageEnglishDisabledReason,
              onTap: () => _pickSingleSelect(
                context,
                title: l10n.languageLabel,
                options: [
                  (l10n.languagePersian, 'fa'),
                  (l10n.languageEnglish, 'en'),
                ],
                selected: 'fa',
                // English is unavailable in this build: choosing it keeps
                // Persian (disabled-with-reason, never a fake switch).
                onSelect: (_) {},
              ),
            ),
            const SizedBox(height: OniTokens.space8),
            _PrefRow(
              tokens: tokens,
              icon: Icons.calendar_month_outlined,
              label: l10n.calendarLabel,
              value: calendarLabel,
              note: l10n.noteCalendarNoRewrite,
              onTap: () => _pickSingleSelect(
                context,
                title: l10n.calendarLabel,
                options: [
                  (l10n.calendarJalali, 'jalali'),
                  (l10n.calendarGregorian, 'gregorian'),
                ],
                selected: _calendar!,
                onSelect: (v) {
                  setState(() => _calendar = v);
                  _write(SettingKeys.calendarDisplay, v);
                },
              ),
            ),
            const SizedBox(height: OniTokens.space8),
            _PrefRow(
              tokens: tokens,
              icon: Icons.pin_outlined,
              label: l10n.digitsLabel,
              value: digitLabel,
              onTap: () => _pickSingleSelect(
                context,
                title: l10n.digitsLabel,
                options: [
                  (l10n.digitsPersian, 'persian'),
                  (l10n.digitsLatin, 'latin'),
                ],
                selected: _digitStyle!,
                onSelect: (v) {
                  setState(() => _digitStyle = v);
                  _write(SettingKeys.digitStyle, v);
                },
              ),
            ),
            const SizedBox(height: OniTokens.space8),
            _SwitchRow(
              tokens: tokens,
              icon: Icons.format_list_numbered_outlined,
              label: l10n.thousandSeparatorLabel,
              value: _thousandSeparator!,
              onChanged: (v) {
                setState(() => _thousandSeparator = v);
                _write(SettingKeys.thousandSeparator, v ? 'on' : 'off');
              },
            ),
            const SizedBox(height: OniTokens.space8),
            _SwitchRow(
              tokens: tokens,
              icon: Icons.exposure_plus_2_outlined,
              label: l10n.threeZeroHelperLabel,
              value: _threeZeroHelper!,
              note: l10n.threeZeroHelperPreview('۲۵٬۰۰۰'),
              onChanged: (v) {
                setState(() => _threeZeroHelper = v);
                _write(SettingKeys.threeZeroHelper, v ? 'on' : 'off');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PrefRow extends StatelessWidget {
  const _PrefRow({
    required this.tokens,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.note,
  });

  final OniTokens tokens;
  final IconData icon;
  final String label;
  final String value;
  final String? note;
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
            border: Border.all(color: tokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: tokens.textPrimary),
                  const SizedBox(width: OniTokens.space12),
                  Expanded(
                    child: Text(label,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary)),
                  ),
                  Text(value,
                      style: TextStyle(
                          fontSize: 12, color: tokens.textSecondary)),
                  const SizedBox(width: OniTokens.space4),
                  Icon(Icons.chevron_left,
                      size: 18, color: tokens.textSecondary),
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: OniTokens.space4),
                Text(note!,
                    style: TextStyle(
                        fontSize: 11,
                        color: tokens.textSecondary,
                        height: 1.6)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.tokens,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.note,
  });

  final OniTokens tokens;
  final IconData icon;
  final String label;
  final bool value;
  final String? note;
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
          Icon(icon, size: 20, color: tokens.textPrimary),
          const SizedBox(width: OniTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary)),
                if (note != null)
                  Text(note!,
                      style: TextStyle(
                          fontSize: 11,
                          color: tokens.textSecondary,
                          height: 1.6)),
              ],
            ),
          ),
          // Switch position + text is never the only cue (D-154 §14.15).
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
