// DS-6 shared state patterns (design-system-stage1.md §6) and the metric
// card states required by home-dashboard-stage1.md §5.
//
// Rule: a status is never communicated by color alone — every state pairs
// an icon with an explicit Persian label/explanation (D-146/D-149).
import 'package:flutter/material.dart';

import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// The DS-6 shared presentation states used across shell surfaces.
enum SharedStateKind {
  loading,
  empty,
  offline,
  error,
  disabled,
}

/// Full-width shared state block with icon + label + optional explanation
/// and optional retry action (never a destructive default).
class StateMessageView extends StatelessWidget {
  const StateMessageView({
    super.key,
    required this.kind,
    required this.title,
    this.explanation,
    this.actionLabel,
    this.onAction,
  });

  final SharedStateKind kind;
  final String title;
  final String? explanation;
  final String? actionLabel;
  final VoidCallback? onAction;

  IconData get _icon => switch (kind) {
        SharedStateKind.loading => Icons.hourglass_empty,
        SharedStateKind.empty => Icons.inbox_outlined,
        SharedStateKind.offline => Icons.cloud_off_outlined,
        SharedStateKind.error => Icons.error_outline,
        SharedStateKind.disabled => Icons.block_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OniTokens.space16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 32, color: tokens.textSecondary),
          const SizedBox(height: OniTokens.space8),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              )),
          if (explanation != null) ...[
            const SizedBox(height: OniTokens.space4),
            Text(
              explanation!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: OniTokens.space12),
            SizedBox(
              height: OniTokens.minTouchTarget,
              child: TextButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh, size: 20),
                label: Text(actionLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Presentation state of one metric card (home §5 state coverage).
///
/// The states are deliberately distinct: a loading skeleton never looks
/// like a valid zero and missing data is never rendered as zero.
enum MetricState {
  /// First data load: compact skeleton, no fabricated numbers.
  loading,

  /// Authoritative zero: explicit zero, distinct from missing data.
  validZero,

  /// A real value read from the owning source.
  validValue,

  /// No account/source configured: guidance, never zero.
  noSource,

  /// Offline/stale: show the last known value with an explicit staleness
  /// label and last-update time.
  stale,

  /// Privacy masking enabled: amount hidden, metric identity kept.
  masked,

  /// Source error: retry offered; never substituted with zero.
  error,
}

/// View model for one financial overview card (home §11.1: fixed order
/// cash, bank, received uncleared cheques, issued uncleared cheques).
class MetricCardModel {
  const MetricCardModel({
    required this.label,
    required this.state,
    this.amountRial,
    this.stateExplanation,
    this.lastUpdateLabel,
  });

  final String label;
  final MetricState state;

  /// Integer Rial value; present only for validValue/validZero/stale.
  final int? amountRial;

  final String? stateExplanation;
  final String? lastUpdateLabel;
}

/// One financial metric card: 2×2 grid cell with equal priority, thin
/// border, restrained elevation, amount + currency unit (D-151 §12).
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.model,
    required this.amountText,
    required this.unitLabel,
    this.onTap,
  });

  final MetricCardModel model;
  final String amountText;
  final String unitLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    final l10n = AppLocalizations.of(context)!;
    final card = Container(
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(_semanticIcon, size: 18, color: tokens.textSecondary),
              const SizedBox(width: OniTokens.space4),
              Expanded(
                child: Text(
                  model.label,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: OniTokens.space8),
          switch (model.state) {
            MetricState.loading => _Skeleton(tokens: tokens),
            MetricState.validValue ||
            MetricState.validZero ||
            MetricState.stale =>
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: amountText,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const WidgetSpan(child: SizedBox(width: 4)),
                    TextSpan(
                      text: unitLabel,
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            MetricState.noSource => Text(
                l10n.metricNoSourceShort,
                style: TextStyle(
                  color: tokens.textSecondary,
                  fontSize: 12,
                ),
              ),
            MetricState.masked => Row(
                children: [
                  Icon(Icons.visibility_off_outlined,
                      size: 16, color: tokens.textSecondary),
                  const SizedBox(width: OniTokens.space4),
                  Text(
                    l10n.metricMaskedShort,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            MetricState.error => Row(
                children: [
                  Icon(Icons.error_outline, size: 16, color: tokens.danger),
                  const SizedBox(width: OniTokens.space4),
                  Text(
                    l10n.stateErrorTitle,
                    style: TextStyle(
                      color: tokens.danger,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
          },
          if (model.state == MetricState.stale &&
              model.lastUpdateLabel != null) ...[
            const SizedBox(height: OniTokens.space4),
            Text(
              model.lastUpdateLabel!,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 10,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (model.stateExplanation != null &&
              (model.state == MetricState.noSource ||
                  model.state == MetricState.error)) ...[
            const SizedBox(height: OniTokens.space4),
            Text(
              model.stateExplanation!,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 10,
                height: 1.5,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
    // Only cards with a real destination are tappable (more-menu §7:
    // a destination without a real route is never presented as active).
    final onTap = this.onTap;
    if (onTap == null) return card;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        child: card,
      ),
    );
  }

  IconData get _semanticIcon => switch (model.label) {
        _ => Icons.account_balance_wallet_outlined,
      };
}

/// Restrained loading skeleton that preserves card geometry (home §12).
class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.tokens});

  final OniTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      width: 96,
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
      ),
    );
  }
}
