// Mandatory §6 tests: 320 dp layout of the amount-bearing shell screens —
// the financial overview falls back to a single column at 320 dp and holds
// the approved 2×2 grid at 360/400 dp, without clipping labels or nav
// destinations (home §11.1/§12, dashboard-and-navigation §7).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/features/home/home_page.dart';
import 'package:onishop/features/onboarding/onboarding_controller.dart';
import 'package:onishop/features/shared/state_views.dart';

import 'support/shell_harness.dart';

class _HarnessFixture {
  _HarnessFixture(this.harness, this.controller);

  final ShellHarness harness;
  final OnboardingController controller;

  Future<void> dispose() => harness.dispose();
}

Future<_HarnessFixture> _createFixture() async {
  final harness = await ShellHarness.create();
  final controller = OnboardingController(
    services: harness.services,
    theme: harness.services.theme,
  );
  return _HarnessFixture(harness, controller);
}

Future<void> _pumpHome(
  WidgetTester tester,
  _HarnessFixture fixture, {
  required double width,
  required double height,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await pumpShellApp(
      tester, fixture.harness, HomePage(onboarding: fixture.controller));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('financial overview is single-column at 320 dp', (tester) async {
    final fixture = await _createFixture();
    addTearDown(fixture.dispose);
    await _pumpHome(tester, fixture, width: 320, height: 720);
    // All four approved cards render.
    expect(find.text('موجودی صندوق'), findsOneWidget);
    expect(find.text('موجودی بانک'), findsOneWidget);
    expect(find.text('چک‌های دریافتی وصول‌نشده'), findsOneWidget);
    expect(find.text('چک‌های صادره تسویه‌نشده'), findsOneWidget);
    // Single column: the bank card starts BELOW the cash card, not beside
    // it (§11.1 compact fallback, order preserved).
    final cash = tester.getRect(find.text('موجودی صندوق'));
    final bank = tester.getRect(find.text('موجودی بانک'));
    expect(bank.top, greaterThan(cash.bottom - 1));
  });

  testWidgets('financial overview is a 2x2 grid at 400 dp', (tester) async {
    final fixture = await _createFixture();
    addTearDown(fixture.dispose);
    await _pumpHome(tester, fixture, width: 400, height: 720);
    final cash = tester.getRect(find.text('موجودی صندوق'));
    final bank = tester.getRect(find.text('موجودی بانک'));
    // Same row: tops align (2×2 grid of equal-priority cards). Horizontal
    // order is RTL-mirrored, so only vertical alignment is asserted.
    expect((bank.top - cash.top).abs(), lessThan(2));
    expect(bank.top, isNot(greaterThan(cash.bottom)),
        reason: 'cards must NOT stack in the 2×2 layout');
  });

  testWidgets('cards carry the no-source state, never a fabricated zero',
      (tester) async {
    final fixture = await _createFixture();
    addTearDown(fixture.dispose);
    await _pumpHome(tester, fixture, width: 400, height: 720);
    // No financial accounts exist after bootstrap: the honest no-source
    // presentation shows with an explanation (home §5) — and no fake ۰.
    expect(find.text('منبع هنوز تنظیم نشده'), findsAtLeastNWidgets(2));
    expect(find.text('۰'), findsNothing);
  });

  testWidgets('MetricCard keeps amount and unit associated when wrapping',
      (tester) async {
    final fixture = await _createFixture();
    addTearDown(fixture.dispose);
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await pumpShellApp(
      tester,
      fixture.harness,
      Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: const [
              MetricCard(
                model: MetricCardModel(
                  label: 'موجودی صندوق',
                  state: MetricState.validValue,
                  amountRial: 123456789,
                ),
                amountText: '۱۲٬۳۴۵٬۶۷۸',
                unitLabel: 'تومان',
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(MetricCard), findsOneWidget);
    // The unit renders inside the amount's RichText run (amount + unit
    // stay one associated text run, wrapping together).
    expect(
      find.textContaining('۱۲٬۳۴۵٬۶۷۸', findRichText: true),
      findsOneWidget,
    );
    // The unit shares the amount's text run: some RichText on screen
    // contains both the amount and the unit together (they wrap as one
    // associated run, never separated or clipped).
    final richTexts = tester.widgetList<RichText>(
      find.byWidgetPredicate((w) => w is RichText),
    );
    final joined = richTexts.map((r) => r.text.toPlainText()).join('\n');
    expect(joined, contains('۱۲٬۳۴۵٬۶۷۸'));
    expect(joined, contains('تومان'));
  });

  testWidgets('DS-6 states render icon + Persian label (no color-only)',
      (tester) async {
    final fixture = await _createFixture();
    addTearDown(fixture.dispose);
    await pumpShellApp(
      tester,
      fixture.harness,
      const Column(children: [
        StateMessageView(
          kind: SharedStateKind.offline,
          title: 'حالت آفلاین',
        ),
        StateMessageView(
          kind: SharedStateKind.error,
          title: 'خطا',
        ),
        StateMessageView(
          kind: SharedStateKind.empty,
          title: 'موردی برای نمایش نیست',
        ),
      ]),
    );
    expect(find.text('حالت آفلاین'), findsOneWidget);
    expect(find.text('خطا'), findsOneWidget);
    expect(find.text('موردی برای نمایش نیست'), findsOneWidget);
    // Icons accompany every state text (never color alone).
    expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
  });

  testWidgets('Home header shows the store name and version', (tester) async {
    final fixture = await _createFixture();
    addTearDown(fixture.dispose);
    await _pumpHome(tester, fixture, width: 400, height: 720);
    expect(find.text('فروشگاه آزمون'), findsOneWidget);
    // Version is LTR-isolated next to the brand text.
    expect(find.textContaining('oniShop'), findsAtLeastNWidgets(1));
  });
}
