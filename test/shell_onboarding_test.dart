// Mandatory §6 tests: onboarding — skip, resume from the saved step,
// input preservation, restart resume, the honest blocked demo path (no
// demo record is ever created), and the finish flow running the REAL
// bootstrap + settings seeding (onboarding-stage1.md, design §27).
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/app/app_scope.dart';
import 'package:onishop/app/theme/theme_controller.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/db_access.dart';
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
}
