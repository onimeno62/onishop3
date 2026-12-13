// More — grouped destinations (more-menu-stage1.md §§9–10, D-150/D-152).
//
// Approved Stage 1 destination rows appear ONLY when a real, enterable
// route exists in the current build (§7: «وابستگی ناقص/غیرقابل استفاده» →
// the row is not shown; no decorative dead rows). In this build the
// enterable destinations are: Smart Assistant, Settings and About. The
// configurable fourth-slot destination is REMOVED from the list (never
// duplicated). Reports/People/Purchasing/Cheques/Warehouses/Backup/
// Peripherals/expense rows have no route yet and are absent — their group
// headings disappear with them (group titles are never destinations).
// There is deliberately NO local search field in Stage 1 (D-150/C-7).
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../assistant/assistant_page.dart';
import '../settings/about_page.dart';
import '../settings/settings_landing.dart';

class MorePage extends StatelessWidget {
  const MorePage({
    super.key,
    required this.fourthDestinationStoredValue,
    required this.onFourthChanged,
  });

  /// Stored nav.fourth_destination value; the matching destination row is
  /// omitted from More to avoid duplicate entries (§1/§9).
  final String? fourthDestinationStoredValue;
  final VoidCallback onFourthChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final fourth = fourthSlotByStoredValue(fourthDestinationStoredValue);

    final assistantSelected = fourth?.routeId == RouteIds.assistant;
    final settingsSelected = fourth?.routeId == RouteIds.settings;
    final aboutSelected = fourth?.routeId == RouteIds.about;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            OniTokens.pageGutter,
            OniTokens.space16,
            OniTokens.pageGutter,
            OniTokens.space24,
          ),
          children: [
            Text(
              l10n.moreTitle,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: OniTokens.space16),
            // دستیار هوشمند group (approved row; omitted when selected in
            // the fourth slot).
            if (!assistantSelected)
              _Group(
                title: l10n.moreGroupAssistant,
                children: [
                  _DestinationRow(
                    tokens: tokens,
                    icon: Icons.auto_awesome_outlined,
                    title: l10n.moreRowAssistant,
                    subtitle: l10n.moreRowAssistantSubtitle,
                    onTap: () => _push(context, AssistantPage()),
                  ),
                ],
              ),
            // تنظیمات group.
            if (!settingsSelected)
              _Group(
                title: l10n.moreGroupSettings,
                children: [
                  _DestinationRow(
                    tokens: tokens,
                    icon: Icons.settings_outlined,
                    title: l10n.moreRowSettings,
                    subtitle: l10n.moreRowSettingsSubtitle,
                    onTap: () => _push(context, const SettingsLanding()),
                  ),
                ],
              ),
            // راهنما و پشتیبانی group — Stage 1 scope is exactly
            // «درباره برنامه» + intro replay (D-150 C-8); both live on the
            // About page.
            if (!aboutSelected)
              _Group(
                title: l10n.moreGroupHelp,
                children: [
                  _DestinationRow(
                    tokens: tokens,
                    icon: Icons.info_outline,
                    title: l10n.moreRowAbout,
                    subtitle: l10n.moreRowAboutSubtitle,
                    onTap: () => _push(context, const AboutPage()),
                  ),
                ],
              ),
            // Groups with no enterable destination in this build (reports,
            // store management, tools) are omitted entirely per §7 — no
            // empty group headings are drawn.
          ],
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page))
        .then((_) => onFourthChanged());
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: OniTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: OniTokens.space8),
          ...children,
        ],
      ),
    );
  }
}

class _DestinationRow extends StatelessWidget {
  const _DestinationRow({
    required this.tokens,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final OniTokens tokens;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The whole row is ONE hit target ≥48dp (§10 row contract); the RTL
    // trailing arrow is directional and mirrors automatically.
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
          padding: const EdgeInsets.symmetric(
            horizontal: OniTokens.space12,
            vertical: OniTokens.space8,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: tokens.textPrimary),
              const SizedBox(width: OniTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: tokens.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OniTokens.space8),
              Icon(Icons.chevron_left,
                  size: 20, color: tokens.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
