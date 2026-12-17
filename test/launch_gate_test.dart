// LaunchGate database-ownership tests (onboarding-stage1.md §9.1; PR #25
// review finding 1).
//
// The gate owns the opened database from the moment its opener succeeds
// and hands it over ONLY with a successful resolve. These tests pin the
// contract on every exit path:
//   - opener failure           → failure phase, no internal text in the UI;
//   - resolve failure          → database RELEASED before the failure phase;
//   - close failure on cleanup → diagnostic-only, primary error preserved;
//   - unmount mid-flight       → safe cleanup, no setState after dispose;
//   - success                  → ownership transferred, database still open.
//
// The "database was released" observable is drift's debug-only open-count
// warning: opening a second AppDatabase while an unclosed one is still
// alive emits "created the database class AppDatabase multiple times"
// through driftRuntimeOptions.debugPrint. Every test here closes every
// database it creates, so a captured warning in the probe step means the
// GATE leaked its database.
import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/features/launch/launch_gate.dart';
import 'package:onishop/features/onboarding/intro_page.dart';
import 'package:onishop/features/onboarding/onboarding_persistence.dart';
import 'package:onishop/app/theme/theme_controller.dart';
import 'package:onishop/l10n/generated/app_localizations.dart';

/// Pumps [gate] under the same environment the real app uses: Persian RTL
/// localizations. No pumpAndSettle — the gate's own awaits drive the phase
/// changes and the intro carousel may keep animating.
Future<void> pumpGate(WidgetTester tester, LaunchGate gate) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('fa'),
      home: gate,
    ),
  );
}

/// Swaps in a recording debugPrint (Flutter's) and returns the buffer.
List<String> captureFlutterDebugPrints() {
  final prints = <String>[];
  final real = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {
    prints.add(message ?? '');
  };
  TestWidgetsFlutterBinding.ensureInitialized();
  addTearDown(() => debugPrint = real);
  return prints;
}

/// Swaps in a recording driftRuntimeOptions.debugPrint and returns the
/// buffer, so leak-probe assertions can read drift's warnings.
List<String> captureDriftWarnings() {
  final warnings = <String>[];
  final real = driftRuntimeOptions.debugPrint;
  driftRuntimeOptions.debugPrint = warnings.add;
  addTearDown(() => driftRuntimeOptions.debugPrint = real);
  return warnings;
}

/// The failure phase must render the localized, non-technical text: the
/// title and the retry action — and never any internal error string.
void expectFailureState(WidgetTester tester, {required String leakedText}) {
  expect(find.text('آماده‌سازی انجام نشد'), findsOneWidget);
  expect(find.text('تلاش دوباره'), findsOneWidget);
  expect(find.textContaining(leakedText), findsNothing,
      reason: 'internal error text must never reach the UI (§9.1)');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'opener failure shows the localized failure state and never leaks '
      'internal error text (§9.1)', (tester) async {
    await pumpGate(
      tester,
      LaunchGate(
        theme: ThemeController(),
        opener: () async => throw StateError('internal: db open boom'),
      ),
    );
    await tester.pump();
    await tester.pump();

    expectFailureState(tester, leakedText: 'db open boom');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'resolve failure after a successful open releases the database '
      'before the failure phase (§9.1)', (tester) async {
    final opened = await AppDatabase.openInMemory();
    // The test deliberately does NOT close [opened] itself: the gate owns
    // it now. The probe below would only collide with a LIVE database, so
    // a captured drift warning here means the gate leaked.
    final driftWarnings = captureDriftWarnings();

    await pumpGate(
      tester,
      LaunchGate(
        theme: ThemeController(),
        opener: () async => opened,
        resolver: ({required database, required theme}) =>
            throw StateError('internal: resolve boom'),
      ),
    );
    await tester.pump();
    await tester.pump();

    expectFailureState(tester, leakedText: 'resolve boom');
    expect(tester.takeException(), isNull);

    // Probe: opening a second AppDatabase is safe only if the gate really
    // closed the one it owned.
    final probe = await AppDatabase.openInMemory();
    await probe.database.close();
    expect(
      driftWarnings.where((w) => w.contains('multiple times')),
      isEmpty,
      reason: 'the gate must close the opened database on resolve failure',
    );
  });

  testWidgets(
      'a successful launch hands the database to the rendered result and '
      'the database stays open and usable', (tester) async {
    final opened = await AppDatabase.openInMemory();
    // Ownership moves to the result, but THIS test must still close the
    // database at the end so the shared drift open-count stays clean for
    // the following tests' leak probes.
    addTearDown(opened.database.close);
    await pumpGate(
      tester,
      LaunchGate(
        theme: ThemeController(),
        opener: () async => opened,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();

    // Fresh (bare) database, no store: the resolved destination is the
    // onboarding intro, rendered by LaunchRoot with the gate's result.
    expect(find.byType(IntroPage), findsOneWidget);

    // Ownership moved to the result: the SAME database is still open and
    // answering (a closed drift database throws here instead).
    final state = await OnboardingPersistence(opened.database).load();
    expect(state, isNull, reason: 'a fresh database has no onboarding state');
  });

  testWidgets(
      'disposing the gate mid-initialization releases the database safely '
      '(no setState after dispose, no leak)', (tester) async {
    final openerDone = Completer<OpenedDatabase>();
    final driftWarnings = captureDriftWarnings();

    final flutterErrors = <FlutterErrorDetails>[];
    final realOnError = FlutterError.onError;
    FlutterError.onError = flutterErrors.add;
    addTearDown(() => FlutterError.onError = realOnError);

    await pumpGate(
      tester,
      LaunchGate(
        theme: ThemeController(),
        opener: () => openerDone.future,
      ),
    );

    // Initialization is still awaiting the opener: leave the tree now.
    await tester.pumpWidget(const SizedBox.shrink());

    openerDone.complete(await AppDatabase.openInMemory());
    await tester.pump();
    await tester.pump();

    // The resolve completed after unmount: the discard path released the
    // database and never touched the build state again.
    expect(flutterErrors, isEmpty,
        reason: 'no setState called after dispose, no error escaped');
    expect(tester.takeException(), isNull);

    final probe = await AppDatabase.openInMemory();
    await probe.database.close();
    expect(
      driftWarnings.where((w) => w.contains('multiple times')),
      isEmpty,
      reason: 'the unmounted gate must still release the database',
    );
  });

  testWidgets(
      'a resolve failure while the gate is already disposed still releases '
      'the database and stays silent', (tester) async {
    final openerDone = Completer<OpenedDatabase>();
    final driftWarnings = captureDriftWarnings();

    final flutterErrors = <FlutterErrorDetails>[];
    final realOnError = FlutterError.onError;
    FlutterError.onError = flutterErrors.add;
    addTearDown(() => FlutterError.onError = realOnError);

    await pumpGate(
      tester,
      LaunchGate(
        theme: ThemeController(),
        opener: () => openerDone.future,
        resolver: ({required database, required theme}) =>
            throw StateError('internal: resolve boom'),
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());

    openerDone.complete(await AppDatabase.openInMemory());
    await tester.pump();
    await tester.pump();

    expect(flutterErrors, isEmpty);
    expect(tester.takeException(), isNull);

    final probe = await AppDatabase.openInMemory();
    await probe.database.close();
    expect(
      driftWarnings.where((w) => w.contains('multiple times')),
      isEmpty,
      reason: 'a failing resolve on a disposed gate still releases the db',
    );
  });

  testWidgets(
      'an opener failure while the gate is already disposed stays silent '
      'and releases nothing', (tester) async {
    final openerDone = Completer<OpenedDatabase>();
    final flutterErrors = <FlutterErrorDetails>[];
    final realOnError = FlutterError.onError;
    FlutterError.onError = flutterErrors.add;
    addTearDown(() => FlutterError.onError = realOnError);

    await pumpGate(
      tester,
      LaunchGate(theme: ThemeController(), opener: () => openerDone.future),
    );
    await tester.pumpWidget(const SizedBox.shrink());

    openerDone.completeError(StateError('internal: late open boom'));
    await tester.pump();
    await tester.pump();

    expect(flutterErrors, isEmpty);
    expect(tester.takeException(), isNull);
  });

  test(
      'a close failure during launch cleanup is diagnostic-only and never '
      'masks the primary resolve error (§9.1)', () async {
    final prints = captureFlutterDebugPrints();

    await LaunchGate.releaseAfterFailure(
      () async => throw StateError('internal: close boom'),
      primaryError: StateError('internal: resolve boom'),
      primaryStack: StackTrace.current,
    );

    // The helper completed normally: the cleanup error never escaped and
    // never replaced the primary error. Both are recorded as diagnostics.
    final diagnostic = prints.join('\n');
    expect(diagnostic, contains('close boom'),
        reason: 'the cleanup failure is recorded as a diagnostic');
    expect(diagnostic, contains('resolve boom'),
        reason: 'the primary error is preserved in the diagnostics');
  });

  test(
      'a successful release during cleanup stays quiet (no diagnostic '
      'noise)', () async {
    final prints = captureFlutterDebugPrints();
    final opened = await AppDatabase.openInMemory();

    await LaunchGate.releaseAfterFailure(opened.database.close);

    expect(prints, isEmpty);
  });
}
