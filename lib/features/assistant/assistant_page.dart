// Dedicated Smart Assistant page (smart-assistant-stage1.md §§13–14,
// D-150/D-153).
//
// Single-column list with compact segmented category filters; each message
// row shows icon + title, reason, source and actual timestamp, with
// validity as a separate text label + icon (never color alone). The page
// never calculates a second balance/stock/financial metric and has no
// chat/conversational input (D-153 hard boundary).
import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../features/assistant/assistant_contract.dart';
import '../../features/settings/settings_service.dart' show SettingKeys;
import '../../features/shared/jalali_display.dart';
import '../../features/shared/money_display.dart' show DigitStyle;
import '../../l10n/generated/app_localizations.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key, this.insideShellTab = false});

  /// When rendered as the fourth-slot shell tab there is no AppBar back.
  final bool insideShellTab;

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

enum _AssistantFilter { all, stock, cheque, operations }

class _AssistantPageState extends State<AssistantPage> {
  _AssistantFilter _filter = _AssistantFilter.all;
  AssistantSnapshot? _snapshot;
  bool _loading = true;
  bool _assistantEnabled = true;
  bool? _chequeModuleEnabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final services = AppScope.of(context);
    final settings = services.settings;
    final modules = services.modules;
    bool enabled = true;
    bool? chequeEnabled;
    if (settings != null) {
      enabled = (await settings.read(SettingKeys.assistantEnabled)) != '0';
    }
    if (modules != null) {
      chequeEnabled = await modules.isEnabled('cheques');
    }
    final snapshot = enabled
        ? services.assistantEngine.evaluate(now: DateTime.now().toUtc())
        : services.assistantEngine.lastSnapshot;
    if (!mounted) return;
    setState(() {
      _assistantEnabled = enabled;
      _chequeModuleEnabled = chequeEnabled;
      _snapshot = snapshot;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    final services = AppScope.of(context);
    final display = services.display;
    final messages = _snapshot?.messages ?? const <AssistantMessage>[];
    final visible = messages.where((message) {
      switch (_filter) {
        case _AssistantFilter.all:
          return true;
        case _AssistantFilter.stock:
          return message.category == AssistantCategory.lowStock ||
              message.category == AssistantCategory.lowMovement;
        case _AssistantFilter.cheque:
          return message.category == AssistantCategory.dueCheque;
        case _AssistantFilter.operations:
          return message.category == AssistantCategory.incompleteOperation;
      }
    }).toList();

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: !widget.insideShellTab,
        title: Text(l10n.assistantPageTitle,
            style: TextStyle(color: tokens.textPrimary, fontSize: 18)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filters: compact segmented chips (D-153 visual).
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: OniTokens.pageGutter),
              child: Row(
                children: [
                  _FilterChip(
                    tokens: tokens,
                    label: l10n.assistantFilterAll,
                    selected: _filter == _AssistantFilter.all,
                    onTap: () =>
                        setState(() => _filter = _AssistantFilter.all),
                  ),
                  _FilterChip(
                    tokens: tokens,
                    label: l10n.assistantFilterStock,
                    selected: _filter == _AssistantFilter.stock,
                    onTap: () =>
                        setState(() => _filter = _AssistantFilter.stock),
                  ),
                  if (_chequeModuleEnabled == true)
                    _FilterChip(
                      tokens: tokens,
                      label: l10n.assistantFilterCheque,
                      selected: _filter == _AssistantFilter.cheque,
                      onTap: () =>
                          setState(() => _filter = _AssistantFilter.cheque),
                    ),
                  _FilterChip(
                    tokens: tokens,
                    label: l10n.assistantFilterOperations,
                    selected: _filter == _AssistantFilter.operations,
                    onTap: () => setState(
                        () => _filter = _AssistantFilter.operations),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _buildBody(context, visible, display),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<AssistantMessage> visible,
    DisplaySettings display,
  ) {
    final tokens = context.oniTokens;
    final l10n = AppLocalizations.of(context)!;
    if (_loading) {
      return const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }
    if (!_assistantEnabled) {
      return Center(
        child: Text(
          l10n.assistantDisabledTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: tokens.textSecondary,
            height: 1.7,
          ),
        ),
      );
    }
    if (visible.isEmpty) {
      // Honest calm empty state — no fabricated suggestion (§13.4).
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, size: 36, color: tokens.textSecondary),
            const SizedBox(height: OniTokens.space8),
            Text(
              l10n.assistantEmptyTitle,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: OniTokens.space4),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: OniTokens.space32),
              child: Text(
                l10n.assistantEmptyExplanation,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: tokens.textSecondary,
                  height: 1.7,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(OniTokens.pageGutter),
      itemCount: visible.length,
      separatorBuilder: (_, __) => const SizedBox(height: OniTokens.space8),
      itemBuilder: (context, index) {
        final message = visible[index];
        return _MessageCard(
          message: message,
          digitStyle: display.digitStyle,
        );
      },
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.message,
    required this.digitStyle,
  });

  final AssistantMessage message;
  final DigitStyle digitStyle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    final l10n = AppLocalizations.of(context)!;
    final timeText = formatJalaliDisplay(
      Jalali.fromDateTime(message.observedAtUtc.toLocal()),
      digitStyle: digitStyle,
    );
    final (validityLabel, validityIcon) = switch (message.validity) {
      AssistantValidity.active => (
        l10n.validityActive,
        Icons.check_circle_outline
      ),
      AssistantValidity.resolved => (
        l10n.validityResolved,
        Icons.done_all_outlined
      ),
      AssistantValidity.stale => (
        l10n.validityStale,
        Icons.history_outlined
      ),
      AssistantValidity.sourceUnavailable => (
        l10n.validitySourceUnavailable,
        Icons.cloud_off_outlined
      ),
    };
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
          Row(
            children: [
              Icon(
                message.category == AssistantCategory.dueCheque
                    ? Icons.event_note_outlined
                    : message.category == AssistantCategory.lowStock
                        ? Icons.inventory_2_outlined
                        : message.category == AssistantCategory.lowMovement
                            ? Icons.trending_flat_outlined
                            : Icons.task_outlined,
                size: 18,
                color: tokens.textPrimary,
              ),
              const SizedBox(width: OniTokens.space8),
              Expanded(
                child: Text(
                  message.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              // Validity: icon + Persian label, never color alone.
              Icon(validityIcon, size: 14, color: tokens.textSecondary),
              const SizedBox(width: OniTokens.space4),
              Text(
                validityLabel,
                style: TextStyle(
                  fontSize: 11,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: OniTokens.space8),
          _DetailRow(
              tokens: tokens,
              label: l10n.assistantReasonLabel,
              value: message.reason),
          _DetailRow(
              tokens: tokens,
              label: l10n.assistantSourceLabel,
              value: message.sourceModule),
          _DetailRow(
              tokens: tokens,
              label: l10n.assistantTimeLabel,
              value: timeText),
          if (message.rangeLabel != null)
            _DetailRow(
                tokens: tokens,
                label: l10n.assistantTimeLabel,
                value: message.rangeLabel!),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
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
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11,
              color: tokens.textSecondary,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 11,
                color: tokens.textPrimary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: OniTokens.space8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
