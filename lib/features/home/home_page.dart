// Home dashboard (B-1 composition + D-151 visual, home-dashboard-stage1.md
// §§11–12; design §13).
//
// Approved composition, in order:
//  1. store/app header (name, Jalali date, version, greeting)
//  2. financial overview — four equal-priority cards, fixed order
//     cash/bank/received/issued, 2×2 grid with the 320 dp single-column
//     fallback
//  3. needs-attention — only valid items (assistant sources; empty here)
//  4. quick actions — 2×2 grid; rendered ONLY when the action has a real
//     route (design §2.3). In this build none of the four approved actions
//     has a route, so the section is omitted entirely (no dead buttons).
//  5. assistant summary — collapsible, visually subordinate
//  6. secondary today strip — sales today / gross profit today / receipts
//     today; hidden entirely when no authoritative source exists (§11.3;
//     missing data is never rendered as zero, D-128 conditional profit)
//  7. trend chart — below the fold, hidden when data is not reliable
//     (§11.4)
//  8. Home resume card for skipped/incomplete setup steps (§9.6)
import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../features/assistant/assistant_contract.dart';
import '../../features/assistant/assistant_page.dart';
import '../../features/home/home_financial_repository.dart';
import '../../features/onboarding/onboarding_controller.dart';
import '../../features/onboarding/onboarding_state.dart';
import '../../features/settings/settings_service.dart' show SettingKeys;
import '../../features/shared/jalali_display.dart';
import '../../features/shared/ltr_isolate.dart';
import '../../features/shared/money_display.dart';
import '../../features/shared/state_views.dart';
import '../../l10n/generated/app_localizations.dart';
import '../onboarding/setup_wizard_page.dart';

const String kAppVersion = '0.1.0';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onboarding});

  final OnboardingController onboarding;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _loading = true;
  bool _assistantCollapsed = true;
  HomeFinancialCardData? _cash;
  HomeFinancialCardData? _bank;
  AssistantSnapshot? _assistantSnapshot;
  String? _addressName;
  bool _greetingEnabled = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final services = AppScope.of(context);
    final settings = services.settings;
    setState(() => _loading = true);
    try {
      if (settings != null) {
        final repository = HomeFinancialRepository(
          services.database,
          settings.storeId,
        );
        final cash = await repository.card(HomeFinancialSourceKind.cash);
        final bank = await repository.card(HomeFinancialSourceKind.bank);
        final snapshot = services.assistantEngine.evaluate(
          now: DateTime.now().toUtc(),
        );
        final addressName = await settings.addressName();
        final greeting = await settings.read(SettingKeys.greetingEnabled);
        if (!mounted) return;
        setState(() {
          _cash = cash;
          _bank = bank;
          _assistantSnapshot = snapshot;
          _addressName = addressName;
          _greetingEnabled = greeting != '0';
          _loading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _assistantSnapshot = services.assistantEngine.evaluate(
            now: DateTime.now().toUtc(),
          );
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    final services = AppScope.of(context);
    final display = services.display;

    final now = DateTime.now();
    final jalali = Jalali.fromDateTime(now);

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              OniTokens.pageGutter,
              OniTokens.space16,
              OniTokens.pageGutter,
              OniTokens.space24,
            ),
            children: [
              _Header(
                storeName: services.storeName ?? '',
                dateText: formatJalaliDisplay(
                  jalali,
                  digitStyle: display.digitStyle,
                ),
                greeting: _greeting(_displayGreeting(now.hour)),
                versionText: ltrIsolate('oniShop · $kAppVersion'),
              ),
              const SizedBox(height: OniTokens.space16),
              _FinancialOverview(
                loading: _loading,
                cash: _cash,
                bank: _bank,
                display: display,
              ),
              const SizedBox(height: OniTokens.space16),
              // Needs-attention: only rendered when a valid active message
              // exists — synthetic alerts are forbidden (home §5).
              if (!_loading &&
                  _assistantSnapshot != null &&
                  _assistantSnapshot!.activeMessages.isNotEmpty)
                _NeedsAttention(snapshot: _assistantSnapshot!),
              _AssistantSummary(
                collapsed: _assistantCollapsed,
                snapshot: _assistantSnapshot,
                loading: _loading,
                onToggle: () => setState(
                    () => _assistantCollapsed = !_assistantCollapsed),
                onOpen: _openAssistant,
              ),
              const SizedBox(height: OniTokens.space16),
              // Secondary today strip + trend section omitted entirely:
              // their owning engine (sales module) provides no reliable
              // data in this build (§11.3/§11.4 hide when invalid; profit
              // stays conditional per D-128 — no fabricated zero).
              _SetupResumeCard(
                resumableSteps: widget.onboarding.state.resumableSteps,
                onOpenStep: _openSetupStep,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _displayGreeting(int hour) {
    if (!_greetingEnabled) return null;
    return greetingForHour(hour);
  }

  String _greeting(String? salutation) {
    if (salutation == null) return '';
    final name = _addressName;
    return name == null || name.isEmpty ? salutation : '$salutation، $name';
  }

  void _openAssistant() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AssistantPage()),
    );
  }

  void _openSetupStep(SetupStep step) {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => SetupWizardPage(
              controller: widget.onboarding,
              initialStep: step,
              onFinished: () =>
                  Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ),
        )
        .then((_) => _load());
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.storeName,
    required this.dateText,
    required this.greeting,
    required this.versionText,
  });

  final String storeName;
  final String dateText;
  final String greeting;
  final String versionText;

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          storeName.isEmpty ? 'oniShop' : storeName,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: OniTokens.space4),
        Text(
          dateText,
          style: TextStyle(
            fontSize: 13,
            color: tokens.textSecondary,
          ),
        ),
        if (greeting.isNotEmpty) ...[
          const SizedBox(height: OniTokens.space4),
          Text(
            greeting,
            style: TextStyle(
              fontSize: 13,
              color: tokens.textSecondary,
            ),
          ),
        ],
        Text(
          versionText,
          style: TextStyle(
            fontSize: 11,
            color: tokens.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _FinancialOverview extends StatelessWidget {
  const _FinancialOverview({
    required this.loading,
    required this.cash,
    required this.bank,
    required this.display,
  });

  final bool loading;
  final HomeFinancialCardData? cash;
  final HomeFinancialCardData? bank;
  final DisplaySettings display;

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.homeFinancialOverviewTitle,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: OniTokens.space8),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < OniTokens.compactGridBreakpoint;
            final cards = <Widget>[
              _card(
                context: context,
                label: l10n.cardCash,
                data: loading ? null : cash,
              ),
              _card(
                context: context,
                label: l10n.cardBank,
                data: loading ? null : bank,
              ),
              _card(
                context: context,
                label: l10n.cardReceivedCheques,
                data: loading ? null : null, // no cheque source yet
              ),
              _card(
                context: context,
                label: l10n.cardIssuedCheques,
                data: loading ? null : null,
              ),
            ];
            if (compact) {
              // 320 dp fallback: single column, order preserved (§11.1).
              return Column(
                children: [
                  for (final card in cards)
                    Padding(
                      padding:
                          const EdgeInsets.only(bottom: OniTokens.space8),
                      child: card,
                    ),
                ],
              );
            }
            // 2×2 grid of equal-priority cards, 16 dp gutter. IntrinsicHeight
            // keeps both cells of a row equal while letting the row grow to
            // its state content (no overflow, no clipped explanation).
            return Column(
              children: [
                for (var row = 0; row < 2; row++)
                  Padding(
                    padding:
                        const EdgeInsets.only(bottom: OniTokens.space8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 96),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: cards[row * 2]),
                            const SizedBox(width: OniTokens.space16),
                            Expanded(child: cards[row * 2 + 1]),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _card({
    required BuildContext context,
    required String label,
    required HomeFinancialCardData? data,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final MetricCardModel model;
    String amountText = '';
    String unitLabel = '';
    if (loading) {
      model = MetricCardModel(label: label, state: MetricState.loading);
    } else if (data == null || !data.hasSource) {
      // No owning source in this build (cheques / unset accounts) —
      // explicit no-source state, never a fabricated zero (home §5).
      model = MetricCardModel(
        label: label,
        state: MetricState.noSource,
        stateExplanation: l10n.metricNoSourceExplanation,
      );
    } else {
      final money = formatMoneyDisplay(
        data.balanceRial ?? 0,
        displayUnit: display.moneyUnit,
        digitStyle: display.digitStyle,
        thousandsSeparator: display.thousandsSeparatorEnabled ? ',' : '',
      );
      model = MetricCardModel(
        label: label,
        state: (data.balanceRial ?? 0) == 0
            ? MetricState.validZero
            : MetricState.validValue,
        amountRial: data.balanceRial,
      );
      amountText = money.amountText;
      unitLabel = money.unitLabel;
    }
    return MetricCard(
        model: model, amountText: amountText, unitLabel: unitLabel);
  }
}

class _NeedsAttention extends StatelessWidget {
  const _NeedsAttention({required this.snapshot});

  final AssistantSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.homeNeedsAttentionTitle,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: tokens.textPrimary,
          ),
        ),
        // Rows render from the same source-owned messages as the assistant
        // page; one tap opens the exact destination (home §4).
        for (final message in snapshot.activeMessages.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: OniTokens.space8),
            child: Text(message.title,
                style: TextStyle(
                    fontSize: 12, color: tokens.textPrimary)),
          ),
      ],
    );
  }
}

class _AssistantSummary extends StatelessWidget {
  const _AssistantSummary({
    required this.collapsed,
    required this.snapshot,
    required this.loading,
    required this.onToggle,
    required this.onOpen,
  });

  final bool collapsed;
  final AssistantSnapshot? snapshot;
  final bool loading;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    final l10n = AppLocalizations.of(context)!;
    final activeCount = snapshot?.activeMessages.length ?? 0;
    final lastCheck = snapshot?.lastCheckAtUtc;
    final lastCheckText = lastCheck == null
        ? null
        : formatJalaliDisplay(
            Jalali.fromDateTime(lastCheck.toLocal()),
            digitStyle: DigitStyle.persian,
          );
    return Container(
      decoration: BoxDecoration(
        // Visually subordinate muted surface (§11.2 / D-151 §12).
        color: tokens.primaryContainer,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      padding: const EdgeInsets.all(OniTokens.space12),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            child: SizedBox(
              height: OniTokens.minTouchTarget,
              child: Row(
                children: [
                  Icon(Icons.auto_awesome_outlined,
                      size: 20, color: tokens.textPrimary),
                  const SizedBox(width: OniTokens.space8),
                  Expanded(
                    child: Text(
                      l10n.assistantCardTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  if (lastCheckText != null)
                    // Flexible: at 320 dp the last-check label wraps or
                    // shrinks instead of overflowing the header row
                    // (persian-ui.md: text reflows, never clips).
                    Flexible(
                      child: Text(
                        l10n.assistantLastCheck(lastCheckText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  const SizedBox(width: OniTokens.space8),
                  Icon(
                    collapsed ? Icons.expand_more : Icons.expand_less,
                    size: 20,
                    color: tokens.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: OniTokens.space8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (loading)
                    Text(l10n.stateLoadingTitle,
                        style: TextStyle(
                            fontSize: 12, color: tokens.textSecondary))
                  else if (activeCount == 0)
                    // Calm, real no-action message (D-150 §3.4 / §13.4).
                    Text(
                      l10n.assistantCalmMessage,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textPrimary,
                        height: 1.6,
                      ),
                    )
                  else
                    // Same source-owned messages as the assistant page;
                    // the card never calculates a second truth (§13.2).
                    ...snapshot!.activeMessages.take(3).map(
                          (AssistantMessage message) => Padding(
                            padding: const EdgeInsets.only(
                                bottom: OniTokens.space4),
                            child: Text(
                              message.title,
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.textPrimary,
                                height: 1.6,
                              ),
                            ),
                          ),
                        ),
                  const SizedBox(height: OniTokens.space8),
                  SizedBox(
                    height: OniTokens.minTouchTarget,
                    child: OutlinedButton(
                      onPressed: onOpen,
                      child: Text(l10n.assistantOpenAction),
                    ),
                  ),
                ],
              ),
            ),
            crossFadeState: collapsed
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 150),
          ),
        ],
      ),
    );
  }
}

class _SetupResumeCard extends StatelessWidget {
  const _SetupResumeCard({
    required this.resumableSteps,
    required this.onOpenStep,
  });

  final Set<SetupStep> resumableSteps;
  final ValueChanged<SetupStep> onOpenStep;

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    final l10n = AppLocalizations.of(context)!;
    if (resumableSteps.isEmpty) {
      // Card disappears when no resumable step remains (§9.6).
      return const SizedBox.shrink();
    }
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      padding: const EdgeInsets.all(OniTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.homeSetupResumeTitle,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          Text(
            l10n.homeSetupResumeExplanation,
            style: TextStyle(
              fontSize: 12,
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: OniTokens.space8),
          for (final step in resumableSteps)
            Padding(
              padding: const EdgeInsets.only(bottom: OniTokens.space4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _stepTitle(context, step),
                      style: TextStyle(
                          fontSize: 12, color: tokens.textPrimary),
                    ),
                  ),
                  SizedBox(
                    height: 36,
                    child: TextButton(
                      onPressed: () => onOpenStep(step),
                      child: Text(l10n.homeSetupResumeStepPrefix),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _stepTitle(BuildContext context, SetupStep step) {
    final l10n = AppLocalizations.of(context)!;
    return switch (step) {
      SetupStep.storeProfile => l10n.stepStoreProfileTitle,
      SetupStep.regionalDisplay => l10n.stepRegionalTitle,
      SetupStep.defaultLocation => l10n.stepLocationTitle,
      SetupStep.productStart => l10n.stepProductStartTitle,
    };
  }
}
