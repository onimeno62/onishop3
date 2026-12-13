// Settings landing: grouped list + LOCAL settings search (C-13/D-150,
// settings §§2/11/14.18, product design §20).
//
// Only groups whose detail page contains APPROVED, implemented controls
// appear (§2: a group that is not usable in the current version is not
// shown). The Visual-Draft status of the landing/group index is a
// documentation status — this implementation keeps the approved structure
// and does not claim visual approval anywhere.
//
// Search covers ONLY Settings groups and their approved controls (not
// global search, not documents/products); Arabic letter forms normalize
// to Persian so searches match (persian-ui.md).
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../app/theme/oni_tokens.dart';
import '../../features/shared/digit_utils.dart';
import '../../l10n/generated/app_localizations.dart';
import 'about_page.dart';
import 'appearance_settings_page.dart';
import 'module_settings_page.dart';
import 'navigation_settings_page.dart';
import 'notifications_settings_page.dart';
import 'regional_settings_page.dart';

class _SettingsGroup {
  const _SettingsGroup({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.pageBuilder,
    required this.controlKeywords,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final WidgetBuilder pageBuilder;

  /// Approved control titles inside this group, used only by the local
  /// settings search.
  final List<String> controlKeywords;

  bool matches(String normalizedQuery, String Function(String) norm) {
    final normalizedTitle = norm(title);
    final normalizedSubtitle = norm(subtitle);
    if (normalizedTitle.contains(normalizedQuery) ||
        normalizedSubtitle.contains(normalizedQuery)) {
      return true;
    }
    return controlKeywords.any((k) => norm(k).contains(normalizedQuery));
  }
}

class SettingsLanding extends StatefulWidget {
  const SettingsLanding({super.key, this.embedded = false});

  /// When rendered as a shell fourth-slot tab there is no AppBar back.
  final bool embedded;

  @override
  State<SettingsLanding> createState() => _SettingsLandingState();
}

class _SettingsLandingState extends State<SettingsLanding> {
  String _query = '';

  List<_SettingsGroup> _groups(AppLocalizations l10n) => [
        _SettingsGroup(
          id: RouteIds.settingsRegional,
          title: l10n.groupRegional,
          subtitle: l10n.groupRegionalSubtitle,
          icon: Icons.language_outlined,
          pageBuilder: (_) => const RegionalSettingsPage(),
          controlKeywords: [
            l10n.currencyLabel,
            l10n.languageLabel,
            l10n.calendarLabel,
            l10n.digitsLabel,
            l10n.thousandSeparatorLabel,
            l10n.threeZeroHelperLabel,
          ],
        ),
        _SettingsGroup(
          id: RouteIds.settingsModules,
          title: l10n.groupModules,
          subtitle: l10n.groupModulesSubtitle,
          icon: Icons.extension_outlined,
          pageBuilder: (_) => const ModuleSettingsPage(),
          controlKeywords: [
            l10n.moduleChequesTitle,
            l10n.moduleInstallmentsTitle
          ],
        ),
        _SettingsGroup(
          id: RouteIds.settingsNavigation,
          title: l10n.groupNavigation,
          subtitle: l10n.groupNavigationSubtitle,
          icon: Icons.navigation_outlined,
          pageBuilder: (_) => const NavigationSettingsPage(),
          controlKeywords: [
            l10n.fourthSlotSettingLabel,
            l10n.greetingToggleLabel,
            l10n.shortcutsCatalogLabel,
          ],
        ),
        _SettingsGroup(
          id: RouteIds.settingsAppearance,
          title: l10n.groupAppearance,
          subtitle: l10n.groupAppearanceSubtitle,
          icon: Icons.dark_mode_outlined,
          pageBuilder: (_) => const AppearanceSettingsPage(),
          controlKeywords: [
            l10n.appearanceModeLight,
            l10n.appearanceModeDark,
            l10n.appearanceModeSystem,
          ],
        ),
        _SettingsGroup(
          id: RouteIds.settingsNotifications,
          title: l10n.groupNotifications,
          subtitle: l10n.groupNotificationsSubtitle,
          icon: Icons.notifications_none_outlined,
          pageBuilder: (_) => const NotificationsSettingsPage(),
          controlKeywords: [
            l10n.assistantEnableLabel,
            l10n.categoryLowStock,
            l10n.categoryLowMovement,
            l10n.categoryDueCheque,
            l10n.categoryIncompleteOps,
            l10n.notificationsPrefLabel,
          ],
        ),
        _SettingsGroup(
          id: RouteIds.about,
          title: l10n.groupAbout,
          subtitle: l10n.groupAboutSubtitle,
          icon: Icons.info_outline,
          pageBuilder: (_) => const AboutPage(),
          controlKeywords: [l10n.aboutVersionLabel, l10n.aboutReplayIntro],
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final groups = _groups(l10n);
    final normalizedQuery = normalizeSearchKey(_query);
    final filtered = normalizedQuery.isEmpty
        ? groups
        : groups
            .where((g) => g.matches(normalizedQuery, normalizeSearchKey))
            .toList();

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: !widget.embedded,
        title: Text(l10n.settingsTitle,
            style: TextStyle(color: tokens.textPrimary, fontSize: 18)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: OniTokens.pageGutter),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, size: 20),
                  hintText: l10n.settingsSearchHint,
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(OniTokens.radiusControl),
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => _query = ''),
                        ),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            const SizedBox(height: OniTokens.space8),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off,
                              size: 32, color: tokens.textSecondary),
                          const SizedBox(height: OniTokens.space8),
                          Text(l10n.settingsSearchEmptyTitle,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textPrimary)),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: OniTokens.space32),
                            child: Text(
                              l10n.settingsSearchEmptyExplanation,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.textSecondary,
                                  height: 1.7),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _query = ''),
                            child: Text(l10n.settingsSearchReset),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        OniTokens.pageGutter,
                        OniTokens.space8,
                        OniTokens.pageGutter,
                        OniTokens.space24,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: OniTokens.space8),
                      itemBuilder: (context, index) {
                        final group = filtered[index];
                        return _GroupRow(
                          tokens: tokens,
                          icon: group.icon,
                          title: group.title,
                          subtitle: group.subtitle,
                          onTap: () => _openGroup(context, group),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openGroup(BuildContext context, _SettingsGroup group) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: group.pageBuilder))
        .then((_) => AppScope.of(context).notifyChanged());
  }
}

class _GroupRow extends StatelessWidget {
  const _GroupRow({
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
            vertical: OniTokens.space12,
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
                    Text(title,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary)),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 11,
                            color: tokens.textSecondary,
                            height: 1.5)),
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
