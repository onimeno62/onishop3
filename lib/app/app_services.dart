// Application service locator for the Module 2 shell.
//
// Holds the opened database facade and the shell services created on top
// of it. No service locator magic: an [AppScope] InheritedWidget passes
// the instance down the tree, and tests build their own scope with an
// in-memory database.
import 'package:flutter/material.dart';

import '../core/database/app_database.dart';
import '../core/database/db_access.dart';
import '../features/assistant/assistant_contract.dart';
import '../features/assistant/assistant_registry.dart';
import '../features/onboarding/onboarding_persistence.dart';
import '../features/settings/module_catalog_service.dart';
import '../features/settings/settings_service.dart';
import '../features/shared/money_display.dart';
import 'theme/theme_controller.dart';

/// Bundle of everything the shell needs, created once after the database
/// opens. [settings]/[modules] are available only after a store exists
/// (bootstrap finished); onboarding pages run without them.
class AppServices {
  AppServices({
    required this.database,
    required this.onboarding,
    required this.assistantEngine,
    required this.theme,
    this.settings,
    this.modules,
    this.storeName,
  });

  final AppDatabase database;
  final OnboardingPersistence onboarding;
  final AssistantEngine assistantEngine;
  final ThemeController theme;

  /// Null until the store exists (first run not finished yet).
  final SettingsService? settings;

  /// Null until the store exists (first run not finished yet).
  final ModuleCatalogService? modules;

  final String? storeName;

  /// Bumped whenever shell-visible state (settings, onboarding progress)
  /// changes; keeps rebuilds explicit without streams or extra packages.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  DisplaySettings get display => _display ?? DisplaySettings.defaults();
  DisplaySettings? _display;

  set display(DisplaySettings value) => _display = value;

  void notifyChanged() => revision.value++;

  /// Refreshes the display snapshot and then bumps the revision — used
  /// after settings writes so dependents rebuild with fresh values.
  Future<void> notifyChangedAsync() async {
    await refreshDisplay();
    notifyChanged();
  }

  /// Detects the bootstrapped store (bootstrap writes app_metadata
  /// store_id) and wires the post-bootstrap services. Returns null when
  /// the first run is not finished yet.
  static Future<AppServices?> resolveForStore({
    required AppDatabase database,
    required ThemeController theme,
  }) async {
    final storeId = await database.queryOne(
        'SELECT value FROM app_metadata WHERE key = ?',
        ['store_id']).then((row) => row?['value'] as String?);
    if (storeId == null) return null;
    final storeRow = await database
        .queryOne('SELECT name FROM stores WHERE id = ?', [storeId]);
    final settings = SettingsService(database, storeId);
    final services = AppServices(
      database: database,
      onboarding: OnboardingPersistence(database),
      assistantEngine: buildAssistantEngine(),
      theme: theme,
      settings: settings,
      modules: ModuleCatalogService(database, storeId),
      storeName: storeRow?['name'] as String?,
    );
    await settings.ensureDefaults();
    // Bind the single appearance-mode controller to the persisted setting
    // (loads the stored Light/Dark/System mode once).
    await theme.bind(settings);
    services.display = await DisplaySettings.load(settings);
    return services;
  }

  /// Re-reads the display snapshot after a settings change.
  Future<void> refreshDisplay() async {
    final settings = this.settings;
    if (settings == null) return;
    display = await DisplaySettings.load(settings);
  }

  Future<void> close() => database.close();
}

/// Regional display snapshot (settings §4 / D-154 approved controls).
/// Display preferences never rewrite stored dates or amounts.
class DisplaySettings {
  const DisplaySettings({
    required this.moneyUnit,
    required this.digitStyle,
    required this.thousandsSeparatorEnabled,
    required this.threeZeroHelperEnabled,
  });

  final MoneyDisplayUnit moneyUnit;
  final DigitStyle digitStyle;
  final bool thousandsSeparatorEnabled;
  final bool threeZeroHelperEnabled;

  static DisplaySettings defaults() => const DisplaySettings(
        moneyUnit: MoneyDisplayUnit.toman,
        digitStyle: DigitStyle.persian,
        thousandsSeparatorEnabled: true,
        threeZeroHelperEnabled: false,
      );

  static Future<DisplaySettings> load(SettingsService settings) async {
    final unit = await settings.read(SettingKeys.currencyUnit);
    final digits = await settings.read(SettingKeys.digitStyle);
    final separator = await settings.read(SettingKeys.thousandSeparator);
    final threeZero = await settings.read(SettingKeys.threeZeroHelper);
    return DisplaySettings(
      moneyUnit:
          unit == 'RIAL' ? MoneyDisplayUnit.rial : MoneyDisplayUnit.toman,
      digitStyle: digits == 'latin' ? DigitStyle.latin : DigitStyle.persian,
      thousandsSeparatorEnabled: separator != 'off',
      threeZeroHelperEnabled: threeZero == 'on',
    );
  }
}

/// Inherited access to the service bundle; rebuilds dependents when the
/// revision notifier changes.
class AppScope extends InheritedNotifier<ValueNotifier<int>> {
  AppScope({
    super.key,
    required this.services,
    required super.child,
  }) : super(notifier: services.revision);

  final AppServices services;

  static AppServices of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.services;
}
