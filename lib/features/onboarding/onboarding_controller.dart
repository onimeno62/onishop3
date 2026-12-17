// Onboarding controller: owns the first-run state machine, persists every
// transition, and performs the finish flow (bootstrap + settings seeding).
//
// Rules enforced here (onboarding-stage1.md, design §27):
//  - every transition is persisted, so an interruption resumes at the
//    first incomplete step with saved answers;
//  - skipping never marks a step completed;
//  - finishing requires the store profile (store name) and runs the real
//    InitialStoreBootstrap service — no parallel bootstrap logic;
//  - the demo path never creates records here: demo-data isolation is a
//    domain/data-layer gate that is not implemented in this build, so the
//    demo creation operation is simply not exposed (unsafe operations are
//    never faked with UI logic).
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../app/app_services.dart';
import '../../app/theme/theme_controller.dart';
import '../../core/database/bootstrap_service.dart';
import '../../core/date_time/persian_date.dart';
import '../settings/settings_service.dart' show SettingKeys;
import 'onboarding_state.dart';

class OnboardingController extends ChangeNotifier {
  OnboardingController({
    required this.services,
    required this.theme,
    OnboardingState? initialState,
  }) : _state = initialState ??
            const OnboardingState(stage: OnboardingStage.intro) {
    if (initialState != null) _persistQuietly();
  }

  AppServices services;
  final ThemeController theme;
  OnboardingState _state;

  OnboardingState get state => _state;

  bool _busy = false;
  bool get busy => _busy;

  /// Resolves when all queued progress writes have settled — used by the
  /// finish flow and tests for deterministic persistence checks.
  Future<void> get persistSettled => _persistChain;

  /// Serialized persistence chain: overlapping transitions still reach the
  /// store IN ORDER (the last transition's state is the one that survives).
  Future<void> _persistChain = Future.value();

  Future<void> _persistQuietly() {
    final state = _state;
    _persistChain = _persistChain.then((_) async {
      try {
        await services.onboarding.save(state);
      } catch (_) {
        // Progress persistence failure never fabricates a completed
        // state; the next transition retries the write.
      }
    });
    return _persistChain;
  }

  void _transition(OnboardingState next) {
    _state = next;
    notifyListeners();
    unawaited(_persistQuietly());
  }

  // -- intro ------------------------------------------------------------
  void skipIntro() => _transition(
        _state.withStage(OnboardingStage.demoChoice),
      );

  void completeIntro() => _transition(
        _state.withStage(OnboardingStage.demoChoice),
      );

  // -- demo choice ------------------------------------------------------
  /// «شروع تنظیم فروشگاه واقعی» and skipping both go to setup without
  /// creating any demo record.
  void chooseRealStore() => _transition(
        _state.withStage(OnboardingStage.setup),
      );

  // -- wizard steps -----------------------------------------------------
  void saveStepAnswer({
    required OnboardingAnswers answers,
    required SetupStep step,
    bool skipped = false,
  }) {
    final next = skipped
        ? _state.markSkipped(step)
        : _state.markCompleted(step, answers: answers);
    _transition(next);
  }

  /// Re-enters a single step from the Home resume card: the step keeps its
  /// completed answers; completing it later removes the resumable row.
  void resumeStep(SetupStep step) {
    // Resuming a step from Home means the wizard opens at that step; the
    // stage stays `setup` until finish, so a restart resumes correctly.
    _transition(_state.withStage(OnboardingStage.setup));
  }

  // -- finish -----------------------------------------------------------
  /// Runs the real bootstrap + seeds settings; idempotent on re-run.
  /// Returns true when the shell can be entered.
  Future<bool> finishSetup() async {
    if (!_state.canFinish || _busy) return false;
    _busy = true;
    notifyListeners();
    try {
      final bootstrap = InitialStoreBootstrap(services.database);
      final answers = _state.answers;
      final warehouseName = answers.warehouseName?.trim().isNotEmpty == true
          ? answers.warehouseName!.trim()
          : 'موجودی فروشگاه';
      await bootstrap.run(
        storeName: answers.storeName!.trim(),
        defaultWarehouseName: warehouseName,
        today: PersianDate.fromDateTime(DateTime.now().toUtc()),
      );

      // Wire the post-bootstrap services (settings/modules/theme). The
      // bootstrap transaction is atomic; if the process dies before this
      // block, the next launch resolves the store and seeds defaults.
      final resolved = await AppServices.resolveForStore(
        database: services.database,
        theme: theme,
      );
      if (resolved != null) {
        final settings = resolved.settings!;
        final answers2 = _state.answers;
        if (answers2.ownerName?.trim().isNotEmpty == true) {
          await settings.write(
              SettingKeys.ownerName, answers2.ownerName!.trim());
        }
        if (answers2.addressName?.trim().isNotEmpty == true) {
          await settings.write(
              SettingKeys.addressName, answers2.addressName!.trim());
        }
        if (answers2.currencyUnit != null) {
          await settings.write(
              SettingKeys.currencyUnit, answers2.currencyUnit!);
        }
        if (answers2.digitStyle != null) {
          await settings.write(SettingKeys.digitStyle, answers2.digitStyle!);
        }
        if (answers2.calendarDisplay != null) {
          await settings.write(
              SettingKeys.calendarDisplay, answers2.calendarDisplay!);
        }
        if (answers2.productStart != null) {
          await settings.write(
            SettingKeys.productStartChoice,
            answers2.productStart!.name,
          );
        }
        services = resolved;
      }

      // Finishing ends setup; it does NOT complete every step. Skipped
      // steps stay skipped and resumable from the Home card (§9.6).
      _state = _state.markFinished();
      await _persistQuietly();
      notifyListeners();
      return true;
    } catch (_) {
      // Bootstrap failure keeps prior state and allows a safe retry; no
      // partial demo/success state is ever shown (onboarding §9.7).
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
