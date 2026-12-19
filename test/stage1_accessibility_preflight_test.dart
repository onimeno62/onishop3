import 'dart:ui' show SemanticsAction;

// Android accessibility preflight for the approved Stage 1 visual baseline.
// These widget tests are a CI preflight only; they do not replace D-7
// physical-device rendering, TalkBack, font-shaping or older-device QA.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/app/app_scope.dart';
import 'package:onishop/app/theme/oni_tokens.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/features/catalog/data/catalog_repositories.dart';
import 'package:onishop/features/catalog/data/catalog_usecases.dart';
import 'package:onishop/features/catalog/product_list_page.dart';
import 'package:onishop/features/home/home_page.dart';
import 'package:onishop/features/onboarding/onboarding_controller.dart';
import 'package:onishop/features/shared/catalog_settings.dart';
import 'package:onishop/l10n/generated/app_localizations.dart';

import 'support/shell_harness.dart';
import 'support/test_db.dart' show testToday;

Future<void> _pumpAt(
  WidgetTester tester,
  ShellHarness harness,
  Widget page, {
  required double width,
  required double textScale,
  required ThemeMode themeMode,
  required Brightness systemBrightness,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.platformBrightnessTestValue = systemBrightness;

  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('fa'),
      theme: OniTokens.light.themeData(),
      darkTheme: OniTokens.dark.themeData(),
      themeMode: themeMode,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        );
      },
      home: AppScope(
        services: harness.services,
        child: KeyedSubtree(key: UniqueKey(), child: page),
      ),
    ),
  );
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
  });
  await tester.pumpAndSettle();
}

Future<void> _createProduct(ShellHarness harness) async {
  final storeId = harness.settings.storeId;
  final repository = CatalogReadRepository(harness.db);
  await repository.ensureUncategorizedCategory(storeId);
  final row = await harness.db.queryOne(
    'SELECT value_text FROM store_settings WHERE store_id = ?'
    ' AND setting_key = ?',
    [storeId, CatalogSettingKeys.uncategorizedCategoryId],
  );
  final result = await SaveProductUseCase(
    harness.db,
    SaveProductInput(
      storeId: storeId,
      name: 'کالای آزمون دسترس‌پذیری',
      categoryId: row!['value_text'] as String,
      baseUnitId: 'unit-piece',
      salePrices: const {'sale_1': 125000},
      today: testToday,
    ),
  ).execute();
  expect(result.isSuccess, isTrue);
}

void main() {
  const widths = <double>[320, 360, 400];
  const scales = <double>[1, 1.3, 2];
  const themeCases = <({ThemeMode mode, Brightness systemBrightness})>[
    (mode: ThemeMode.light, systemBrightness: Brightness.light),
    (mode: ThemeMode.dark, systemBrightness: Brightness.dark),
    (mode: ThemeMode.system, systemBrightness: Brightness.light),
    (mode: ThemeMode.system, systemBrightness: Brightness.dark),
  ];

  testWidgets(
    'Home remains renderable at supported widths, large text and all theme modes',
    (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final onboarding = OnboardingController(
        services: harness.services,
        theme: harness.services.theme,
      );

      for (final width in widths) {
        for (final scale in scales) {
          for (final theme in themeCases) {
            await _pumpAt(
              tester,
              harness,
              HomePage(onboarding: onboarding),
              width: width,
              textScale: scale,
              themeMode: theme.mode,
              systemBrightness: theme.systemBrightness,
            );
            expect(tester.takeException(), isNull);
            expect(find.text('فروشگاه آزمون'), findsOneWidget);
            expect(find.text('موجودی صندوق'), findsOneWidget);
          }
        }
      }
    },
  );

  testWidgets(
    'Product List empty state wraps both actions at supported widths and scales',
    (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      for (final width in widths) {
        for (final scale in scales) {
          for (final theme in themeCases) {
            await _pumpAt(
              tester,
              harness,
              const ProductListPage(),
              width: width,
              textScale: scale,
              themeMode: theme.mode,
              systemBrightness: theme.systemBrightness,
            );
            expect(tester.takeException(), isNull);
            expect(find.text('هنوز کالایی ثبت نشده است'), findsOneWidget);
            expect(find.text('ثبت سریع کالا'), findsOneWidget);
            expect(find.text('کالای جدید'), findsOneWidget);

            final quickAdd = tester.getRect(
              find.widgetWithText(OutlinedButton, 'ثبت سریع کالا'),
            );
            final newProduct = tester.getRect(
              find.widgetWithText(FilledButton, 'کالای جدید'),
            );
            expect(quickAdd.height, greaterThanOrEqualTo(48));
            expect(newProduct.height, greaterThanOrEqualTo(48));
            expect(quickAdd.left, greaterThanOrEqualTo(0));
            expect(quickAdd.right, lessThanOrEqualTo(width));
            expect(newProduct.left, greaterThanOrEqualTo(0));
            expect(newProduct.right, lessThanOrEqualTo(width));
          }
        }
      }
    },
  );

  testWidgets(
    'Populated Product List has labelled semantic icon actions with 48dp targets',
    (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _createProduct(harness);
      final semantics = tester.ensureSemantics();
      addTearDown(semantics.dispose);

      for (final width in widths) {
        for (final scale in scales) {
          for (final theme in themeCases) {
            await _pumpAt(
              tester,
              harness,
              const ProductListPage(),
              width: width,
              textScale: scale,
              themeMode: theme.mode,
              systemBrightness: theme.systemBrightness,
            );
            expect(tester.takeException(), isNull);
            expect(find.text('کالای آزمون دسترس‌پذیری'), findsOneWidget);

            final iconButtons = find.byType(IconButton);
            expect(iconButtons, findsWidgets);
            for (final element in iconButtons.evaluate()) {
              final button = element.widget as IconButton;
              final finder = find.byWidget(button);
              final rect = tester.getRect(finder);
              expect(
                rect.width,
                greaterThanOrEqualTo(48),
                reason: 'IconButton width below 48dp: $button',
              );
              expect(
                rect.height,
                greaterThanOrEqualTo(48),
                reason: 'IconButton height below 48dp: $button',
              );
              final tooltip = button.tooltip;
              expect(tooltip, isNotNull);
              final tooltipText = tooltip!;
              expect(tooltipText.trim(), isNotEmpty);
              final tooltipData = tester
                  .getSemantics(find.byTooltip(tooltipText).first)
                  .getSemanticsData();
              expect(tooltipData.tooltip, tooltipText);
              if (button.onPressed != null || button.onLongPress != null) {
                final data = tester.getSemantics(finder).getSemanticsData();
                expect(data.hasAction(SemanticsAction.tap), isTrue);
              }
            }
          }
        }
      }
    },
  );
}
