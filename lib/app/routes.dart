// Route ids and the shell destination catalog.
//
// The fourth-slot catalog (settings §14.16 / dashboard-and-navigation §4.2)
// contains ONLY destinations that are real, enterable pages in the current
// build; the More list shows the same rule (more-menu §7: a destination
// without a usable route is never presented as active). Sales and Products
// are fixed approved slots whose owning modules are later Stage 1 modules
// in this build — they resolve to the explicit module-unavailable state,
// never to a fabricated screen.
library;

abstract final class RouteIds {
  // Shell destinations.
  static const home = 'home';
  static const sales = 'sales';
  static const products = 'products';
  static const more = 'more';

  // Real pushed pages available in this build.
  static const assistant = 'assistant';
  static const settings = 'settings';
  static const about = 'about';

  // Settings group pages (approved controls only).
  static const settingsRegional = 'settings.regional';
  static const settingsModules = 'settings.modules';
  static const settingsNavigation = 'settings.navigation';
  static const settingsAppearance = 'settings.appearance';
  static const settingsNotifications = 'settings.notifications';

  // Fixed-slot pages whose owning module ships later (explicit
  // unavailable state — never fake content).
  static const salesUnavailable = 'sales.unavailable';
  static const productsUnavailable = 'products.unavailable';

  // Onboarding / launch pages.
  static const intro = 'intro';
  static const demoChoice = 'demo.choice';
  static const demoStoreType = 'demo.storeType';
  static const setupWizard = 'setup.wizard';

  // Replay route (About → replay intro) — replay never resets setup state.
  static const introReplay = 'intro.replay';
}

/// A shell destination with its display title key identity.
class ShellDestination {
  const ShellDestination({
    required this.id,
    required this.routeId,
  });

  /// Stable id (used as the stored nav.fourth_destination value).
  final String id;
  final String routeId;
}

/// Destinations eligible for the configurable fourth slot: exactly the
/// enterable More destinations of this build (dashboard-and-navigation
/// §4.2: "هر مقصد صفحه‌ای/ماژولی که در صفحه بیشتر به‌عنوان گزینه قابل ورود
/// ارائه شده است"). Sales/Products/More are fixed and never listed.
const List<ShellDestination> fourthSlotCatalog = [
  ShellDestination(id: 'assistant', routeId: RouteIds.assistant),
  ShellDestination(id: 'settings', routeId: RouteIds.settings),
  ShellDestination(id: 'about', routeId: RouteIds.about),
];

ShellDestination? fourthSlotByStoredValue(String? stored) {
  if (stored == null || stored.isEmpty) return null;
  for (final destination in fourthSlotCatalog) {
    if (destination.id == stored) return destination;
  }
  return null;
}
