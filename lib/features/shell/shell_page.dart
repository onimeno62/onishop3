// App shell: fixed bottom navigation with the approved five slots
// (dashboard-and-navigation.md §4/§7, design §19).
//
// 1. Home — fixed        2. Sales — fixed        3. Products — fixed
// 4. user-configurable destination (from the approved catalog; unset
//    shows the honest «انتخاب مقصد» affordance that opens the navigation
//    settings)                              5. More — fixed
//
// Sales/Products own no real route in this build (their modules are later
// Stage 1 modules), so their slots resolve to the explicit
// module-unavailable state — never a fabricated screen or data.
import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../features/assistant/assistant_page.dart';
import '../../features/home/home_page.dart';
import '../../features/more/more_page.dart';
import '../../features/shared/module_unavailable_page.dart';
import '../../l10n/generated/app_localizations.dart';
import '../catalog/product_list_page.dart';
import '../onboarding/onboarding_controller.dart';
import '../settings/about_page.dart';
import '../settings/navigation_settings_page.dart';
import '../settings/settings_landing.dart';
import '../settings/settings_service.dart' show SettingKeys;

class ShellPage extends StatefulWidget {
  const ShellPage({super.key, required this.onboarding});

  final OnboardingController onboarding;

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _index = 0;
  String? _fourthDestination;
  bool _fourthLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFourth());
  }

  Future<void> _loadFourth() async {
    final settings = AppScope.of(context).settings;
    if (settings == null) {
      if (mounted) setState(() => _fourthLoaded = true);
      return;
    }
    final stored = await settings.read(SettingKeys.navFourthDestination);
    if (!mounted) return;
    setState(() {
      _fourthDestination = stored;
      _fourthLoaded = true;
    });
  }

  void _refreshFourth() => _loadFourth();

  int get _fourthIndex =>
      3; // slots: 0 home, 1 sales, 2 products, 3 fourth, 4 more

  Widget _pageForDestination(ShellDestination? destination) {
    if (destination == null) {
      return NavigationSettingsPage(
        showAsSlotPicker: true,
        onDestinationChanged: _refreshFourth,
      );
    }
    return switch (destination.routeId) {
      RouteIds.assistant => AssistantPage(insideShellTab: true),
      RouteIds.settings => const SettingsLanding(),
      RouteIds.about => const AboutPage(),
      _ => const ModuleUnavailablePage(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    if (!_fourthLoaded) {
      return Scaffold(
        backgroundColor: tokens.background,
        body: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final destination = fourthSlotByStoredValue(_fourthDestination);
    final fourthLabel = destination == null
        ? l10n.navFourthUnset
        : _destinationLabel(context, destination.routeId);

    final pages = <Widget>[
      HomePage(onboarding: widget.onboarding),
      const ModuleUnavailablePage(),
      const ProductListPage(),
      _pageForDestination(destination),
      MorePage(
        fourthDestinationStoredValue: _fourthDestination,
        onFourthChanged: _refreshFourth,
      ),
    ];

    return Scaffold(
      backgroundColor: tokens.background,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border(top: BorderSide(color: tokens.border)),
          ),
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _NavSlot(
                  tokens: tokens,
                  label: l10n.navHome,
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home,
                  selected: _index == 0,
                  onTap: () => setState(() => _index = 0),
                ),
                _NavSlot(
                  tokens: tokens,
                  label: l10n.navSales,
                  icon: Icons.receipt_long_outlined,
                  selectedIcon: Icons.receipt_long,
                  selected: _index == 1,
                  onTap: () => setState(() => _index = 1),
                ),
                _NavSlot(
                  tokens: tokens,
                  label: l10n.navProducts,
                  icon: Icons.inventory_2_outlined,
                  selectedIcon: Icons.inventory_2,
                  selected: _index == 2,
                  onTap: () => setState(() => _index = 2),
                ),
                _NavSlot(
                  tokens: tokens,
                  label: fourthLabel,
                  icon: _fourthIcon(destination,
                      fallback: Icons.star_border_outlined),
                  selectedIcon: _fourthIcon(destination, fallback: Icons.star),
                  selected: _index == _fourthIndex,
                  onTap: () => setState(() => _index = _fourthIndex),
                ),
                _NavSlot(
                  tokens: tokens,
                  label: l10n.navMore,
                  icon: Icons.grid_view_outlined,
                  selectedIcon: Icons.grid_view,
                  selected: _index == 4,
                  onTap: () => setState(() => _index = 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _fourthIcon(ShellDestination? destination,
      {required IconData fallback}) {
    if (destination == null) return fallback;
    return switch (destination.routeId) {
      RouteIds.assistant => Icons.auto_awesome_outlined,
      RouteIds.settings => Icons.settings_outlined,
      RouteIds.about => Icons.info_outline,
      _ => fallback,
    };
  }

  String _destinationLabel(BuildContext context, String routeId) {
    final l10n = AppLocalizations.of(context)!;
    return switch (routeId) {
      RouteIds.assistant => l10n.assistantCardTitle,
      RouteIds.settings => l10n.moreRowSettings,
      RouteIds.about => l10n.moreRowAbout,
      _ => l10n.navFourthUnset,
    };
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.tokens,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final OniTokens tokens;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Labels are always visible (dashboard-and-navigation §7); selection
    // uses primary color + weight (non-color indicator), and the whole
    // slot is a ≥48dp target.
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: OniTokens.minTouchTarget,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? selectedIcon : icon,
                size: 22,
                color: selected ? tokens.primary : tokens.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.2,
                  color: selected ? tokens.primary : tokens.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
