// Mandatory §6 tests: More routes (no duplicate destination, only real
// routes), the fourth-slot catalog and module-off hiding (SKILL rule 9).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/app/routes.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/features/assistant/assistant_page.dart';
import 'package:onishop/features/more/more_page.dart';
import 'package:onishop/features/settings/module_settings_page.dart';
import 'package:onishop/features/settings/notifications_settings_page.dart';
import 'package:onishop/features/settings/settings_service.dart';

import 'support/shell_harness.dart';

Future<void> _setFourth(ShellHarness harness, String value) async {
  await harness.settings.write(SettingKeys.navFourthDestination, value);
}

void main() {
  testWidgets('More shows only destinations with real routes', (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await pumpShellApp(
      tester,
      harness,
      MorePage(
        fourthDestinationStoredValue: '',
        onFourthChanged: () {},
      ),
    );
    // The three enterable destinations of this build.
    expect(find.text('تحلیل و پیشنهادهای فروشگاه'), findsOneWidget);
    expect(find.text('تنظیمات فروشگاه و برنامه'), findsOneWidget);
    expect(find.text('درباره برنامه'), findsOneWidget);
    // Destinations without a real route in this build are ABSENT —
    // not disabled, not promised (more-menu §7).
    expect(find.text('صفحه فرود گزارش‌ها'), findsNothing);
    expect(find.text('اشخاص'), findsNothing);
    expect(find.text('خرید از تأمین‌کننده'), findsNothing);
    expect(find.text('مرکز پشتیبان‌گیری'), findsNothing);
    expect(find.text('تجهیزات جانبی'), findsNothing);
    // No local search field in Stage 1 (D-150/C-7).
    expect(find.byType(TextField), findsNothing);
    expect(find.byIcon(Icons.search), findsNothing);
  });

  testWidgets('the fourth-slot destination is removed from More',
      (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await _setFourth(harness, 'assistant');
    await pumpShellApp(
      tester,
      harness,
      MorePage(
        fourthDestinationStoredValue: 'assistant',
        onFourthChanged: () {},
      ),
    );
    // Assistant moved to the bottom bar → its More row is gone (no
    // duplicate entry, §1/§9).
    expect(find.text('تحلیل و پیشنهادهای فروشگاه'), findsNothing);
    expect(find.text('دستیار هوشمند'), findsNothing);
    // Others remain.
    expect(find.text('تنظیمات فروشگاه و برنامه'), findsOneWidget);
  });

  test('fourth-slot catalog contains exactly the enterable destinations', () {
    final ids = fourthSlotCatalog.map((d) => d.id).toSet();
    expect(ids, {'assistant', 'settings', 'about'});
    // No fixed slot and no unavailable destination is offered.
    expect(ids.contains('home'), isFalse);
    expect(ids.contains('sales'), isFalse);
    expect(ids.contains('products'), isFalse);
    expect(ids.contains('more'), isFalse);
    // Unknown stored values resolve to no destination (fail closed).
    expect(fourthSlotByStoredValue('nonexistent'), isNull);
    expect(fourthSlotByStoredValue(''), isNull);
    expect(fourthSlotByStoredValue(null), isNull);
  });

  testWidgets('module settings lists ONLY approved Stage 1 modules',
      (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await pumpShellApp(tester, harness, const ModuleSettingsPage());
    expect(find.text('مدیریت چک'), findsOneWidget);
    expect(find.text('فروش اقساطی'), findsOneWidget);
    // Stage 2 modules never appear in the Stage 1 settings surface.
    expect(find.text('مدیریت کامل هزینه‌ها'), findsNothing);
    expect(find.text('فرمول‌های قیمت‌گذاری'), findsNothing);
    expect(find.text('مغایرت‌گیری بانکی'), findsNothing);
  });

  testWidgets(
      'SKILL rule 9: assistant cheque category hidden while the cheque '
      'module is off', (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    // Bootstrap ships every optional module disabled.
    expect(await harness.modules.isEnabled('cheques'), isFalse);
    await pumpShellApp(tester, harness, const NotificationsSettingsPage());
    await tester.pumpAndSettle();
    // Enabled assistant shows the supported categories…
    expect(find.text('موجودی کم'), findsOneWidget);
    expect(find.text('یادآوری عملیات ناتمام معتبر'), findsOneWidget);
    // …but the cheque reminder row is hidden while the module is off —
    // not disabled, hidden (SKILL rule 9: hidden from all new-operation
    // paths).
    expect(find.text('چک سررسیدشده'), findsNothing);
  });

  testWidgets(
      'SKILL rule 9: cheque category appears when the module is enabled, '
      'and disappears again when disabled', (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await harness.modules.setEnabled('cheques', true);
    expect(await harness.modules.isEnabled('cheques'), isTrue);
    await pumpShellApp(tester, harness, const NotificationsSettingsPage());
    await tester.pumpAndSettle();
    expect(find.text('چک سررسیدشده'), findsOneWidget);

    // Re-disable hides it again; data is kept (no rows are deleted).
    await harness.modules.setEnabled('cheques', false);
    await pumpShellApp(tester, harness, const NotificationsSettingsPage());
    await tester.pumpAndSettle();
    expect(find.text('چک سررسیدشده'), findsNothing);
    final row = await harness.db.queryOne(
      "SELECT is_enabled FROM store_modules sm"
      " JOIN modules m ON m.id = sm.module_id"
      " WHERE m.module_key = 'cheques'",
    );
    expect((row!['is_enabled'] as int), 0);
  });

  testWidgets('assistant page: filters present, calm empty state, no chat',
      (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    await pumpShellApp(tester, harness, AssistantPage());
    await tester.pumpAndSettle();
    // Approved filter chips (cheque chip hidden while the module is off).
    expect(find.text('همه'), findsOneWidget);
    expect(find.text('موجودی'), findsOneWidget);
    expect(find.text('عملیات'), findsOneWidget);
    expect(find.text('چک'), findsNothing);
    // Honest empty state — no fabricated message (§13.4).
    expect(find.text('پیام فعالی وجود ندارد'), findsOneWidget);
    expect(
        find.text(
            'پیام‌ها فقط از داده معتبر ماژول مالک ساخته می‌شوند؛ هیچ پیام ساختگی تولید نمی‌شود.'),
        findsOneWidget);
    // No conversational/chat input anywhere (D-153 boundary).
    expect(find.byType(TextField), findsNothing);
    expect(find.byIcon(Icons.send), findsNothing);
  });
}
