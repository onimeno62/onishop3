// Guided setup wizard (onboarding §§4.6–4.7/9.5–9.6/10.6, design §27 §3).
//
// Approved frame: compact title/progress header, one step title + short
// explanation, the step's fields, fixed bottom Back/Continue/Skip area.
// Step E (optional app lock) is intentionally absent: C-11 blocks any
// app-lock setup UI until the owner's security decision, and the execution
// package gives C-11 precedence over the onboarding step — no placeholder,
// no dead button.
//
// Persistence rules: completed answers are saved on every transition;
// skipping keeps the step resumable without fabricating a value; resume
// starts at the first incomplete step (skipped steps stay reachable via
// the Home resume card).
import 'package:flutter/material.dart';

import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import 'onboarding_controller.dart';
import 'onboarding_state.dart';

class SetupWizardPage extends StatefulWidget {
  const SetupWizardPage({
    super.key,
    required this.controller,
    required this.onFinished,
    this.initialStep,
  });

  final OnboardingController controller;
  final VoidCallback onFinished;

  /// Focused entry (Home resume card opens the exact step).
  final SetupStep? initialStep;

  @override
  State<SetupWizardPage> createState() => _SetupWizardPageState();
}

class _SetupWizardPageState extends State<SetupWizardPage> {
  static const List<SetupStep> _steps = SetupStep.values;

  late int _index;
  OnboardingAnswers _answers = const OnboardingAnswers();

  @override
  void initState() {
    super.initState();
    _answers = widget.controller.state.answers;
    final focused = widget.initialStep;
    _index = focused != null
        ? _steps.indexOf(focused)
        : _steps.indexOf(
            widget.controller.state.firstIncompleteStep ?? _steps.first);
    if (_index < 0) _index = 0;
  }

  SetupStep get _currentStep => _steps[_index];

  void _persist({required bool skipped}) {
    widget.controller.saveStepAnswer(
      answers: _answers,
      step: _currentStep,
      skipped: skipped,
    );
    _answers = widget.controller.state.answers;
  }

  void _advance({required bool skipped}) {
    _persist(skipped: skipped);
    if (_index < _steps.length) {
      setState(() => _index = _index + 1);
    }
  }

  void _back() {
    if (_index == 0) return;
    setState(() => _index = _index - 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final controller = widget.controller;
    final isSummary = _index == _steps.length;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          l10n.setupTitle,
          style: TextStyle(color: tokens.textPrimary, fontSize: 18),
        ),
        actions: [
          if (!isSummary)
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                  vertical: OniTokens.space8, horizontal: OniTokens.space12),
              child: TextButton(
                onPressed: () => _advance(skipped: true),
                child: Text(l10n.wizardSkip),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: OniTokens.space16),
              child: Row(
                children: [
                  Text(
                    isSummary
                        ? l10n.wizardSummaryTitle
                        : l10n.setupStepOf(_index + 1, _steps.length),
                    style: TextStyle(
                      fontSize: 12,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(width: OniTokens.space12),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (_index + (isSummary ? 1 : 0)) /
                          (_steps.length + 1),
                      minHeight: 4,
                      borderRadius:
                          BorderRadius.circular(OniTokens.radiusControl),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(OniTokens.space16),
                child: isSummary
                    ? _SummaryContent(
                        controller: controller,
                        answers: _answers,
                      )
                    : switch (_currentStep) {
                        SetupStep.storeProfile => _StoreProfileStep(
                            answers: _answers,
                            onChanged: (answers) =>
                                setState(() => _answers = answers),
                          ),
                        SetupStep.regionalDisplay => _RegionalStep(
                            answers: _answers,
                            onChanged: (answers) =>
                                setState(() => _answers = answers),
                          ),
                        SetupStep.defaultLocation => _LocationStep(
                            answers: _answers,
                            onChanged: (answers) =>
                                setState(() => _answers = answers),
                          ),
                        SetupStep.productStart => _ProductStartStep(
                            answers: _answers,
                            onChanged: (answers) =>
                                setState(() => _answers = answers),
                          ),
                      },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(OniTokens.space16),
              child: Row(
                children: [
                  TextButton(
                    onPressed: _index == 0 ? null : _back,
                    child: Text(l10n.wizardBack),
                  ),
                  const Spacer(),
                  if (isSummary)
                    FilledButton(
                      // Finish requires the completed store profile.
                      onPressed: controller.state.canFinish && !controller.busy
                          ? _finish
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize:
                            const Size(160, OniTokens.minTouchTarget),
                      ),
                      child: controller.busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2),
                            )
                          : Text(l10n.wizardFinish),
                    )
                  else
                    FilledButton(
                      onPressed: _canContinue
                          ? () => _advance(skipped: false)
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize:
                            const Size(120, OniTokens.minTouchTarget),
                      ),
                      child: Text(l10n.wizardContinue),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _canContinue {
    switch (_currentStep) {
      case SetupStep.storeProfile:
        return _answers.storeName?.trim().isNotEmpty == true;
      default:
        return true;
    }
  }

  Future<void> _finish() async {
    final ok = await widget.controller.finishSetup();
    if (ok && mounted) {
      widget.onFinished();
    }
  }
}

// ---------------------------------------------------------------------------
// Step A — store profile
// ---------------------------------------------------------------------------

class _StoreProfileStep extends StatelessWidget {
  const _StoreProfileStep({required this.answers, required this.onChanged});

  final OnboardingAnswers answers;
  final ValueChanged<OnboardingAnswers> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.stepStoreProfileTitle,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary)),
        const SizedBox(height: OniTokens.space4),
        Text(l10n.stepStoreProfileExplanation,
            style: TextStyle(
                fontSize: 13, color: tokens.textSecondary, height: 1.6)),
        const SizedBox(height: OniTokens.space16),
        TextFormField(
          initialValue: answers.storeName ?? '',
          decoration: InputDecoration(
            labelText: l10n.storeNameLabel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            ),
          ),
          onChanged: (value) => onChanged(
            OnboardingAnswers(
              storeName: value,
              ownerName: answers.ownerName,
              addressName: answers.addressName,
              currencyUnit: answers.currencyUnit,
              digitStyle: answers.digitStyle,
              calendarDisplay: answers.calendarDisplay,
              warehouseName: answers.warehouseName,
              productStart: answers.productStart,
            ),
          ),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) => (value == null || value.trim().isEmpty)
              ? l10n.storeNameRequired
              : null,
        ),
        const SizedBox(height: OniTokens.space12),
        TextFormField(
          initialValue: answers.ownerName ?? '',
          decoration: InputDecoration(
            labelText: l10n.ownerNameLabel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            ),
          ),
          onChanged: (value) => onChanged(
            OnboardingAnswers(
              storeName: answers.storeName,
              ownerName: value,
              addressName: answers.addressName,
              currencyUnit: answers.currencyUnit,
              digitStyle: answers.digitStyle,
              calendarDisplay: answers.calendarDisplay,
              warehouseName: answers.warehouseName,
              productStart: answers.productStart,
            ),
          ),
        ),
        const SizedBox(height: OniTokens.space12),
        TextFormField(
          initialValue: answers.addressName ?? '',
          decoration: InputDecoration(
            labelText: l10n.addressNameLabel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            ),
          ),
          onChanged: (value) => onChanged(
            OnboardingAnswers(
              storeName: answers.storeName,
              ownerName: answers.ownerName,
              addressName: value,
              currencyUnit: answers.currencyUnit,
              digitStyle: answers.digitStyle,
              calendarDisplay: answers.calendarDisplay,
              warehouseName: answers.warehouseName,
              productStart: answers.productStart,
            ),
          ),
        ),
        const SizedBox(height: OniTokens.space16),
        // Store type: no profile catalog exists in this build, so the
        // control is presented as unavailable WITH its reason instead of
        // implying a selectable profile (onboarding §9.3/§9.5).
        _UnavailableRow(
          tokens: tokens,
          title: l10n.storeTypeLabel,
          value: l10n.storeTypeValueUnset,
          reason: l10n.storeTypeUnavailableReason,
        ),
      ],
    );
  }
}

/// DS-6 disabled row with an explicit reason (never a silent fake field).
class _UnavailableRow extends StatelessWidget {
  const _UnavailableRow({
    required this.tokens,
    required this.title,
    required this.value,
    required this.reason,
  });

  final OniTokens tokens;
  final String title;
  final String value;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.block_outlined,
                  size: 16, color: tokens.textSecondary),
              const SizedBox(width: OniTokens.space8),
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary)),
              ),
              Text(value,
                  style: TextStyle(
                      fontSize: 12, color: tokens.textSecondary)),
            ],
          ),
          const SizedBox(height: OniTokens.space4),
          Text(reason,
              style: TextStyle(
                  fontSize: 11, color: tokens.textSecondary, height: 1.6)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step B — regional display
// ---------------------------------------------------------------------------

class _RegionalStep extends StatelessWidget {
  const _RegionalStep({required this.answers, required this.onChanged});

  final OnboardingAnswers answers;
  final ValueChanged<OnboardingAnswers> onChanged;

  void _set({
    String? currencyUnit,
    String? digitStyle,
    String? calendarDisplay,
  }) {
    onChanged(OnboardingAnswers(
      storeName: answers.storeName,
      ownerName: answers.ownerName,
      addressName: answers.addressName,
      currencyUnit: currencyUnit ?? answers.currencyUnit,
      digitStyle: digitStyle ?? answers.digitStyle,
      calendarDisplay: calendarDisplay ?? answers.calendarDisplay,
      warehouseName: answers.warehouseName,
      productStart: answers.productStart,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.stepRegionalTitle,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary)),
        const SizedBox(height: OniTokens.space16),
        _RadioRow(
          tokens: tokens,
          title: l10n.currencyLabel,
          options: [
            (l10n.currencyToman, 'TOMAN'),
            (l10n.currencyRial, 'RIAL'),
          ],
          selected: answers.currencyUnit ?? 'TOMAN',
          onSelect: (v) => _set(currencyUnit: v),
        ),
        const SizedBox(height: OniTokens.space12),
        _RadioRow(
          tokens: tokens,
          title: l10n.digitsLabel,
          options: [
            (l10n.digitsPersian, 'persian'),
            (l10n.digitsLatin, 'latin'),
          ],
          selected: answers.digitStyle ?? 'persian',
          onSelect: (v) => _set(digitStyle: v),
        ),
        const SizedBox(height: OniTokens.space12),
        _RadioRow(
          tokens: tokens,
          title: l10n.calendarLabel,
          options: [
            (l10n.calendarJalali, 'jalali'),
            (l10n.calendarGregorian, 'gregorian'),
          ],
          selected: answers.calendarDisplay ?? 'jalali',
          onSelect: (v) => _set(calendarDisplay: v),
        ),
        const SizedBox(height: OniTokens.space12),
        // Language: the approved control exists, but English UI strings are
        // not shipped in this build — the unavailable option is disabled
        // WITH its reason instead of pretending to work (§4.2 rule 9.7).
        Container(
          padding: const EdgeInsets.all(OniTokens.space12),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            border: Border.all(color: tokens.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.languageLabel,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary)),
              const SizedBox(height: OniTokens.space4),
              Row(
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 16, color: tokens.primary),
                  const SizedBox(width: OniTokens.space8),
                  Text(l10n.languagePersian,
                      style: TextStyle(
                          fontSize: 13, color: tokens.textPrimary)),
                  const Spacer(),
                  Text(l10n.languageEnglish,
                      style: TextStyle(
                          fontSize: 12, color: tokens.textSecondary)),
                ],
              ),
              const SizedBox(height: OniTokens.space4),
              Text(l10n.languageEnglishDisabledReason,
                  style: TextStyle(
                      fontSize: 11,
                      color: tokens.textSecondary,
                      height: 1.6)),
            ],
          ),
        ),
        const SizedBox(height: OniTokens.space16),
        Text(l10n.noteStorageRial,
            style: TextStyle(
                fontSize: 11, color: tokens.textSecondary, height: 1.6)),
        const SizedBox(height: OniTokens.space4),
        Text(l10n.noteCalendarNoRewrite,
            style: TextStyle(
                fontSize: 11, color: tokens.textSecondary, height: 1.6)),
      ],
    );
  }
}

/// Single-select radio row group (approved D-154 §14.14 pattern: native
/// single-select list, selected value carries a non-color check).
class _RadioRow extends StatelessWidget {
  const _RadioRow({
    required this.tokens,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final OniTokens tokens;
  final String title;
  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary)),
          const SizedBox(height: OniTokens.space4),
          RadioGroup<String>(
            groupValue: selected,
            onChanged: (v) => v == null ? null : onSelect(v),
            child: Column(
              children: [
                for (final option in options)
                  SizedBox(
                    height: OniTokens.minTouchTarget,
                    child: RadioListTile<String>(
                      value: option.$2,
                      title: Text(option.$1,
                          style: TextStyle(
                              fontSize: 13, color: tokens.textPrimary)),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step C — default inventory location
// ---------------------------------------------------------------------------

class _LocationStep extends StatelessWidget {
  const _LocationStep({required this.answers, required this.onChanged});

  final OnboardingAnswers answers;
  final ValueChanged<OnboardingAnswers> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.stepLocationTitle,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary)),
        const SizedBox(height: OniTokens.space16),
        TextFormField(
          initialValue: answers.warehouseName ?? l10n.locationDefaultName,
          decoration: InputDecoration(
            labelText: l10n.locationDefaultLabel,
            helperText: l10n.locationNote,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            ),
          ),
          onChanged: (value) => onChanged(OnboardingAnswers(
            storeName: answers.storeName,
            ownerName: answers.ownerName,
            addressName: answers.addressName,
            currencyUnit: answers.currencyUnit,
            digitStyle: answers.digitStyle,
            calendarDisplay: answers.calendarDisplay,
            warehouseName: value,
            productStart: answers.productStart,
          )),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Step D — product data starting point
// ---------------------------------------------------------------------------

class _ProductStartStep extends StatelessWidget {
  const _ProductStartStep({required this.answers, required this.onChanged});

  final OnboardingAnswers answers;
  final ValueChanged<OnboardingAnswers> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.stepProductStartTitle,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary)),
        const SizedBox(height: OniTokens.space16),
        // Import option: presented but disabled WITH reason — the import
        // validation/commit domain is not implemented in this build and
        // entering import details here is out of scope.
        _UnavailableRow(
          tokens: tokens,
          title: l10n.productStartImport,
          value: l10n.offOption,
          reason: l10n.productStartImportUnavailableReason,
        ),
        const SizedBox(height: OniTokens.space12),
        _ChoiceTile(
          tokens: tokens,
          label: l10n.productStartAddLater,
          selected: answers.productStart == ProductStartChoice.addLater,
          onTap: () => onChanged(OnboardingAnswers(
            storeName: answers.storeName,
            ownerName: answers.ownerName,
            addressName: answers.addressName,
            currencyUnit: answers.currencyUnit,
            digitStyle: answers.digitStyle,
            calendarDisplay: answers.calendarDisplay,
            warehouseName: answers.warehouseName,
            productStart: ProductStartChoice.addLater,
          )),
        ),
        const SizedBox(height: OniTokens.space8),
        _ChoiceTile(
          tokens: tokens,
          label: l10n.productStartEmpty,
          selected: answers.productStart == ProductStartChoice.empty,
          onTap: () => onChanged(OnboardingAnswers(
            storeName: answers.storeName,
            ownerName: answers.ownerName,
            addressName: answers.addressName,
            currencyUnit: answers.currencyUnit,
            digitStyle: answers.digitStyle,
            calendarDisplay: answers.calendarDisplay,
            warehouseName: answers.warehouseName,
            productStart: ProductStartChoice.empty,
          )),
        ),
        const SizedBox(height: OniTokens.space16),
        Text(l10n.productStartNote,
            style: TextStyle(
                fontSize: 11, color: tokens.textSecondary, height: 1.6)),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.tokens,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final OniTokens tokens;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? tokens.primaryContainer : tokens.surface,
      borderRadius: BorderRadius.circular(OniTokens.radiusControl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            border: Border.all(
                color: selected ? tokens.primary : tokens.border),
          ),
          constraints:
              const BoxConstraints(minHeight: OniTokens.minTouchTarget),
          padding: const EdgeInsets.symmetric(
              horizontal: OniTokens.space16, vertical: OniTokens.space12),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        color: tokens.textPrimary,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400)),
              ),
              Icon(
                selected
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                size: 20,
                color: selected ? tokens.primary : tokens.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Summary
// ---------------------------------------------------------------------------

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({required this.controller, required this.answers});

  final OnboardingController controller;
  final OnboardingAnswers answers;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final state = controller.state;
    final skipped = state.resumableSteps.toList();
    final currencyLabel = (answers.currencyUnit ?? 'TOMAN') == 'RIAL'
        ? l10n.currencyRial
        : l10n.currencyToman;
    final digitsLabel = (answers.digitStyle ?? 'persian') == 'latin'
        ? l10n.digitsLatin
        : l10n.digitsPersian;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.wizardSummaryTitle,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary)),
        const SizedBox(height: OniTokens.space16),
        Text(l10n.wizardSummarySavedValues,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary)),
        const SizedBox(height: OniTokens.space8),
        _SummaryRow(
            tokens: tokens,
            label: l10n.storeNameLabel,
            value: answers.storeName ?? '—'),
        if (answers.ownerName?.trim().isNotEmpty == true)
          _SummaryRow(
              tokens: tokens,
              label: l10n.ownerNameLabel,
              value: answers.ownerName!),
        _SummaryRow(
            tokens: tokens,
            label: l10n.currencyLabel,
            value: currencyLabel),
        _SummaryRow(
            tokens: tokens, label: l10n.digitsLabel, value: digitsLabel),
        _SummaryRow(
            tokens: tokens,
            label: l10n.locationDefaultLabel,
            value: answers.warehouseName?.trim().isNotEmpty == true
                ? answers.warehouseName!
                : l10n.locationDefaultName),
        const SizedBox(height: OniTokens.space16),
        Text(l10n.wizardSummarySkipped,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary)),
        const SizedBox(height: OniTokens.space8),
        if (skipped.isEmpty)
          Text(l10n.wizardSummaryNoSkipped,
              style: TextStyle(
                  fontSize: 12, color: tokens.textSecondary))
        else
          ...skipped.map((step) => Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: OniTokens.space4),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 16, color: tokens.textSecondary),
                    const SizedBox(width: OniTokens.space8),
                    Text(
                      switch (step) {
                        SetupStep.storeProfile =>
                          l10n.stepStoreProfileTitle,
                        SetupStep.regionalDisplay =>
                          l10n.stepRegionalTitle,
                        SetupStep.defaultLocation =>
                          l10n.stepLocationTitle,
                        SetupStep.productStart =>
                          l10n.stepProductStartTitle,
                      },
                      style: TextStyle(
                          fontSize: 12, color: tokens.textPrimary),
                    ),
                  ],
                ),
              )),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.tokens,
    required this.label,
    required this.value,
  });

  final OniTokens tokens;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OniTokens.space4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: TextStyle(
                    fontSize: 12, color: tokens.textSecondary)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary)),
          ),
        ],
      ),
    );
  }
}
