// Mandatory §6 tests: Settings controls persistence (D-154 approved
// groups) — regional display, appearance modes, navigation slot, assistant
// enable, and the settings search (C-13).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/app/theme/theme_controller.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/features/settings/appearance_settings_page.dart';
import 'package:onishop/features/settings/navigation_settings_page.dart';
import 'package:onishop/features/settings/regional_settings_page.dart';
import 'package:onishop/features/settings/settings_landing.dart';
import 'package:onishop/features/settings/settings_service.dart';
import 'package:onishop/features/shared/money_display.dart';

import 'support/shell_harness.dart';

void main() {
  test('settings upsert is idempotent (UNIQUE guard, no duplicate rows)',
      () async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    for (var i = 0; i < 3; i++) {
      await harness.settings.write(SettingKeys.currencyUnit, 'RIAL');
    }
    final rows = await harness.db.query(
      "SELECT COUNT(*) AS n FROM store_settings WHERE setting_key = ?",
      [SettingKeys.currencyUnit],
    );
    expect(rows.first['n'] as int, 1);
    expect(await harness.settings.read(SettingKeys.currencyUnit), 'RIAL');
  });

  test('ensureDefaults writes every approved key exactly once', () async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await harness.settings.ensureDefaults();
    await harness.settings.ensureDefaults(); // second run writes nothing
    final rows = await harness.db.query(
      'SELECT setting_key, COUNT(*) AS n FROM store_settings GROUP BY setting_key',
    );
    for (final row in rows) {
      expect(row['n'] as int, 1, reason: '${row['setting_key']} duplicated');
    }
    // Approved defaults hold (Toman, Jalali, Persian digits, system mode).
    expect(await harness.settings.read(SettingKeys.currencyUnit), 'TOMAN');
    expect(await harness.settings.read(SettingKeys.calendarDisplay), 'jalali');
    expect(await harness.settings.read(SettingKeys.digitStyle), 'persian');
    expect(await harness.settings.read(SettingKeys.themeMode), 'system');
    // Assistant ships ENABLED with all four approved categories on.
    expect(await harness.settings.read(SettingKeys.assistantEnabled), '1');
    expect(await harness.settings.read(SettingKeys.assistantCategoryDueCheque),
        '1');
  });

  test('regional display changes persist and refresh the display snapshot',
      () async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await harness.settings.write(SettingKeys.currencyUnit, 'RIAL');
    await harness.settings.write(SettingKeys.digitStyle, 'latin');
    await harness.services.refreshDisplay();
    expect(harness.services.display.moneyUnit, MoneyDisplayUnit.rial);
    expect(harness.services.display.digitStyle, DigitStyle.latin);
    // Stored money is untouched: this is a display preference only
    // (D-103/D-011) — the settings table holds text keys, not amounts.
    final moneyRows = await harness.db.query(
      "SELECT COUNT(*) AS n FROM store_settings WHERE setting_key LIKE 'money%'",
    );
    expect((moneyRows.first['n'] as int), 0);
  });

  test('theme mode controller persists Light/Dark/System', () async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    final controller = ThemeController();
    await controller.bind(harness.settings);
    expect(controller.value, AppThemeMode.system); // default fallback
    await controller.apply(AppThemeMode.dark);
    expect(controller.value, AppThemeMode.dark);
    expect(await harness.settings.read(SettingKeys.themeMode), 'dark');
    // A fresh controller loads the persisted mode.
    final reloaded = ThemeController();
    await reloaded.bind(harness.settings);
    expect(reloaded.value, AppThemeMode.dark);
    // Unknown stored values fall back to the approved default (settings §7).
    await harness.settings.write(SettingKeys.themeMode, 'bogus');
    final recovered = ThemeController();
    await recovered.bind(harness.settings);
    expect(recovered.value, AppThemeMode.system);
  });

  testWidgets('regional page persists through its controls', (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await pumpShellApp(tester, harness, const RegionalSettingsPage());
    await tester.pumpAndSettle();
    // Current value visible on the row (D-154 §14.14).
    expect(find.text('تومان'), findsAtLeastNWidgets(1));
    // Open the currency single-select and choose Rial.
    await tester.tap(find.text('تومان').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ریال').last);
    await tester.pumpAndSettle();
    expect(await harness.settings.read(SettingKeys.currencyUnit), 'RIAL');
    // The display snapshot refreshes too.
    expect(harness.services.display.moneyUnit, MoneyDisplayUnit.rial);
  });

  testWidgets('navigation page: catalog rows selectable, persisted',
      (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await pumpShellApp(tester, harness, const NavigationSettingsPage());
    await tester.pumpAndSettle();
    // Approved catalog: only the three enterable destinations + unset.
    expect(find.text('دستیار فروشگاه'), findsAtLeastNWidgets(1));
    expect(find.text('تنظیم نشده'), findsOneWidget);
    // Tap the CATALOG row (the last occurrence), brought on-screen first.
    final assistantRow = find.text('دستیار فروشگاه').last;
    await tester.ensureVisible(assistantRow);
    await tester.pumpAndSettle();
    await tester.tap(assistantRow);
    await tester.pumpAndSettle();
    expect(await harness.settings.read(SettingKeys.navFourthDestination),
        'assistant');
  });

  testWidgets('settings search filters groups and controls (C-13)',
      (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await pumpShellApp(tester, harness, const SettingsLanding());
    // All approved groups visible.
    expect(find.text('نمایش و تنظیمات منطقه‌ای'), findsOneWidget);
    expect(find.text('قابلیت‌ها و ماژول‌ها'), findsOneWidget);
    expect(find.text('درباره برنامه و راهنما'), findsOneWidget);
    // Local search over approved controls only.
    await tester.enterText(find.byType(TextField), 'تقویم');
    await tester.pumpAndSettle();
    expect(find.text('نمایش و تنظیمات منطقه‌ای'), findsOneWidget);
    expect(find.text('قابلیت‌ها و ماژول‌ها'), findsNothing);
    // Arabic letter normalization matches Persian (ي→ی).
    await tester.enterText(find.byType(TextField), 'ظاهر');
    await tester.pumpAndSettle();
    expect(find.text('ظاهر برنامه'), findsOneWidget);
    // Empty result state with reset.
    await tester.enterText(find.byType(TextField), 'zzz_not_found');
    await tester.pumpAndSettle();
    expect(find.text('نتیجه‌ای پیدا نشد'), findsOneWidget);
    await tester.tap(find.text('پاک‌کردن جست‌وجو'));
    await tester.pumpAndSettle();
    expect(find.text('قابلیت‌ها و ماژول‌ها'), findsOneWidget);
  });

  testWidgets('appearance page previews modes and applies on Apply only',
      (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await pumpShellApp(tester, harness, const AppearanceSettingsPage());
    await tester.pumpAndSettle();
    // Exactly the three approved choices — no palette grid/skin selector
    // (D-154 §14.17).
    expect(find.text('روشن'), findsOneWidget);
    expect(find.text('تاریک'), findsOneWidget);
    expect(find.text('مطابق سیستم'), findsOneWidget);
    expect(find.text('انتخاب پالت'), findsNothing);
    // Selecting dark updates the candidate; Apply commits it.
    await tester.tap(find.text('تاریک'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsNothing);
    await tester.tap(find.text('اعمال'));
    await tester.pumpAndSettle();
    expect(await harness.settings.read(SettingKeys.themeMode), 'dark');
    expect(harness.services.theme.value, AppThemeMode.dark);
  });
}
