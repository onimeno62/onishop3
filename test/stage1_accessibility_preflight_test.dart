// Android accessibility preflight for the approved Stage 1 visual baseline.
// These widget tests are a CI preflight only; they do not replace D-7
// physical-device rendering, TalkBack, font-shaping or older-device QA.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/app/app_scope.dart';
import 'package:onishop/app/theme/oni_tokens.dart';
import 'package:onishop/features/catalog/product_list_page.dart';
import 'package:onishop/features/home/home_page.dart';
import 'package:onishop/features/onboarding/onboarding_controller.dart';
import 'package:onishop/l10n/generated/app_localizations.dart';

import 'support/shell_harness.dart';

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
  await tester.pumpAndSettle();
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
            expect(
              tester.takeException(),
              isNull,
              reason: 'Home overflow/error at ' +
                  width.toString() +
                  'dp, ' +
                  scale.toString() +
                  'x, ' +
                  theme.mode.toString() +
                  '/' +
                  theme.systemBrightness.toString(),
            );
            expect(find.text('فروشگاه آزمون'), findsOneWidget);
            expect(find.text('موجودی صندوق'), findsOneWidget);
          }
        }
      }
    },
  );

  testWidgets(
    'Product list remains renderable and exposes labelled 48dp icon actions',
    (tester) async {
      final harness = await ShellHarness.create();
      addTearDown(harness.dispose);
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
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
            expect(
              tester.takeException(),
              isNull,
              reason: 'Product list overflow/error at ' +
                  width.toString() +
                  'dp, ' +
                  scale.toString() +
                  'x, ' +
                  theme.mode.toString() +
                  '/' +
                  theme.systemBrightness.toString(),
            );
            expect(find.text('هنوز کالایی ثبت نشده است'), findsOneWidget);

            for (final element in find.byType(IconButton).evaluate()) {
              final button = element.widget as IconButton;
              final finder = find.byWidget(button);
              final rect = tester.getRect(finder);
              expect(
                rect.width,
                greaterThanOrEqualTo(48),
                reason: 'IconButton width below 48dp at ' +
                    width.toString() +
                    'dp/' +
                    scale.toString() +
                    'x',
              );
              expect(
                rect.height,
                greaterThanOrEqualTo(48),
                reason: 'IconButton height below 48dp at ' +
                    width.toString() +
                    'dp/' +
                    scale.toString() +
                    'x',
              );
              final data = tester.getSemantics(finder).getSemanticsData();
              expect(
                data.label.trim(),
                isNotEmpty,
                reason: 'IconButton has no accessible label: ' +
                    button.toString(),
              );
              expect(
                data.hasAction(SemanticsAction.tap),
                isTrue,
                reason: 'IconButton has no semantic tap action: ' + button.toString(),
              );
            }
          }
        }
      }
    },
  );
}
