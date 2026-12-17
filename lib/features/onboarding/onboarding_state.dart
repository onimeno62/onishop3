// Onboarding / first-run state machine — pure Dart (no Flutter imports).
//
// Approved source: onboarding-stage1.md §§1–9 (WF/Beh under D-150) and
// product design §27; D-062/D-063 approve the optional, skippable demo
// path. The app-lock setup step (Step E) is deliberately ABSENT: register
// C-11 keeps app-lock UI blocked until the owner's security decision, and
// the execution package makes C-11 precedence explicit — no placeholder or
// dead app-lock flow is created here.
library;

/// Persisted first-run stage.
enum OnboardingStage { intro, demoChoice, setup, complete }

/// Guided setup steps (onboarding §4.6 / design §27 section 3), in the
/// approved order. Step E (optional app lock) is excluded per C-11.
enum SetupStep {
  storeProfile('storeProfile'),
  regionalDisplay('regionalDisplay'),
  defaultLocation('defaultLocation'),
  productStart('productStart');

  const SetupStep(this.id);
  final String id;

  static SetupStep fromId(String id) => values.firstWhere((s) => s.id == id,
      orElse: () => SetupStep.storeProfile);
}

/// Product-data starting choices (onboarding §9.5 step D): import from a
/// supported spreadsheet, add later, or start with an empty catalog.
enum ProductStartChoice { import, addLater, empty }

/// Answers captured by the wizard. Only valid, completed answers are kept;
/// skipping a step never fabricates a value (onboarding §9.7).
class OnboardingAnswers {
  const OnboardingAnswers({
    this.storeName,
    this.ownerName,
    this.addressName,
    this.currencyUnit,
    this.digitStyle,
    this.calendarDisplay,
    this.warehouseName,
    this.productStart,
  });

  final String? storeName;
  final String? ownerName;
  final String? addressName;
  final String? currencyUnit; // 'TOMAN' | 'RIAL'
  final String? digitStyle; // 'persian' | 'latin'
  final String? calendarDisplay; // 'jalali' | 'gregorian'
  final String? warehouseName;
  final ProductStartChoice? productStart;

  Map<String, Object?> toJson() => {
        if (storeName != null) 'storeName': storeName,
        if (ownerName != null) 'ownerName': ownerName,
        if (addressName != null) 'addressName': addressName,
        if (currencyUnit != null) 'currencyUnit': currencyUnit,
        if (digitStyle != null) 'digitStyle': digitStyle,
        if (calendarDisplay != null) 'calendarDisplay': calendarDisplay,
        if (warehouseName != null) 'warehouseName': warehouseName,
        if (productStart != null) 'productStart': productStart!.name,
      };

  static OnboardingAnswers fromJson(Map<String, Object?> json) =>
      OnboardingAnswers(
        storeName: json['storeName'] as String?,
        ownerName: json['ownerName'] as String?,
        addressName: json['addressName'] as String?,
        currencyUnit: json['currencyUnit'] as String?,
        digitStyle: json['digitStyle'] as String?,
        calendarDisplay: json['calendarDisplay'] as String?,
        warehouseName: json['warehouseName'] as String?,
        productStart: json['productStart'] == null
            ? null
            : ProductStartChoice.values.byName(json['productStart'] as String),
      );
}

/// Immutable onboarding state with explicit transitions.
class OnboardingState {
  const OnboardingState({
    required this.stage,
    this.completedSteps = const <SetupStep>{},
    this.skippedSteps = const <SetupStep>{},
    this.answers = const OnboardingAnswers(),
    this.version = 1,
  });

  static const int kCurrentVersion = 1;

  final OnboardingStage stage;
  final Set<SetupStep> completedSteps;
  final Set<SetupStep> skippedSteps;
  final OnboardingAnswers answers;
  final int version;

  /// First step that is neither completed nor skipped — the resume target
  /// after an interruption (onboarding §9.7). Skipped steps stay resumable
  /// through the Home card, not by silently re-entering the wizard.
  SetupStep? get firstIncompleteStep {
    for (final step in SetupStep.values) {
      if (!completedSteps.contains(step) && !skippedSteps.contains(step)) {
        return step;
      }
    }
    return null;
  }

  /// Steps still resumable after finishing (skipped or incomplete).
  Set<SetupStep> get resumableSteps =>
      SetupStep.values.where((s) => !completedSteps.contains(s)).toSet();

  /// The store profile (store name) is the one step required to finish:
  /// bootstrap needs it, and design §20.1 makes the store name required.
  /// Finish stays available after a completed finish too (`complete`
  /// stage): resuming a skipped step from the Home card must remain
  /// finishable, and the idempotent bootstrap changes nothing (§9.6).
  bool get canFinish => completedSteps.contains(SetupStep.storeProfile);

  OnboardingState withStage(OnboardingStage stage) => OnboardingState(
        stage: stage,
        completedSteps: completedSteps,
        skippedSteps: skippedSteps,
        answers: answers,
      );

  OnboardingState markCompleted(SetupStep step, {OnboardingAnswers? answers}) {
    return OnboardingState(
      stage: stage,
      completedSteps: {...completedSteps, step},
      skippedSteps: <SetupStep>{...skippedSteps}..remove(step),
      answers: answers ?? this.answers,
    );
  }

  OnboardingState markSkipped(SetupStep step) {
    return OnboardingState(
      stage: stage,
      completedSteps: completedSteps,
      // Skipping never marks the step completed (§1/§9.7).
      skippedSteps: {...skippedSteps, step},
      answers: answers,
    );
  }

  /// Setup finished: the shell is entered with the real store. Finishing
  /// is NOT completing every step (§9.5/§9.6, D-062/D-063): skipped steps
  /// stay skipped and remain resumable from the Home card until each is
  /// actually completed; a skipped step is never presented as complete.
  OnboardingState markFinished() => OnboardingState(
        stage: OnboardingStage.complete,
        completedSteps: completedSteps,
        skippedSteps: skippedSteps,
        answers: answers,
      );

  Map<String, Object?> toJson() => {
        'v': version,
        'stage': stage.name,
        'completedSteps': completedSteps.map((s) => s.id).toList(),
        'skippedSteps': skippedSteps.map((s) => s.id).toList(),
        'answers': answers.toJson(),
      };

  static OnboardingState fromJson(Map<String, Object?> json) {
    final stageName = (json['stage'] as String?) ?? 'intro';
    final stage =
        OnboardingStage.values.where((s) => s.name == stageName).firstOrNull ??
            OnboardingStage.intro;
    List<SetupStep> parseSteps(Object? raw) => ((raw as List?) ?? const [])
        .map((e) => SetupStep.fromId(e as String))
        .toList();
    return OnboardingState(
      stage: stage,
      version: (json['v'] as int?) ?? kCurrentVersion,
      completedSteps: parseSteps(json['completedSteps']).toSet(),
      skippedSteps: parseSteps(json['skippedSteps']).toSet(),
      answers: OnboardingAnswers.fromJson(
        ((json['answers'] as Map?) ?? const {}).cast<String, Object?>(),
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
