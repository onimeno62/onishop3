// App launch and recovery (onboarding-stage1.md §§4.1/9.1, design §27).
//
// The launch gate distinguishes first launch, returning launch,
// interrupted setup recovery and initialization failure. Initialization
// failure preserves existing data, offers a non-destructive retry, and
// never reveals internal exception text (§9.1 behavior). The gate OWNS the
// opened database from the moment the opener succeeds and hands it over
// ONLY with a successful resolve: every other exit path (resolve failure,
// mid-flight unmount) releases it exactly once, and a release failure is
// diagnostic-only — it never masks the primary error. The splash shows
// only REAL progress (indeterminate, phase label) — fabricated percentages
// are forbidden.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/app_services.dart';
import '../../app/theme/theme_controller.dart';
import '../../core/database/app_database.dart';
import '../../features/assistant/assistant_registry.dart';
import '../../features/onboarding/onboarding_persistence.dart';
import '../../features/onboarding/onboarding_state.dart';
import '../../l10n/generated/app_localizations.dart';
import 'launch_root.dart';

/// Abstraction so tests can drive the gate without path_provider.
typedef DatabaseOpener = Future<OpenedDatabase> Function();

/// Abstraction so tests can fail the resolve step after a successful
/// open (the same seam [DatabaseOpener] gives for the open step).
typedef LaunchResolver = Future<LaunchResult> Function({
  required AppDatabase database,
  required ThemeController theme,
});

Future<OpenedDatabase> defaultDatabaseOpener() async {
  final dir = await getApplicationDocumentsDirectory();
  return AppDatabase.open(
      File('${dir.path}${Platform.pathSeparator}onishop.db'));
}

enum LaunchPhase { initializing, ready, failed }

enum LaunchDestination { onboardingIntro, onboardingResume, shell }

class LaunchResult {
  const LaunchResult({
    required this.destination,
    required this.services,
    this.onboardingState,
  });

  final LaunchDestination destination;
  final AppServices services;
  final OnboardingState? onboardingState;
}

/// Resolves the launch path from the real persisted state. Pure logic —
/// unit-testable; the widget below only renders it.
Future<LaunchResult> resolveLaunch({
  required AppDatabase database,
  required ThemeController theme,
}) async {
  // Any store in the database means a bootstrap completed at some point;
  // the store id metadata is written in the same transaction, so a crash
  // between them cannot leave a half-created store.
  final services = await AppServices.resolveForStore(
    database: database,
    theme: theme,
  );
  final persistence = services?.onboarding ?? OnboardingPersistence(database);
  final state = await persistence.load();
  if (services != null) {
    // Returning launch: setup finished. Defensive completion for state
    // written before the finish flag landed.
    final resolved = state?.stage == OnboardingStage.complete
        ? state!
        : (state ?? const OnboardingState(stage: OnboardingStage.intro))
            .withStage(OnboardingStage.complete);
    return LaunchResult(
      destination: LaunchDestination.shell,
      services: services,
      onboardingState: resolved,
    );
  }
  // First run: destination follows the persisted progress (§9.1: an
  // interrupted first-run flow resumes at the first incomplete step).
  final firstRunServices = AppServices(
    database: database,
    onboarding: persistence,
    assistantEngine: buildAssistantEngine(),
    theme: theme,
  );
  if (state == null) {
    return LaunchResult(
      destination: LaunchDestination.onboardingIntro,
      services: firstRunServices,
    );
  }
  return LaunchResult(
    destination: state.stage == OnboardingStage.intro
        ? LaunchDestination.onboardingIntro
        : LaunchDestination.onboardingResume,
    services: firstRunServices,
    onboardingState: state,
  );
}

/// Gate widget: splash → resolved destination, with a safe retry on
/// failure. Never resets or clears data (§9.1: no destructive default).
class LaunchGate extends StatefulWidget {
  const LaunchGate({
    super.key,
    required this.theme,
    this.opener = defaultDatabaseOpener,
    this.resolver = resolveLaunch,
  });

  /// The app's single appearance-mode controller (D-055/D-154); bound to
  /// persisted settings as soon as the store exists.
  final ThemeController theme;

  final DatabaseOpener opener;

  /// The launch resolver (defaults to [resolveLaunch]); injectable so
  /// tests can drive the opener-success / resolve-failure path.
  final LaunchResolver resolver;

  /// Releases the gate's ownership of the opened database after a failed
  /// or discarded launch attempt (resolve failure, or the gate left the
  /// tree before the result could render).
  ///
  /// The PRIMARY launch error always wins (§9.1): if the close below fails
  /// too, that cleanup failure is only recorded as a diagnostic debug print
  /// — it never replaces the primary error, never escapes this method and
  /// never reaches the UI, which keeps showing the localized, non-technical
  /// failure text.
  @visibleForTesting
  static Future<void> releaseAfterFailure(
    Future<void> Function() closeDatabase, {
    Object? primaryError,
    StackTrace? primaryStack,
  }) async {
    try {
      await closeDatabase();
    } catch (cleanupError, cleanupStack) {
      debugPrint(
        'LaunchGate: closing the database during launch cleanup failed; the '
        'primary launch error stays authoritative and this cleanup failure is '
        'diagnostic-only (§9.1: no internal error text in the UI).\n'
        '  cleanup error: $cleanupError\n'
        '  cleanup stack:\n$cleanupStack\n'
        '  primary error: $primaryError\n'
        '  primary stack:\n${primaryStack ?? StackTrace.empty}',
      );
    }
  }

  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate> {
  LaunchPhase _phase = LaunchPhase.initializing;
  LaunchResult? _result;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    setState(() {
      _phase = LaunchPhase.initializing;
    });
    final theme = widget.theme;
    // Database ownership (§9.1): the gate owns the opened database from
    // the moment [LaunchGate.opener] succeeds and hands it over ONLY when
    // the resolve completed and the result is rendered into LaunchRoot.
    // Every other exit path releases it exactly once below — no double
    // close, no leak.
    OpenedDatabase? opened;
    try {
      opened = await widget.opener();
      final result = await widget.resolver(
        database: opened.database,
        theme: theme,
      );
      if (!mounted) {
        // The gate left the tree before the result could render: nothing
        // can own the database after this point, so release it here. A
        // close failure is diagnostic-only; nothing can surface it (no
        // setState after dispose).
        await _releaseOwnership(opened);
        return;
      }
      setState(() {
        _result = result;
        _phase = LaunchPhase.ready;
      });
    } catch (error, stack) {
      // The open itself succeeded but a later step failed: the gate still
      // owns the database, so release it BEFORE reporting the failure
      // phase. The resolve error above stays authoritative; a close
      // failure is recorded, never swapped for it (§9.1).
      final owned = opened;
      if (owned != null) {
        await _releaseOwnership(
          owned,
          primaryError: error,
          primaryStack: stack,
        );
      }
      if (!mounted) return;
      setState(() {
        // Internal error text is intentionally NOT shown (§9.1).
        _phase = LaunchPhase.failed;
      });
    }
  }

  /// Releases the gate's ownership of [opened] on a failed or discarded
  /// launch path (see [LaunchGate.releaseAfterFailure]).
  Future<void> _releaseOwnership(
    OpenedDatabase opened, {
    Object? primaryError,
    StackTrace? primaryStack,
  }) =>
      LaunchGate.releaseAfterFailure(
        opened.database.close,
        primaryError: primaryError,
        primaryStack: primaryStack,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (_phase) {
      case LaunchPhase.initializing:
        return _LaunchSplash(
          title: l10n.launchPreparing,
          explanation: l10n.launchChecking,
        );
      case LaunchPhase.failed:
        return _LaunchFailure(
          title: l10n.launchErrorTitle,
          explanation: l10n.launchErrorExplanation,
          retryLabel: l10n.retryAction,
          onRetry: _initialize,
        );
      case LaunchPhase.ready:
        return LaunchRoot(result: _result!);
    }
  }
}

class _LaunchSplash extends StatelessWidget {
  const _LaunchSplash({required this.title, required this.explanation});

  final String title;
  final String explanation;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: tokens.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.storefront_outlined, size: 48, color: tokens.primary),
            const SizedBox(height: 24),
            Text(title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: tokens.onSurface,
                )),
            const SizedBox(height: 8),
            Text(explanation,
                style: TextStyle(
                  fontSize: 13,
                  color: tokens.onSurfaceVariant,
                )),
            const SizedBox(height: 24),
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          ],
        ),
      ),
    );
  }
}

class _LaunchFailure extends StatelessWidget {
  const _LaunchFailure({
    required this.title,
    required this.explanation,
    required this.retryLabel,
    required this.onRetry,
  });

  final String title;
  final String explanation;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: tokens.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: tokens.error),
            const SizedBox(height: 16),
            Text(title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: tokens.onSurface,
                )),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                explanation,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: tokens.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(retryLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
