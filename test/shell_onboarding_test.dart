// Mandatory §6 tests: onboarding — skip, resume from the saved step,
// input preservation, restart resume, the honest blocked demo path (no
// demo record is ever created), and the finish flow running the REAL
// bootstrap + settings seeding (onboarding-stage1.md, design §27).
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/app/app_scope.dart';
import 'package:onishop/app/theme/theme_controller.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/db_access.dart';
import 'package:onishop/features/home/home_page.dart';
import 'package:onishop/features/onboarding/onboarding_controller.dart';
import 'package:onishop/features/onboarding/onboarding_persistence.dart';
import 'package:onishop/features/onboarding/onboarding_state.dart';
import 'package:onishop/features/settings/settings_service.dart';

import 'support/shell_harness.dart';
import 'support/test_db.dart';

ThemeController _theme() => ThemeController();

void main() {
  test('first run: no persisted state resolves the intro stage', () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    final persistence = OnboardingPersistence(harness.db);
    expect(await persistence.load(), isNull);
  });

  test('state machine round-trips through JSON exactly', () {
    const state = OnboardingState(
      stage: OnboardingStage.setup,
      completedSteps: {SetupStep.storeProfile},
      skippedSteps: {SetupStep.regionalDisplay},
      answers: OnboardingAnswers(
        storeName: 'فروشگاه من',
        currencyUnit: 'RIAL',
        productStart: ProductStartChoice.addLater,
      ),
    );
    final restored = OnboardingState.fromJson(state.toJson());
    expect(restored.stage, OnboardingStage.setup);
    expect(restored.completedSteps, {SetupStep.storeProfile});
    expect(restored.skippedSteps, {SetupStep.regionalDisplay});
    expect(restored.answers.storeName, 'فروشگاه من');
    expect(restored.answers.currencyUnit, 'RIAL');
    expect(restored.answers.productStart, ProductStartChoice.addLater);
  });

  test('skipping a step never marks it completed (§9.7)', () {
    var state = const OnboardingState(stage: OnboardingStage.setup);
    state = state.markCompleted(SetupStep.storeProfile);
    state = state.markSkipped(SetupStep.regionalDisplay);
    expect(state.skippedSteps, contains(SetupStep.regionalDisplay));
    expect(state.completedSteps, isNot(contains(SetupStep.regionalDisplay)));
    // The skipped step stays resumable (Home card), but the resume target
    // moves past it.
    expect(state.firstIncompleteStep, SetupStep.defaultLocation);
  });

  test('resume target is the first incomplete step', () {
    var state = const OnboardingState(stage: OnboardingStage.setup);
    expect(state.firstIncompleteStep, SetupStep.storeProfile);
    state = state.markCompleted(SetupStep.storeProfile);
    state = state.markCompleted(SetupStep.regionalDisplay);
    expect(state.firstIncompleteStep, SetupStep.defaultLocation);
    state = state
        .markSkipped(SetupStep.defaultLocation)
        .markSkipped(SetupStep.productStart);
    expect(state.firstIncompleteStep, isNull);
    // Resumable rows: the two skipped steps remain available on Home.
    expect(state.resumableSteps,
        {SetupStep.defaultLocation, SetupStep.productStart});
  });

  test('finish requires the store profile (bootstrap needs the name)', () {
    const state = OnboardingState(stage: OnboardingStage.setup);
    expect(state.canFinish, isFalse);
    final withName = state.markCompleted(
      SetupStep.storeProfile,
      answers: const OnboardingAnswers(storeName: 'فروشگاه من'),
    );
    expect(withName.canFinish, isTrue);
  });

  test('persistence writes and reloads progress (restart resume)', () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    final persistence = OnboardingPersistence(harness.db);

    // Simulate an interrupted setup: two steps answered, app "restarts".
    var state = const OnboardingState(stage: OnboardingStage.setup);
    state = state.markCompleted(
      SetupStep.storeProfile,
      answers: const OnboardingAnswers(
        storeName: 'کافه ستاره',
        ownerName: 'آقای رضایی',
      ),
    );
    state = state.markSkipped(SetupStep.regionalDisplay);
    await persistence.save(state);

    // Fresh read on "restart" restores the exact progress.
    final reloaded = await persistence.load();
    expect(reloaded, isNotNull);
    expect(reloaded!.stage, OnboardingStage.setup);
    expect(reloaded.completedSteps, {SetupStep.storeProfile});
    expect(reloaded.skippedSteps, {SetupStep.regionalDisplay});
    expect(reloaded.answers.storeName, 'کافه ستاره');
    // The wizard resumes at the first incomplete step, not at the start.
    expect(reloaded.firstIncompleteStep, SetupStep.defaultLocation);
  });

  test('controller transitions persist: skip intro → demo choice → setup',
      () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    final controller = OnboardingController(
      services: harness.services,
      theme: _theme(),
    );
    expect(controller.state.stage, OnboardingStage.intro);
    controller.skipIntro();
    expect(controller.state.stage, OnboardingStage.demoChoice);
    controller.chooseRealStore();
    expect(controller.state.stage, OnboardingStage.setup);
    await controller.persistSettled;

    // Everything persisted: a fresh controller resumes the setup stage
    // (not the intro) — restart resume (§9.7).
    final reloaded = await OnboardingPersistence(harness.db).load();
    expect(reloaded!.stage, OnboardingStage.setup);
  });

  test('demo path never creates data: no store, no demo mode', () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    final controller = OnboardingController(
      services: harness.services,
      theme: _theme(),
    );
    // Entering the demo choice then the real path creates NO record:
    // the demo creation operation is not exposed in this build (its
    // isolation domain service is missing), so nothing can write demo data.
    controller.skipIntro();
    controller.chooseRealStore();
    await controller.persistSettled;
    final storeCount =
        await harness.db.scalar('SELECT COUNT(*) FROM stores') as int;
    expect(storeCount, 0);
    final persisted = await OnboardingPersistence(harness.db).load();
    expect(persisted!.stage, OnboardingStage.setup);
  });

  test('finishSetup runs the REAL bootstrap and seeds approved settings',
      () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    final controller = OnboardingController(
      services: harness.services,
      theme: _theme(),
    );
    // Walk the real flow: intro → demo choice → setup.
    controller.skipIntro();
    controller.chooseRealStore();
    // Complete the store profile with a name and a chosen display unit.
    var state = const OnboardingState(stage: OnboardingStage.setup);
    state = state.markCompleted(
      SetupStep.storeProfile,
      answers: const OnboardingAnswers(
        storeName: 'کافه ستاره',
        ownerName: 'آقای رضایی',
        addressName: 'آقای رضایی',
        currencyUnit: 'RIAL',
        digitStyle: 'latin',
      ),
    );
    controller.saveStepAnswer(
      answers: state.answers,
      step: SetupStep.storeProfile,
    );
    // Fill the remaining steps so canFinish holds.
    controller.saveStepAnswer(
        answers: state.answers, step: SetupStep.regionalDisplay);
    controller.saveStepAnswer(
        answers: state.answers, step: SetupStep.defaultLocation);
    controller.saveStepAnswer(
        answers: state.answers, step: SetupStep.productStart);

    final ok = await controller.finishSetup();
    expect(ok, isTrue);

    // The real InitialStoreBootstrap created the store + default location.
    final store = await harness.db.queryOne(
      'SELECT name FROM stores LIMIT 1',
    );
    expect(store!['name'], 'کافه ستاره');
    final warehouse = await harness.db.queryOne(
      'SELECT name FROM warehouses WHERE is_default = 1 LIMIT 1',
    );
    expect(warehouse!['name'], 'موجودی فروشگاه');

    // Wizard answers became persisted settings (not fabricated defaults).
    final storeId = (await harness.db
        .queryOne('SELECT id FROM stores LIMIT 1'))!['id'] as String;
    final settings = SettingsService(harness.db, storeId);
    expect(await settings.read(SettingKeys.currencyUnit), 'RIAL');
    expect(await settings.read(SettingKeys.digitStyle), 'latin');
    expect(await settings.read(SettingKeys.ownerName), 'آقای رضایی');

    // Stage is complete.
    expect(controller.state.stage, OnboardingStage.complete);
    expect(controller.state.resumableSteps, isEmpty);
  });

  test('bootstrap re-run is idempotent (interrupted finish is safe)', () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    final bootstrap = InitialStoreBootstrap(harness.db);
    final first = await bootstrap.run(
      storeName: 'فروشگاه اول',
      defaultWarehouseName: 'موجودی فروشگاه',
      today: testToday,
    );
    expect(first.created, isTrue);
    final second = await bootstrap.run(
      storeName: 'فروشگاه دوم',
      defaultWarehouseName: 'موجودی فروشگاه',
      today: testToday,
    );
    // Re-running never creates a second store (all-or-none first write).
    expect(second.created, isFalse);
    expect(second.storeId, first.storeId);
  });

  test('corrupt onboarding JSON is treated as first run, not as data loss',
      () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    await harness.db.exec(
      "INSERT INTO app_metadata (key, value, updated_at_utc_us)"
      " VALUES ('onboarding_state_v1', '{broken-json', 0)",
    );
    final loaded = await OnboardingPersistence(harness.db).load();
    expect(loaded, isNull);
    // The database itself is untouched.
    final storeCount =
        await harness.db.scalar('SELECT COUNT(*) FROM stores') as int;
    expect(storeCount, 0);
  });

  test('returning launch with a store resolves the shell', () async {
    final harness = await ShellHarness.create(bootstrapped: true);
    addTearDown(harness.dispose);
    final services = await AppServices.resolveForStore(
      database: harness.db,
      theme: _theme(),
    );
    expect(services, isNotNull);
    expect(services!.storeName, 'فروشگاه آزمون');
    // Default settings seeded exactly once per key.
    expect(await services.settings!.read(SettingKeys.currencyUnit), 'TOMAN');
    final themeMode = await services.settings!.read(SettingKeys.themeMode);
    expect(themeMode, 'system');
  });

  test('markFinished keeps skipped steps (finish ≠ all steps completed)', () {
    var state = const OnboardingState(stage: OnboardingStage.setup);
    state = state.markCompleted(
      SetupStep.storeProfile,
      answers: const OnboardingAnswers(storeName: 'فروشگاه من'),
    );
    state = state.markSkipped(SetupStep.regionalDisplay);
    final finished = state.markFinished();
    expect(finished.stage, OnboardingStage.complete);
    expect(finished.completedSteps, {SetupStep.storeProfile});
    expect(finished.skippedSteps, {SetupStep.regionalDisplay});
    // The skipped step stays resumable from the Home card (§9.6) and is
    // never presented as completed (§9.5); the never-visited steps remain
    // resumable too.
    expect(
      finished.resumableSteps,
      {
        SetupStep.regionalDisplay,
        SetupStep.defaultLocation,
        SetupStep.productStart,
      },
    );
    expect(finished.answers.storeName, 'فروشگاه من');
  });

  test('finish stays possible after finishing (Home-card resume path)', () {
    const finished = OnboardingState(
      stage: OnboardingStage.complete,
      completedSteps: {SetupStep.storeProfile},
      skippedSteps: {SetupStep.regionalDisplay},
    );
    expect(finished.canFinish, isTrue);
    const withoutProfile = OnboardingState(stage: OnboardingStage.complete);
    expect(withoutProfile.canFinish, isFalse);
  });

  test('finish with skipped steps: they stay skipped and survive restart',
      () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    final controller = OnboardingController(
      services: harness.services,
      theme: _theme(),
    );
    controller.skipIntro();
    controller.chooseRealStore();
    controller.saveStepAnswer(
      answers: const OnboardingAnswers(storeName: 'کافه ستاره'),
      step: SetupStep.storeProfile,
    );
    controller.saveStepAnswer(
      answers: const OnboardingAnswers(currencyUnit: 'RIAL'),
      step: SetupStep.regionalDisplay,
      skipped: true,
    );

    final ok = await controller.finishSetup();
    expect(ok, isTrue);

    // Setup ENDED with the real store created...
    final storeCount =
        await harness.db.scalar('SELECT COUNT(*) FROM stores') as int;
    expect(storeCount, 1);
    expect(controller.state.stage, OnboardingStage.complete);
    // ...but the skipped step is NOT completed: it stays skipped, and the
    // never-visited steps remain resumable on the Home card (§9.6).
    expect(controller.state.skippedSteps, {SetupStep.regionalDisplay});
    expect(
      controller.state.resumableSteps,
      {
        SetupStep.regionalDisplay,
        SetupStep.defaultLocation,
        SetupStep.productStart,
      },
    );

    // The finish state itself persists: a restart reloads the complete
    // stage WITH the skipped step and the saved answers (§9.7).
    await controller.persistSettled;
    final reloaded = await OnboardingPersistence(harness.db).load();
    expect(reloaded!.stage, OnboardingStage.complete);
    expect(reloaded.completedSteps, {SetupStep.storeProfile});
    expect(reloaded.skippedSteps, {SetupStep.regionalDisplay});
    expect(reloaded.answers.storeName, 'کافه ستاره');
    // Skipping never fabricates a value: the skipped step contributed no
    // answer even though a choice was on screen.
    expect(reloaded.answers.currencyUnit, isNull);
    expect(
      reloaded.resumableSteps,
      {
        SetupStep.regionalDisplay,
        SetupStep.defaultLocation,
        SetupStep.productStart,
      },
    );
  });

  test('a resumable step leaves the card only after real completion', () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    final controller = OnboardingController(
      services: harness.services,
      theme: _theme(),
    );
    controller.skipIntro();
    controller.chooseRealStore();
    controller.saveStepAnswer(
      answers: const OnboardingAnswers(storeName: 'کافه ستاره'),
      step: SetupStep.storeProfile,
    );
    controller.saveStepAnswer(
      answers: const OnboardingAnswers(),
      step: SetupStep.regionalDisplay,
      skipped: true,
    );
    expect(await controller.finishSetup(), isTrue);
    expect(
        controller.state.resumableSteps, contains(SetupStep.regionalDisplay));

    // Home-card resume: completing the skipped step later...
    controller.saveStepAnswer(
      answers: const OnboardingAnswers(currencyUnit: 'RIAL'),
      step: SetupStep.regionalDisplay,
    );
    // ...removes exactly that row; the other unfinished steps remain.
    expect(controller.state.skippedSteps, isEmpty);
    expect(controller.state.answers.currencyUnit, 'RIAL');
    expect(
      controller.state.resumableSteps,
      {SetupStep.defaultLocation, SetupStep.productStart},
    );

    // Completing every remaining step empties the card.
    controller.saveStepAnswer(
        answers: const OnboardingAnswers(), step: SetupStep.defaultLocation);
    controller.saveStepAnswer(
        answers: const OnboardingAnswers(), step: SetupStep.productStart);
    expect(controller.state.resumableSteps, isEmpty);
  });

  test('re-finishing after Home-card resume is safe and idempotent', () async {
    final harness = await ShellHarness.create(bootstrapped: false);
    addTearDown(harness.dispose);
    final controller = OnboardingController(
      services: harness.services,
      theme: _theme(),
    );
    controller.skipIntro();
    controller.chooseRealStore();
    // The wizard always persists the ACCUMULATED answers object, exactly
    // like the real flow (resume keeps earlier answers).
    const answers = OnboardingAnswers(storeName: 'کافه ستاره');
    controller.saveStepAnswer(answers: answers, step: SetupStep.storeProfile);
    expect(await controller.finishSetup(), isTrue);

    // Resume the remaining steps from the Home card, then finish again
    // from the complete stage: the idempotent bootstrap never creates a
    // second store (§9.6 — rows are finishable after setup ended).
    controller.saveStepAnswer(
        answers: answers, step: SetupStep.regionalDisplay);
    controller.saveStepAnswer(
        answers: answers, step: SetupStep.defaultLocation);
    controller.saveStepAnswer(answers: answers, step: SetupStep.productStart);
    expect(controller.state.answers.storeName, 'کافه ستاره');
    expect(await controller.finishSetup(), isTrue);
    final storeCount =
        await harness.db.scalar('SELECT COUNT(*) FROM stores') as int;
    expect(storeCount, 1);
    expect(controller.state.resumableSteps, isEmpty);
    expect(controller.state.stage, OnboardingStage.complete);
  });

  testWidgets('Home resume card lists remaining steps and opens the exact one',
      (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    final controller = OnboardingController(
      services: harness.services,
      theme: harness.services.theme,
      initialState: const OnboardingState(
        stage: OnboardingStage.complete,
        completedSteps: {SetupStep.storeProfile},
        skippedSteps: {SetupStep.regionalDisplay},
        answers: OnboardingAnswers(storeName: 'فروشگاه آزمون'),
      ),
    );
    await pumpShellApp(tester, harness, HomePage(onboarding: controller));
    // The card shows exactly the remaining steps: the skipped one and the
    // two never-visited ones — the completed store profile is not a row.
    expect(find.text('تکمیل راه‌اندازی'), findsOneWidget);
    expect(find.text('نمایش و تنظیمات منطقه‌ای'), findsOneWidget);
    expect(find.text('محل نگهداری پیش‌فرض موجودی'), findsOneWidget);
    expect(find.text('نقطه شروع داده کالا'), findsOneWidget);
    expect(find.text('مشخصات فروشگاه'), findsNothing);

    // Each row opens its EXACT step (§9.6): the regional-display row opens
    // step 2 of 4, not the start of the wizard.
    await tester.tap(find.text('ادامه').first);
    await tester.pumpAndSettle();
    expect(find.text('مرحله 2 از 4'), findsOneWidget);
  });

  testWidgets('Home resume card disappears when no resumable step remains',
      (tester) async {
    final harness = await ShellHarness.create();
    addTearDown(harness.dispose);
    final controller = OnboardingController(
      services: harness.services,
      theme: harness.services.theme,
      initialState: const OnboardingState(
        stage: OnboardingStage.complete,
        completedSteps: {
          SetupStep.storeProfile,
          SetupStep.regionalDisplay,
          SetupStep.defaultLocation,
          SetupStep.productStart,
        },
        answers: OnboardingAnswers(storeName: 'فروشگاه آزمون'),
      ),
    );
    await pumpShellApp(tester, harness, HomePage(onboarding: controller));
    expect(find.text('تکمیل راه‌اندازی'), findsNothing);
  });
}
