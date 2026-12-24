// Person account — the five approved surfaces (person-account.md §§4/10,
// D-150 structural, D-151 visual; person-account-ledger-and-reconciliation.md
// §§2–8).
//
// A person with both roles gets the approved clearly separated "حساب مشتری"
// and "حساب تأمین‌کننده" contexts under the shared identity header
// (person-account-ledger-and-reconciliation.md §2 and its approved decision
// §10.1); the header, statement and invoice lists are role-scoped and the
// two contexts are never netted. Every figure comes from the authoritative
// role-scoped repositories; the UI never recomputes balances. Incomplete
// projections (unattributable ledger rows) mark the stale/partial state
// instead of presenting a fabricated total (§8). The D-165 one-time
// opening-balance action is offered only while the role account has no
// financial activity (the use case re-validates fail-closed).
//
// Surface completion per the approved contracts (Issue #30 M4-UI-01..05):
// statement filters/drill-down and the §10.7 reconciliation panel, the
// §4.4/§5.1 invoice view with allocations and reversals, the §4.5
// installment view with paid/remaining and filters, the §4.6 cheque view
// with direction separation/history/holder chain, and the §4.7 info tab
// with contacts, credit limit and the period purchase/sales summary.
// Cheque/installment tabs honor the module-off rules and C-3c is never
// rendered. Statement PDF export stays a documented gap: no approved export
// infrastructure exists yet (see PR #29 issue #30 section C). The call
// shortcut, quick actions (receive/pay/new invoice/reminder) and the
// receive-installment workflow have no approved capability in the app yet
// and are deliberately not rendered (owner-gated gaps, PR #29).
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../shared/money_display.dart';
import '../shared/state_views.dart';
import '../../core/database/db_access.dart';
import '../../core/date_time/persian_date.dart';
import '../../core/usecase/transactional_usecase.dart';
import 'data/opening_balance_usecases.dart';
import 'data/people_repositories.dart';
import 'data/person_account_repositories.dart';
import 'data/person_repository.dart';
import 'person_form_page.dart';

/// Statement type filter groups (§4.2 transaction type filter). Values are
/// the authoritative business_events types.
const Map<String, Set<String>> kStatementTypeGroups = {
  'document_finalized': {'document_finalized'},
  'payment_confirmed': {'payment_confirmed', 'payment_reversed'},
  'cheque_status_changed': {'cheque_status_changed'},
  'opening_balance': {'opening_balance'},
  'document_reversed': {'document_reversed'},
  'system_adjustment': {
    'financial_transfer',
    'system_adjustment',
    'period_closed',
    'period_reopened',
    'master_data_changed',
    'cost_recalculation_adjustment',
  },
};

/// Statement obligation-status filter values (§4.2 status filter).
const List<String> kStatementStatusValues = [
  'open',
  'settled',
  'reversed',
  'cancelled',
];

class PersonAccountPage extends StatefulWidget {
  const PersonAccountPage({super.key, required this.personId});

  final String personId;

  @override
  State<PersonAccountPage> createState() => _PersonAccountPageState();
}

class _PersonAccountPageState extends State<PersonAccountPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 5, vsync: this);
  PersonSummary? _person;
  PersonAccountDetails? _details;
  PersonBalanceRow? _balance;
  PersonReconciliationSummary? _reconciliation;
  PersonStatementResult? _statement;
  List<PersonInvoiceRow>? _invoices;
  List<PersonInstallmentRow>? _installments;
  PersonInstallmentsSummary? _installmentsSummary;
  List<PersonChequeRow>? _cheques;
  (int, int)? _pendingCheques;
  bool? _chequesEnabled;
  bool? _installmentsEnabled;
  Set<String> _openingEligibleRoles = <String>{};
  CreditLimitUsage? _creditUsage;
  PersonPeriodSummary? _periodSummary;

  /// The active account context. Dual-role people switch between the two
  /// approved contexts; single-role people are pinned to their role.
  PersonStatementContext _context = PersonStatementContext.customer;
  bool _loading = true;
  String? _error;

  // §4.2/§4.3 filters (statement).
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _fromController = TextEditingController();
  final TextEditingController _toController = TextEditingController();
  Set<String> _stmtTypes = <String>{};
  Set<String> _stmtStatuses = <String>{};

  // §4.5 filters (installments).
  final TextEditingController _dueFromController = TextEditingController();
  final TextEditingController _dueToController = TextEditingController();
  PersonInstallmentStatus? _installmentStatusFilter;

  // §4.7 period summary inputs.
  final TextEditingController _periodFromController = TextEditingController();
  final TextEditingController _periodToController = TextEditingController();

  /// §4.2 compact-on-scroll: scrolling the tab content collapses the
  /// header to the low bar (name + balance + direction stay visible).
  bool _compact = false;

  PersonRepository? _personRepo;
  PersonStatementRepository? _statementRepo;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (mounted) {
        setState(() => _compact = false);
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchController.dispose();
    _fromController.dispose();
    _toController.dispose();
    _dueFromController.dispose();
    _dueToController.dispose();
    _periodFromController.dispose();
    _periodToController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = AppScope.of(context).database;
    _personRepo ??= PersonRepository(db);
    _statementRepo ??= PersonStatementRepository(db);
    _load();
  }

  String get _storeId => AppScope.of(context).settings!.storeId;

  bool get _isDualRole =>
      _person != null &&
      _person!.roles.contains('customer') &&
      _person!.roles.contains('supplier');

  void _switchContext(PersonStatementContext context) {
    if (_context == context) return;
    setState(() {
      _context = context;
      _compact = false;
    });
    unawaited(_load());
  }

  /// Parses a `1405/01/20` style Jalali field into (y, m, d). Returns null
  /// for an empty or invalid value (format parsing only — no financial
  /// calculation happens in the UI).
  (int, int, int)? _parseJalaliText(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    final parts = text.split(RegExp(r'[/\-.]'));
    if (parts.length != 3) return null;
    final jy = int.tryParse(parts[0]);
    final jm = int.tryParse(parts[1]);
    final jd = int.tryParse(parts[2]);
    if (jy == null || jm == null || jd == null) return null;
    try {
      final date = PersianDate(jy, jm, jd);
      return (date.year, date.month, date.day);
    } on Exception {
      return null;
    }
  }

  Future<void> _load() async {
    final db = AppScope.of(context).database;
    try {
      final person = await _personRepo!.byId(_storeId, widget.personId);
      if (person == null) {
        throw StateError('person not found');
      }
      // Pin the context to the person's actual roles: switching to a
      // context the person does not have is not offered.
      if (mounted) {
        final hasCustomer = person.roles.contains('customer');
        final hasSupplier = person.roles.contains('supplier');
        if (!hasCustomer && hasSupplier) {
          _context = PersonStatementContext.supplier;
        } else if (hasCustomer && !hasSupplier) {
          _context = PersonStatementContext.customer;
        }
      }
      final detailsRepo = PersonAccountDetailsRepository(db);
      final details = await detailsRepo.details(_storeId, widget.personId);
      final balances = await PersonBalancesRepository(db).forStore(_storeId);
      final balance = balances
          .where((b) => b.personId == widget.personId)
          .toList()
          .firstOrNull;
      final reconciliation = await PersonReconciliationRepository(db).summary(
        _storeId,
        widget.personId,
        _context,
        balance: balance,
      );
      final from = _parseJalaliText(_fromController.text);
      final to = _parseJalaliText(_toController.text);
      final statementResult = await _statementRepo!.statement(
        _storeId,
        widget.personId,
        context: _context,
        fromJy: from?.$1,
        fromJm: from?.$2,
        fromJd: from?.$3,
        toJy: to?.$1,
        toJm: to?.$2,
        toJd: to?.$3,
        types: _stmtTypes,
        statuses: _stmtStatuses,
        searchText: _searchController.text,
      );
      final openingEligibleRoles = await _statementRepo!
          .openingBalanceEligibleRoles(_storeId, widget.personId);
      final invoices = await PersonInvoiceRepository(db)
          .rows(_storeId, widget.personId, _context);
      // Business "today" is injected from the clock for the overdue
      // derivation; the repositories never read the wall clock.
      final today = PersianDate.fromDateTime(DateTime.now().toUtc());
      final dueFrom = _parseJalaliText(_dueFromController.text);
      final dueTo = _parseJalaliText(_dueToController.text);
      final (installmentRows, installmentSummary) =
          await PersonInstallmentsRepository(db).rows(
        _storeId,
        widget.personId,
        context: _context,
        today: today,
        status: _installmentStatusFilter,
        dueFromJy: dueFrom?.$1,
        dueFromJm: dueFrom?.$2,
        dueFromJd: dueFrom?.$3,
        dueToJy: dueTo?.$1,
        dueToJm: dueTo?.$2,
        dueToJd: dueTo?.$3,
      );
      final cheques =
          await PersonChequesRepository(db).rows(_storeId, widget.personId);
      final pendingCheques = await PersonChequesRepository(db)
          .pendingCollectionSummary(_storeId, widget.personId);
      final creditUsage = await detailsRepo.creditLimitUsage(
        _storeId,
        widget.personId,
        balance: balance,
      );
      final periodFrom = _parseJalaliText(_periodFromController.text);
      final periodTo = _parseJalaliText(_periodToController.text);
      final periodSummary = await detailsRepo.periodSummary(
        _storeId,
        widget.personId,
        _context,
        fromJy: periodFrom?.$1,
        fromJm: periodFrom?.$2,
        fromJd: periodFrom?.$3,
        toJy: periodTo?.$1,
        toJm: periodTo?.$2,
        toJd: periodTo?.$3,
      );
      // store_modules carries the catalog id ('module-cheques'); the
      // approved module keys live in modules.module_key, so the join is
      // required for the module-off rules to read the real state.
      final moduleRow = await db.queryOne(
        "SELECT COALESCE(GROUP_CONCAT(m.module_key), '') AS enabled"
        ' FROM store_modules sm JOIN modules m ON m.id = sm.module_id'
        ' WHERE sm.store_id = ? AND sm.is_enabled = 1',
        [_storeId],
      );
      final enabled = ((moduleRow?['enabled'] as String?) ?? '').split(',');
      if (!mounted) return;
      setState(() {
        _person = person;
        _details = details;
        _balance = balance;
        _reconciliation = reconciliation;
        _statement = statementResult;
        _openingEligibleRoles = openingEligibleRoles;
        _invoices = invoices;
        _installments = installmentRows;
        _installmentsSummary = installmentSummary;
        _cheques = cheques;
        _pendingCheques = pendingCheques;
        _creditUsage = creditUsage;
        _periodSummary = periodSummary;
        _chequesEnabled = enabled.contains('cheques');
        _installmentsEnabled = enabled.contains('installments');
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  /// D-165 clause 7: the one-time action is visible only while the person
  /// has no financial activity and the matching role exists; the use case
  /// re-validates and stays fail-closed.
  bool get _openingBalanceActionAvailable {
    final person = _person;
    if (person == null ||
        person.personKind == 'cash_customer' ||
        person.isArchived) {
      return false;
    }
    return _openingEligibleRoles.isNotEmpty;
  }

  Future<void> _postOpeningBalance() async {
    final roles = <String>[
      if (_openingEligibleRoles.contains('customer')) 'customer',
      if (_openingEligibleRoles.contains('supplier')) 'supplier',
    ];
    var role = roles.first;
    final amountController = TextEditingController();
    final sourceController = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ثبت مانده افتتاحیه (D-165)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (roles.length > 1)
              StatefulBuilder(
                builder: (context, setDialogState) => DropdownButton<String>(
                  value: role,
                  isExpanded: true,
                  items: [
                    for (final r in roles)
                      DropdownMenuItem(
                          value: r,
                          child: Text(r == 'customer'
                              ? 'افتتاحیه دریافتنی مشتری'
                              : 'افتتاحیه پرداختنی تأمین‌کننده')),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => role = value ?? role),
                ),
              ),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'مبلغ (ریال صحیح؛ مثبت)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: sourceController,
              decoration: const InputDecoration(
                  labelText: 'مرجع/منبع ثبت (اختیاری)',
                  border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('انصراف')),
          FilledButton(
              key: const Key('opening-post-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('ثبت')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final amount =
        int.tryParse(amountController.text.replaceAll(RegExp(r'[\s,٬]'), ''));
    if (amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('مبلغ نامعتبر است؛ فقط ریال صحیح مجاز است')));
      return;
    }
    final result = await PostOpeningBalanceUseCase(
      AppScope.of(context).database,
      input: PostOpeningBalanceInput(
        storeId: _storeId,
        personId: widget.personId,
        role: role,
        amountRial: amount,
        effectiveDate: PersianDate.fromDateTime(DateTime.now().toUtc()),
        sourceReference: sourceController.text.trim().isEmpty
            ? null
            : sourceController.text.trim(),
        actorId: 'owner',
        idempotencyKey: 'person-account-opening:$widget.personId:$role:$amount',
      ),
    ).execute();
    if (!mounted) return;
    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('مانده افتتاحیه ثبت و در دفترکل متوازن شد')));
      unawaited(_load());
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'ثبت نشد: ${(result as UseCaseFailure<OpeningBalanceResult>).failure.message}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    if (_loading) {
      return Scaffold(
        backgroundColor: tokens.background,
        appBar: AppBar(title: const Text('حساب شخص')),
        body: const StateMessageView(
            kind: SharedStateKind.loading, title: 'در حال بارگذاری…'),
      );
    }
    if (_error != null || _person == null) {
      return Scaffold(
        backgroundColor: tokens.background,
        appBar: AppBar(title: const Text('حساب شخص')),
        body: StateMessageView(
          kind: SharedStateKind.error,
          title: 'بارگذاری حساب ناموفق بود',
          explanation: _error,
          actionLabel: 'تلاش مجدد',
          onAction: _load,
        ),
      );
    }
    final person = _person!;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        title: Text(person.displayName),
        actions: [
          if (_openingBalanceActionAvailable)
            IconButton(
              key: const Key('person-opening-action'),
              tooltip: 'ثبت مانده افتتاحیه',
              icon: const Icon(Icons.account_balance_wallet_outlined),
              onPressed: _postOpeningBalance,
            ),
          IconButton(
            tooltip: 'ویرایش',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => PersonFormPage(personId: widget.personId),
              ));
              unawaited(_load());
            },
          ),
        ],
      ),
      // The approved §4.1/§4.2 shell: the header sits above the pinned tab
      // bar and collapses to the low compact bar while the tab content is
      // scrolled (name + balance + direction remain visible).
      body: Column(
        children: [
          _header(tokens),
          TabBar(
            controller: _tabs,
            isScrollable: true,
            tabs: [
              const Tab(text: 'صورت‌حساب'),
              const Tab(text: 'فاکتورها'),
              Tab(
                  text: 'اقساط',
                  icon: _installmentsEnabled == false
                      ? const Icon(Icons.visibility_off, size: 14)
                      : null),
              Tab(
                  text: 'چک‌ها',
                  icon: _chequesEnabled == false
                      ? const Icon(Icons.visibility_off, size: 14)
                      : null),
              const Tab(text: 'اطلاعات'),
            ],
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.axis == Axis.vertical) {
                  final compact = notification.metrics.pixels > 8;
                  if (compact != _compact) {
                    setState(() => _compact = compact);
                  }
                }
                return false;
              },
              child: TabBarView(
                controller: _tabs,
                children: [
                  _statementTab(tokens),
                  _documentsTab(tokens),
                  _installmentsTab(tokens),
                  _chequesTab(tokens),
                  _profileTab(tokens),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(OniTokens tokens) {
    final person = _person!;
    if (_compact) {
      return _compactHeader(tokens, person);
    }
    final balance = _balance;
    final display = AppScope.of(context).display;
    final isCustomer = _context == PersonStatementContext.customer;
    // Role-scoped figures straight from the authoritative projection; the
    // two contexts are separate and never netted (§3.1, D-165 clause 3).
    final primary = isCustomer
        ? (balance?.customerOwedRial ?? 0)
        : (balance?.supplierPayableRial ?? 0);
    final secondary = isCustomer
        ? (balance?.customerCreditRial ?? 0)
        : (balance?.supplierAdvanceRial ?? 0);
    final overpayment = isCustomer
        ? (balance?.customerOverpaymentPendingRial ?? 0)
        : (balance?.supplierOverpaymentPendingRial ?? 0);
    final money = formatMoneyDisplay(primary.abs(),
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    // Store-perspective direction: the customer context owes the store is
    // "بدهکار"; the store owing the supplier context is "بستانکار".
    final directionLabel = primary > 0
        ? (isCustomer ? 'بدهکار' : 'بستانکار')
        : primary < 0
            ? (isCustomer ? 'بستانکار' : 'بدهکار')
            : 'تسویه';
    final directionColor = primary > 0
        ? (isCustomer ? tokens.danger : tokens.success)
        : primary < 0
            ? (isCustomer ? tokens.success : tokens.danger)
            : tokens.textSecondary;
    final secondaryMoney = formatMoneyDisplay(secondary.abs(),
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    final overpaymentMoney = formatMoneyDisplay(overpayment.abs(),
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    final phone = _details?.primaryPhone;
    final usage = _creditUsage;
    return Container(
      key: const Key('person-header'),
      color: tokens.surface,
      padding: const EdgeInsets.all(OniTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: OniTokens.space4,
            runSpacing: OniTokens.space4,
            children: [
              for (final role in person.roles) _chip(tokens, _roleLabel(role)),
              if (person.isArchived) _chip(tokens, 'آرشیو'),
            ],
          ),
          if (phone != null && phone.isNotEmpty) ...[
            const SizedBox(height: OniTokens.space8),
            // §4.1 primary phone. The dialer call shortcut itself needs an
            // approved launcher dependency and stays owner-gated (PR #29).
            Row(
              key: const Key('person-phone'),
              children: [
                Icon(Icons.phone_outlined,
                    size: 16, color: tokens.textSecondary),
                const SizedBox(width: OniTokens.space4),
                Text(phone,
                    style:
                        TextStyle(color: tokens.textSecondary, fontSize: 13)),
              ],
            ),
          ],
          if (_isDualRole) ...[
            const SizedBox(height: OniTokens.space8),
            // The two approved account contexts (person-account-ledger-and-
            // reconciliation.md §2, approved decision §10.1): separate
            // Customer account / Supplier account under the shared header.
            SegmentedButton<PersonStatementContext>(
              key: const Key('person-context-switch'),
              segments: const [
                ButtonSegment(
                    value: PersonStatementContext.customer,
                    label: Text('حساب مشتری')),
                ButtonSegment(
                    value: PersonStatementContext.supplier,
                    label: Text('حساب تأمین‌کننده')),
              ],
              selected: {_context},
              onSelectionChanged: (selection) =>
                  _switchContext(selection.first),
            ),
          ],
          const SizedBox(height: OniTokens.space8),
          if (balance == null || !balance.hasUnclassifiedEntries) ...[
            Text('${money.amountText} ${money.unitLabel}',
                key: Key(isCustomer
                    ? 'person-balance-customer'
                    : 'person-balance-supplier'),
                style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700)),
            Text(directionLabel,
                style: TextStyle(color: directionColor, fontSize: 12)),
            if (secondary > 0) ...[
              const SizedBox(height: OniTokens.space4),
              // The distinct approved classification of this context
              // (customer credit / supplier advance), never merged.
              Text(
                '${isCustomer ? 'اعتبار مشتری' : 'پیش‌پرداخت تأمین‌کننده'}: '
                '${secondaryMoney.amountText} ${secondaryMoney.unitLabel}',
                key: Key(isCustomer
                    ? 'person-secondary-customer'
                    : 'person-secondary-supplier'),
                style: TextStyle(color: tokens.textSecondary, fontSize: 12),
              ),
            ],
            if (overpayment > 0) ...[
              const SizedBox(height: OniTokens.space4),
              Text(
                'اضافه${isCustomer ? 'دریافت' : 'پرداخت'} مستقل در انتظار تسویه: '
                '${overpaymentMoney.amountText} ${overpaymentMoney.unitLabel}',
                style: TextStyle(color: tokens.textSecondary, fontSize: 12),
              ),
            ],
            if (isCustomer && usage != null && usage.applicable) ...[
              const SizedBox(height: OniTokens.space8),
              // §4.1 credit-limit consumption bar; the fraction comes from
              // the read side, the widget only renders it.
              _creditLimitBar(tokens, usage),
            ],
          ],
          if (balance != null && balance.hasUnclassifiedEntries) ...[
            const SizedBox(height: OniTokens.space4),
            // Fail-closed partial-data marker (§8): ledger rows exist that no
            // role context can attribute; the totals must not be presented
            // as complete.
            Text(
              '${balance.unclassifiedEntryCount} ردیف دفتر قابل انتساب به نقش نیست؛ مانده نمایش داده نمی‌شود.',
              key: const Key('person-unclassified-warning'),
              style: TextStyle(color: tokens.danger, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  /// The §4.2 compact header: a low bar keeping the name, the role-scoped
  /// balance and its direction visible while the content is scrolled.
  Widget _compactHeader(OniTokens tokens, PersonSummary person) {
    final balance = _balance;
    final display = AppScope.of(context).display;
    final isCustomer = _context == PersonStatementContext.customer;
    final primary = isCustomer
        ? (balance?.customerOwedRial ?? 0)
        : (balance?.supplierPayableRial ?? 0);
    final money = formatMoneyDisplay(primary.abs(),
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    final directionLabel = primary > 0
        ? (isCustomer ? 'بدهکار' : 'بستانکار')
        : primary < 0
            ? (isCustomer ? 'بستانکار' : 'بدهکار')
            : 'تسویه';
    return Container(
      key: const Key('person-header'),
      color: tokens.surface,
      padding: const EdgeInsets.symmetric(
          horizontal: OniTokens.space16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              key: const Key('person-header-compact'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                Text(directionLabel,
                    style:
                        TextStyle(color: tokens.textSecondary, fontSize: 11)),
              ],
            ),
          ),
          if (balance == null || !balance.hasUnclassifiedEntries)
            Text('${money.amountText} ${money.unitLabel}',
                key: Key(isCustomer
                    ? 'person-balance-customer'
                    : 'person-balance-supplier'),
                style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700))
          else
            Text('مانده ناقص',
                key: const Key('person-unclassified-warning'),
                style: TextStyle(color: tokens.danger, fontSize: 12)),
        ],
      ),
    );
  }

  /// §4.1 credit-limit consumption bar (customer context only).
  Widget _creditLimitBar(OniTokens tokens, CreditLimitUsage usage) {
    final display = AppScope.of(context).display;
    final usedMoney = formatMoneyDisplay(usage.usedRial,
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    final limitMoney = formatMoneyDisplay(usage.limitRial ?? 0,
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    return Column(
      key: const Key('person-credit-bar'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'مصرف سقف اعتبار: ${usedMoney.amountText} از '
          '${limitMoney.amountText} ${limitMoney.unitLabel}',
          style: TextStyle(color: tokens.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: OniTokens.space4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: usage.fraction,
            minHeight: 6,
            backgroundColor: tokens.surfaceSecondary,
            valueColor: AlwaysStoppedAnimation<Color>(
                (usage.fraction ?? 0) >= 1 ? tokens.danger : tokens.primary),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------
  // §4.3 statement
  // ------------------------------------------------------------------

  /// The approved §10.7 reconciliation panel: compact figures, each one
  /// drillable via the corresponding tab/sheet. Suppressed entirely when
  /// the balance projection is incomplete (§8).
  Widget _reconciliationPanel(OniTokens tokens) {
    final recon = _reconciliation;
    if (recon == null || !recon.isComplete) return const SizedBox.shrink();
    final display = AppScope.of(context).display;
    String money(int rial) {
      final m = formatMoneyDisplay(rial,
          displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
      return '${m.amountText} ${m.unitLabel}';
    }

    final isCustomer = _context == PersonStatementContext.customer;
    final lines = <(String, String)>[
      (
        isCustomer ? 'فاکتورهای فروش' : 'فاکتورهای خرید',
        '${recon.invoiceCount} — ${money(recon.invoiceTotalRial)}'
      ),
      ('تخصیص‌شده از پرداخت‌ها', money(recon.allocatedRial)),
      (
        isCustomer ? 'مانده باز دریافتنی' : 'مانده باز پرداختنی',
        money(recon.outstandingRial)
      ),
    ];
    if (recon.creditOrAdvanceRial > 0) {
      lines.add((
        isCustomer ? 'اعتبار مشتری' : 'پیش‌پرداخت تأمین‌کننده',
        money(recon.creditOrAdvanceRial)
      ));
    }
    if (recon.overpaymentRial > 0) {
      lines.add((
        isCustomer ? 'اضافه‌دریافت مستقل' : 'اضافه‌پرداخت مستقل',
        money(recon.overpaymentRial)
      ));
    }
    if (recon.pendingChequeCount > 0) {
      lines.add((
        'چک‌های در انتظار وصول',
        '${recon.pendingChequeCount} — ${money(recon.pendingChequeTotalRial)}'
      ));
    }
    return Container(
      key: const Key('person-reconciliation-panel'),
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('خلاصه تطبیق',
              style: TextStyle(
                  color: tokens.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: OniTokens.space8),
          for (final (label, value) in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                      child: Text(label,
                          style: TextStyle(
                              color: tokens.textSecondary, fontSize: 12))),
                  Text(value,
                      style:
                          TextStyle(color: tokens.textPrimary, fontSize: 12)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _statementFilters(OniTokens tokens) {
    String typeLabel(String key) => switch (key) {
          'document_finalized' => 'اسناد',
          'payment_confirmed' => 'دریافت و پرداخت',
          'cheque_status_changed' => 'چک‌ها',
          'opening_balance' => 'افتتاحیه',
          'document_reversed' => 'اصلاحی',
          _ => 'سایر',
        };
    String statusLabel(String value) => switch (value) {
          'open' => 'باز',
          'settled' => 'تسویه‌شده',
          'reversed' => 'معکوس‌شده',
          'cancelled' => 'لغو‌شده',
          _ => value,
        };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('statement-filter-search'),
          controller: _searchController,
          onSubmitted: (_) => unawaited(_load()),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'جستوجوی مرجع سند یا شرح',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.search, size: 20),
              onPressed: () => unawaited(_load()),
            ),
          ),
        ),
        const SizedBox(height: OniTokens.space8),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('statement-filter-from'),
                controller: _fromController,
                onSubmitted: (_) => unawaited(_load()),
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'از تاریخ',
                  hintText: '1405/01/01',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: OniTokens.space8),
            Expanded(
              child: TextField(
                key: const Key('statement-filter-to'),
                controller: _toController,
                onSubmitted: (_) => unawaited(_load()),
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'تا تاریخ',
                  hintText: '1405/12/29',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            IconButton(
              key: const Key('statement-filter-clear'),
              tooltip: 'پاک‌کردن فیلترها',
              icon: const Icon(Icons.filter_alt_off_outlined, size: 20),
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _fromController.clear();
                  _toController.clear();
                  _stmtTypes = <String>{};
                  _stmtStatuses = <String>{};
                });
                unawaited(_load());
              },
            ),
          ],
        ),
        const SizedBox(height: OniTokens.space8),
        Wrap(
          spacing: OniTokens.space4,
          runSpacing: OniTokens.space4,
          children: [
            _filterChip(
              tokens,
              label: 'همه انواع',
              selected: _stmtTypes.isEmpty,
              onSelected: () {
                setState(() => _stmtTypes = <String>{});
                unawaited(_load());
              },
            ),
            for (final entry in kStatementTypeGroups.entries)
              _filterChip(
                tokens,
                label: typeLabel(entry.key),
                selected:
                    _stmtTypes.length == 1 && _stmtTypes.first == entry.key,
                onSelected: () {
                  setState(() => _stmtTypes = entry.value);
                  unawaited(_load());
                },
              ),
          ],
        ),
        Wrap(
          spacing: OniTokens.space4,
          runSpacing: OniTokens.space4,
          children: [
            _filterChip(
              tokens,
              label: 'همه وضعیت‌ها',
              selected: _stmtStatuses.isEmpty,
              onSelected: () {
                setState(() => _stmtStatuses = <String>{});
                unawaited(_load());
              },
            ),
            for (final status in kStatementStatusValues)
              _filterChip(
                tokens,
                label: statusLabel(status),
                selected:
                    _stmtStatuses.length == 1 && _stmtStatuses.first == status,
                onSelected: () {
                  setState(() => _stmtStatuses = {status});
                  unawaited(_load());
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _filterChip(
    OniTokens tokens, {
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label,
          style: TextStyle(
              fontSize: 11,
              color: selected ? tokens.surface : tokens.textSecondary)),
      selected: selected,
      onSelected: (_) => onSelected(),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _statementTab(OniTokens tokens) {
    final result = _statement;
    final rows = result?.rows ?? const <PersonStatementRow>[];
    return ListView(
      key: const Key('statement-list'),
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        _reconciliationPanel(tokens),
        const SizedBox(height: OniTokens.space8),
        _statementFilters(tokens),
        const SizedBox(height: OniTokens.space8),
        if (result != null && !result.isComplete)
          _unclassifiedBanner(tokens, result),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: OniTokens.space16),
            child: StateMessageView(
              kind: SharedStateKind.empty,
              title: 'گردشی در این حساب ثبت نشده است',
              explanation: _openingBalanceActionAvailable
                  ? 'در صورت نیاز، مانده افتتاحیه از اقدام یک‌باره ثبت می‌شود'
                  : null,
            ),
          )
        else
          // rows is non-empty only when the statement result exists; the
          // promotion is safe by construction.
          for (var index = 0; index < rows.length; index++)
            Padding(
              padding: const EdgeInsets.only(top: OniTokens.space8),
              child: _statementCard(tokens, rows[index], index, result!),
            ),
      ],
    );
  }

  /// The §8 partial-data marker: suppress the authoritative-total claim and
  /// explain what is incomplete instead of silently hiding ledger rows.
  Widget _unclassifiedBanner(OniTokens tokens, PersonStatementResult result) {
    return Container(
      key: const Key('statement-unclassified-banner'),
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.danger),
      ),
      child: Text(
        '${result.unclassifiedEntryCount} ردیف دفتر این شخص قابل انتساب به نقش انتخاب‌شده نیست؛ صورت‌حساب نمایش‌داده‌شده کامل نیست.',
        style: TextStyle(color: tokens.danger, fontSize: 12),
      ),
    );
  }

  Widget _statementCard(
    OniTokens tokens,
    PersonStatementRow row,
    int index,
    PersonStatementResult result,
  ) {
    final description = switch (row.eventType) {
      'opening_balance' => 'مانده افتتاحیه',
      'document_reversed' => 'سند اصلاحی/معکوس',
      'document_finalized' => 'سند',
      'payment_confirmed' => 'دریافت/پرداخت',
      'payment_reversed' => 'معکوس دریافت/پرداخت',
      'cheque_status_changed' => 'تغییر وضعیت چک',
      _ => 'تراکنش',
    };
    final running = row.runningBalanceRial;
    final display = AppScope.of(context).display;
    final money = formatMoneyDisplay(
      (row.debitRial - row.creditRial).abs(),
      displayUnit: display.moneyUnit,
      digitStyle: display.digitStyle,
    );
    final runningMoney = formatMoneyDisplay(
      running.abs(),
      displayUnit: display.moneyUnit,
      digitStyle: display.digitStyle,
    );
    final runningDirection = running > 0
        ? 'بدهکار'
        : running < 0
            ? 'بستانکار'
            : 'تسویه';
    return InkWell(
      key: Key('statement-row-$index'),
      onTap: () => unawaited(_showStatementDetail(row.entryId)),
      borderRadius: BorderRadius.circular(OniTokens.radiusCard),
      child: Container(
        padding: const EdgeInsets.all(OniTokens.space12),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(OniTokens.radiusCard),
          border: Border.all(color: tokens.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(description,
                      style:
                          TextStyle(color: tokens.textPrimary, fontSize: 13)),
                ),
                if (row.isReversal) _chip(tokens, 'اصلاح'),
                if (row.obligationStatus != null)
                  _chip(tokens, _obligationStatusLabel(row.obligationStatus!)),
              ],
            ),
            const SizedBox(height: 2),
            Text(
                '${row.effectiveJy}/${row.effectiveJm}/${row.effectiveJd}'
                '${row.finalNumber == null ? '' : ' — سند ${row.finalNumber}'}',
                style: TextStyle(color: tokens.textSecondary, fontSize: 11)),
            const SizedBox(height: OniTokens.space4),
            Row(
              children: [
                if (row.debitRial > 0)
                  Expanded(
                      child: Text(
                          'بدهکار: ${money.amountText} ${money.unitLabel}',
                          style:
                              TextStyle(color: tokens.danger, fontSize: 12))),
                if (row.creditRial > 0)
                  Expanded(
                      child: Text(
                          'بستانکار: ${money.amountText} ${money.unitLabel}',
                          style:
                              TextStyle(color: tokens.success, fontSize: 12))),
              ],
            ),
            if (result.isComplete)
              Text(
                  'مانده تجمعی: ${runningMoney.amountText} ${runningMoney.unitLabel} ($runningDirection)',
                  style: TextStyle(color: tokens.textSecondary, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  String _obligationStatusLabel(String status) => switch (status) {
        'open' => 'باز',
        'settled' => 'تسویه‌شده',
        'reversed' => 'معکوس‌شده',
        'cancelled' => 'لغو‌شده',
        _ => status,
      };

  String _allocationStateLabel(PersonAllocationState state) => switch (state) {
        PersonAllocationState.notApplicable => 'غیرقابل‌کاربرد',
        PersonAllocationState.unapplied => 'بدون تخصیص',
        PersonAllocationState.partiallyAllocated => 'تخصیص جزئی',
        PersonAllocationState.fullyAllocated => 'تخصیص کامل',
      };

  /// The §4.2 drill-down: authoritative transaction details, allocation
  /// breakdown and the visible correction chain. Values only from the
  /// read-side detail; no navigation to a full document page is offered
  /// (no document viewer exists in the app yet — documented gap).
  Future<void> _showStatementDetail(String entryId) async {
    final db = AppScope.of(context).database;
    final detail = await PersonStatementRepository(db)
        .rowDetail(_storeId, widget.personId, entryId);
    if (!mounted || detail == null) return;
    final tokens = context.oniTokens;
    final display = AppScope.of(context).display;
    String money(int rial) {
      final m = formatMoneyDisplay(rial,
          displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
      return '${m.amountText} ${m.unitLabel}';
    }

    final row = detail.row;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          maxChildSize: 0.9,
          builder: (sheetContext, scrollController) => ListView(
            key: const Key('statement-detail-sheet'),
            controller: scrollController,
            padding: const EdgeInsets.all(OniTokens.space16),
            children: [
              Text('جزئیات تراکنش',
                  style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: OniTokens.space8),
              _infoRow(tokens, 'نوع رویداد', row.eventType),
              _infoRow(tokens, 'تاریخ',
                  '${row.effectiveJy}/${row.effectiveJm}/${row.effectiveJd}'),
              if (row.debitRial > 0)
                _infoRow(tokens, 'بدهکار', money(row.debitRial)),
              if (row.creditRial > 0)
                _infoRow(tokens, 'بستانکار', money(row.creditRial)),
              if (row.documentId != null) ...[
                _infoRow(tokens, 'نوع سند', row.documentType ?? '—'),
                _infoRow(tokens, 'شماره سند', row.finalNumber ?? '—'),
              ],
              if (row.documentNotes != null && row.documentNotes!.isNotEmpty)
                _infoRow(tokens, 'یادداشت سند', row.documentNotes!),
              if (row.obligationKind != null) ...[
                _infoRow(tokens, 'نوع تعهد', row.obligationKind!),
                if (row.obligationDirection != null)
                  _infoRow(tokens, 'جهت تعهد', row.obligationDirection!),
                if (row.obligationStatus != null)
                  _infoRow(tokens, 'وضعیت تعهد',
                      _obligationStatusLabel(row.obligationStatus!)),
                if (row.allocationState != PersonAllocationState.notApplicable)
                  _infoRow(tokens, 'وضعیت تخصیص',
                      _allocationStateLabel(row.allocationState)),
                if (row.obligationOriginalRial != null &&
                    row.obligationOriginalRial! > 0)
                  _infoRow(tokens, 'مبلغ اصلی تعهد',
                      money(row.obligationOriginalRial!)),
                if (row.allocatedRial > 0)
                  _infoRow(tokens, 'تخصیص‌شده', money(row.allocatedRial)),
              ],
              if (detail.allocations.isNotEmpty) ...[
                const SizedBox(height: OniTokens.space8),
                Text('خطوط تخصیص',
                    style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                for (final line in detail.allocations)
                  _infoRow(
                      tokens,
                      'تخصیص ${line.allocationOrder}'
                      '${line.installmentNo == null ? '' : ' (قسط ${line.installmentNo})'}',
                      money(line.amountRial)),
              ],
              if (detail.reversesEvent != null) ...[
                const SizedBox(height: OniTokens.space8),
                Text('زنجیره اصلاح',
                    style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                _infoRow(
                    tokens,
                    'معکوس‌کننده رویداد',
                    '${detail.reversesEvent!.eventType}'
                        '${detail.reversesEvent!.finalNumber == null ? '' : ' — سند ${detail.reversesEvent!.finalNumber}'}'),
              ],
              if (detail.reversedByEvents.isNotEmpty) ...[
                const SizedBox(height: OniTokens.space8),
                Text('اصلاح‌های بعدی',
                    style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                for (final link in detail.reversedByEvents)
                  _infoRow(
                      tokens,
                      '${link.eventType} — ${link.effectiveJy}/${link.effectiveJm}/${link.effectiveJd}',
                      link.finalNumber == null
                          ? '—'
                          : 'سند ${link.finalNumber}'),
              ],
              const SizedBox(height: OniTokens.space12),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('بستن'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // §4.4 invoices
  // ------------------------------------------------------------------

  Widget _documentsTab(OniTokens tokens) {
    final rows = _invoices ?? const <PersonInvoiceRow>[];
    if (rows.isEmpty) {
      return const StateMessageView(
          kind: SharedStateKind.empty, title: 'فاکتوری ثبت نشده است');
    }
    final display = AppScope.of(context).display;
    String money(int rial) {
      final m = formatMoneyDisplay(rial,
          displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
      return '${m.amountText} ${m.unitLabel}';
    }

    return ListView.builder(
      key: const Key('invoices-list'),
      padding: const EdgeInsets.all(OniTokens.space16),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        return InkWell(
          key: Key('invoice-row-$index'),
          onTap: () => unawaited(_showInvoiceDetail(row.documentId)),
          borderRadius: BorderRadius.circular(OniTokens.radiusCard),
          child: Container(
            margin: const EdgeInsets.only(bottom: OniTokens.space8),
            padding: const EdgeInsets.all(OniTokens.space12),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(OniTokens.radiusCard),
              border: Border.all(color: tokens.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                          '${_documentTypeLabel(row.documentType)}'
                          '${row.finalNumber == null ? '' : ' — ${row.finalNumber}'}',
                          style: TextStyle(
                              color: tokens.textPrimary, fontSize: 13)),
                    ),
                    if (row.hasReversal) _chip(tokens, 'اصلاح'),
                    if (row.obligationStatus != null)
                      _chip(tokens,
                          _obligationStatusLabel(row.obligationStatus!)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                    '${row.jy}/${row.jm}/${row.jd} — کل: '
                    '${money(row.totalRial)}',
                    style:
                        TextStyle(color: tokens.textSecondary, fontSize: 11)),
                const SizedBox(height: OniTokens.space4),
                // §5.1: original, allocated and remaining reconcile.
                Text('تخصیص‌شده: ${money(row.allocatedRial)}',
                    style: TextStyle(color: tokens.textPrimary, fontSize: 12)),
                Text('مانده فاکتور: ${money(row.remainingRial)}',
                    style: TextStyle(color: tokens.textPrimary, fontSize: 12)),
                if (row.dueJy != null)
                  Text('سررسید: ${row.dueJy}/${row.dueJm}/${row.dueJd}',
                      style:
                          TextStyle(color: tokens.textSecondary, fontSize: 11)),
              ],
            ),
          ),
        );
      },
    );
  }

  String _documentTypeLabel(String type) => switch (type) {
        'sale' => 'فاکتور فروش',
        'purchase' => 'فاکتور خرید',
        'sales_return' => 'برگشت فروش',
        'supplier_return' => 'برگشت خرید',
        'receipt' => 'رسید',
        'payment' => 'پرداخت',
        _ => type,
      };

  String _instrumentLabel(String type) => switch (type) {
        'cash' => 'نقدی',
        'card_terminal' => 'کارت‌خوان',
        'bank_transfer' => 'کارت‌به‌کارت',
        'cheque' => 'چک',
        'credit' => 'نسیه',
        _ => type,
      };

  String _chequeStatusLabel(String status) => switch (status) {
        'pending' => 'در انتظار',
        'issued' => 'صادرشده',
        'delivered' => 'تحویل‌شده',
        'deposited' => 'خرج شده',
        'collected' => 'وصول‌شده',
        'bounced' => 'برگشتی',
        'returned' => 'مسترد',
        'cancelled' => 'لغو‌شده',
        'replaced' => 'جایگزین‌شده',
        _ => status,
      };

  String _chequeEventTypeLabel(String type) => switch (type) {
        'created' => 'ایجاد',
        'delivered' => 'تحویل',
        'deposited' => 'خرج',
        'collected' => 'وصول',
        'bounced' => 'برگشت',
        'returned' => 'مسترد',
        'cancelled' => 'لغو',
        'replaced' => 'جایگزینی',
        _ => type,
      };

  /// The §4.4/§5.1 drill-down: per-obligation lines, related payments with
  /// instrument breakdown and allocations, and the linked reversal events.
  Future<void> _showInvoiceDetail(String documentId) async {
    final db = AppScope.of(context).database;
    final detail = await PersonInvoiceRepository(db)
        .detail(_storeId, documentId, _context);
    if (!mounted || detail == null) return;
    final tokens = context.oniTokens;
    final display = AppScope.of(context).display;
    String money(int rial) {
      final m = formatMoneyDisplay(rial,
          displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
      return '${m.amountText} ${m.unitLabel}';
    }

    final row = detail.row;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (sheetContext, scrollController) => ListView(
            key: const Key('invoice-detail-sheet'),
            controller: scrollController,
            padding: const EdgeInsets.all(OniTokens.space16),
            children: [
              Text('جزئیات فاکتور',
                  style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: OniTokens.space8),
              _infoRow(tokens, 'نوع سند', _documentTypeLabel(row.documentType)),
              _infoRow(tokens, 'شماره', row.finalNumber ?? '—'),
              _infoRow(tokens, 'تاریخ', '${row.jy}/${row.jm}/${row.jd}'),
              _infoRow(tokens, 'مبلغ کل', money(row.totalRial)),
              _infoRow(tokens, 'تخصیص‌شده', money(row.allocatedRial)),
              _infoRow(tokens, 'مانده', money(row.remainingRial)),
              if (row.notes != null && row.notes!.isNotEmpty)
                _infoRow(tokens, 'یادداشت', row.notes!),
              const SizedBox(height: OniTokens.space8),
              Text('تعهدها',
                  style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              if (detail.obligations.isEmpty)
                _infoRow(tokens, 'تعهد', '—')
              else
                for (final obligation in detail.obligations) ...[
                  _infoRow(tokens, 'وضعیت تعهد',
                      _obligationStatusLabel(obligation.status)),
                  _infoRow(tokens, 'مبلغ اصلی', money(obligation.originalRial)),
                  _infoRow(
                      tokens, 'تخصیص‌شده', money(obligation.allocatedRial)),
                  _infoRow(
                      tokens, 'مانده تعهد', money(obligation.remainingRial)),
                  if (obligation.dueJy != null)
                    _infoRow(tokens, 'سررسید',
                        '${obligation.dueJy}/${obligation.dueJm}/${obligation.dueJd}'),
                ],
              const SizedBox(height: OniTokens.space8),
              Text('پرداخت‌های مرتبط',
                  style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              if (detail.payments.isEmpty)
                _infoRow(tokens, 'پرداخت', '—')
              else
                for (final payment in detail.payments) ...[
                  _infoRow(
                      tokens,
                      '${payment.direction == 'in' ? 'دریافت' : 'پرداخت'} '
                          '${payment.jy}/${payment.jm}/${payment.jd}',
                      '${money(payment.amountRial)} (${payment.status})'),
                  if (payment.components.isNotEmpty)
                    _infoRow(
                        tokens,
                        'روش',
                        payment.components
                            .map((c) =>
                                '${_instrumentLabel(c.$1)} ${money(c.$2)}')
                            .join('، ')),
                  for (final allocation in payment.allocations)
                    _infoRow(
                        tokens,
                        'تخصیص ${allocation.allocationOrder}'
                        '${allocation.installmentNo == null ? '' : ' (قسط ${allocation.installmentNo})'}',
                        money(allocation.amountRial)),
                ],
              if (detail.reversals.isNotEmpty) ...[
                const SizedBox(height: OniTokens.space8),
                Text('اصلاح‌ها/معکوس‌سازی‌ها',
                    style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                for (final reversal in detail.reversals)
                  _infoRow(
                      tokens,
                      '${reversal.jy}/${reversal.jm}/${reversal.jd}',
                      reversal.finalNumber == null
                          ? '—'
                          : 'سند ${reversal.finalNumber}'),
              ],
              const SizedBox(height: OniTokens.space12),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('بستن'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // §4.5 installments
  // ------------------------------------------------------------------

  String _installmentStatusLabel(PersonInstallmentStatus status) =>
      switch (status) {
        PersonInstallmentStatus.unpaid => 'پرداخت‌نشده',
        PersonInstallmentStatus.partial => 'پرداخت جزئی',
        PersonInstallmentStatus.paid => 'پرداخت‌شده',
        PersonInstallmentStatus.overdue => 'عقب‌افتاده',
      };

  Widget _installmentsTab(OniTokens tokens) {
    if (_installmentsEnabled == false) {
      return const StateMessageView(
          kind: SharedStateKind.disabled, title: 'ماژول اقساط خاموش است');
    }
    final rows = _installments ?? const <PersonInstallmentRow>[];
    final summary = _installmentsSummary;
    final display = AppScope.of(context).display;
    String money(int rial) {
      final m = formatMoneyDisplay(rial,
          displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
      return '${m.amountText} ${m.unitLabel}';
    }

    return ListView(
      key: const Key('installments-list'),
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        if (summary != null) ...[
          Container(
            key: const Key('installment-summary'),
            padding: const EdgeInsets.all(OniTokens.space12),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(OniTokens.radiusCard),
              border: Border.all(color: tokens.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('خلاصه اقساط',
                    style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: OniTokens.space8),
                _infoRow(tokens, 'اقساط باز',
                    '${summary.openCount} — مانده ${money(summary.openRemainingRial)}'),
                _infoRow(tokens, 'عقب‌افتاده',
                    '${summary.overdueCount} — مانده ${money(summary.overdueRemainingRial)}'),
                _infoRow(tokens, 'پرداخت‌شده',
                    '${summary.paidCount} — ${money(summary.paidTotalRial)}'),
              ],
            ),
          ),
          const SizedBox(height: OniTokens.space8),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('installment-filter-from'),
                controller: _dueFromController,
                onSubmitted: (_) => unawaited(_load()),
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'سررسید از',
                  hintText: '1405/01/01',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: OniTokens.space8),
            Expanded(
              child: TextField(
                key: const Key('installment-filter-to'),
                controller: _dueToController,
                onSubmitted: (_) => unawaited(_load()),
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: 'سررسید تا',
                  hintText: '1405/12/29',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: OniTokens.space8),
        Wrap(
          spacing: OniTokens.space4,
          runSpacing: OniTokens.space4,
          children: [
            _filterChip(
              tokens,
              label: 'همه',
              selected: _installmentStatusFilter == null,
              onSelected: () {
                setState(() => _installmentStatusFilter = null);
                unawaited(_load());
              },
            ),
            for (final status in PersonInstallmentStatus.values)
              _filterChip(
                tokens,
                label: _installmentStatusLabel(status),
                selected: _installmentStatusFilter == status,
                onSelected: () {
                  setState(() => _installmentStatusFilter = status);
                  unawaited(_load());
                },
              ),
          ],
        ),
        const SizedBox(height: OniTokens.space8),
        if (rows.isEmpty)
          const StateMessageView(
              kind: SharedStateKind.empty, title: 'قسطی ثبت نشده است')
        else
          for (var index = 0; index < rows.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: OniTokens.space8),
              child: Container(
                key: Key('installment-row-$index'),
                padding: const EdgeInsets.all(OniTokens.space12),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(OniTokens.radiusCard),
                  border: Border.all(
                      color: rows[index].isOverdue
                          ? tokens.danger
                          : tokens.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                              'قسط ${rows[index].installmentNo} — '
                              '${money(rows[index].amountRial)}',
                              style: TextStyle(
                                  color: tokens.textPrimary, fontSize: 13)),
                        ),
                        if (rows[index].isOverdue) _chip(tokens, 'عقب‌افتاده'),
                        _chip(tokens,
                            _installmentStatusLabel(rows[index].status)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                        'سررسید: ${rows[index].dueJy}/'
                        '${rows[index].dueJm}/${rows[index].dueJd}',
                        style: TextStyle(
                            color: tokens.textSecondary, fontSize: 11)),
                    const SizedBox(height: OniTokens.space4),
                    Text('پرداخت‌شده: ${money(rows[index].paidRial)}',
                        style:
                            TextStyle(color: tokens.textPrimary, fontSize: 12)),
                    Text('مانده: ${money(rows[index].remainingRial)}',
                        style:
                            TextStyle(color: tokens.textPrimary, fontSize: 12)),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  // ------------------------------------------------------------------
  // §4.6 cheques
  // ------------------------------------------------------------------

  Widget _chequesTab(OniTokens tokens) {
    if (_chequesEnabled == false) {
      return const StateMessageView(
          kind: SharedStateKind.disabled, title: 'ماژول چک خاموش است');
    }
    final rows = _cheques ?? const <PersonChequeRow>[];
    final pending = _pendingCheques;
    final display = AppScope.of(context).display;
    String money(int rial) {
      final m = formatMoneyDisplay(rial,
          displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
      return '${m.amountText} ${m.unitLabel}';
    }

    Widget section(
        String label, List<PersonChequeRow> sectionRows, String emptyText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: OniTokens.space4),
            child: Text(label,
                style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
          if (sectionRows.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: OniTokens.space8),
              child: Text(emptyText,
                  style: TextStyle(color: tokens.textSecondary, fontSize: 12)),
            )
          else
            for (var index = 0; index < sectionRows.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: OniTokens.space8),
                child: _chequeCard(
                    tokens,
                    sectionRows[index],
                    sectionRows[index].direction == 'received'
                        ? 'received-$index'
                        : 'issued-$index',
                    money),
              ),
        ],
      );
    }

    return ListView(
      key: const Key('cheques-list'),
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        if (pending != null && pending.$1 > 0)
          Container(
            key: const Key('cheque-pending-summary'),
            padding: const EdgeInsets.all(OniTokens.space12),
            margin: const EdgeInsets.only(bottom: OniTokens.space8),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(OniTokens.radiusCard),
              border: Border.all(color: tokens.warning),
            ),
            child: Text(
              'چک‌های در انتظار وصول: ${pending.$1} — '
              '${money(pending.$2)} (مستقل از مانده بدهی و نقد تلقی نمی‌شود)',
              style: TextStyle(color: tokens.textSecondary, fontSize: 12),
            ),
          ),
        section(
          'چک‌های دریافتی',
          rows.where((r) => r.direction == 'received').toList(),
          'چک دریافتی ثبت نشده است',
        ),
        section(
          'چک‌های پرداختی',
          rows.where((r) => r.direction == 'issued').toList(),
          'چک پرداختی ثبت نشده است',
        ),
      ],
    );
  }

  Widget _chequeCard(
    OniTokens tokens,
    PersonChequeRow row,
    String keySuffix,
    String Function(int) money,
  ) {
    return InkWell(
      key: Key('cheque-row-$keySuffix'),
      onTap: () => unawaited(_showChequeDetail(row.chequeId)),
      borderRadius: BorderRadius.circular(OniTokens.radiusCard),
      child: Container(
        padding: const EdgeInsets.all(OniTokens.space12),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(OniTokens.radiusCard),
          border: Border.all(color: tokens.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                      'چک ${row.chequeNumber} — ${money(row.amountRial)}',
                      style:
                          TextStyle(color: tokens.textPrimary, fontSize: 13)),
                ),
                _chip(tokens, _chequeStatusLabel(row.status)),
              ],
            ),
            const SizedBox(height: 2),
            Text('بانک: ${row.bankName}',
                style: TextStyle(color: tokens.textSecondary, fontSize: 11)),
            Text('سررسید: ${row.dueJy}/${row.dueJm}/${row.dueJd}',
                style: TextStyle(color: tokens.textSecondary, fontSize: 11)),
            if (row.documentNumber != null)
              Text('سند مرتبط: ${row.documentNumber}',
                  style: TextStyle(color: tokens.textSecondary, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  /// The §4.6 detail: full cheque info, the chronological status history,
  /// the D-127 transfer chain (holder/current location) and the related
  /// payment/document. Lifecycle operations are out of scope here. The
  /// effective settlement policy has no authoritative storage and is not
  /// displayed (documented gap, PR #29).
  Future<void> _showChequeDetail(String chequeId) async {
    final db = AppScope.of(context).database;
    final repo = PersonChequesRepository(db);
    final rows = await repo.rows(_storeId, widget.personId);
    PersonChequeRow? matched;
    for (final candidate in rows) {
      if (candidate.chequeId == chequeId) {
        matched = candidate;
        break;
      }
    }
    if (!mounted) return;
    // A final local keeps the null-promotion valid inside the sheet
    // builder closures below.
    final row = matched;
    if (row == null) return;
    final history = await repo.history(_storeId, chequeId);
    final transfers = await repo.transfers(_storeId, chequeId);
    if (!mounted) return;
    final tokens = context.oniTokens;
    final display = AppScope.of(context).display;
    String money(int rial) {
      final m = formatMoneyDisplay(rial,
          displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
      return '${m.amountText} ${m.unitLabel}';
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (sheetContext, scrollController) => ListView(
            key: const Key('cheque-detail-sheet'),
            controller: scrollController,
            padding: const EdgeInsets.all(OniTokens.space16),
            children: [
              Text('جزئیات چک',
                  style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: OniTokens.space8),
              _infoRow(tokens, 'شماره', row.chequeNumber),
              _infoRow(tokens, 'بانک', row.bankName),
              _infoRow(tokens, 'مبلغ', money(row.amountRial)),
              _infoRow(tokens, 'جهت',
                  row.direction == 'received' ? 'دریافتی' : 'پرداختی'),
              _infoRow(tokens, 'وضعیت', _chequeStatusLabel(row.status)),
              if (row.issueJy != null)
                _infoRow(tokens, 'تاریخ صدور',
                    '${row.issueJy}/${row.issueJm}/${row.issueJd}'),
              _infoRow(
                  tokens, 'سررسید', '${row.dueJy}/${row.dueJm}/${row.dueJd}'),
              if (row.documentNumber != null)
                _infoRow(tokens, 'سند مرتبط', row.documentNumber!),
              if (row.paymentId != null)
                _infoRow(tokens, 'پرداخت مرتبط', row.paymentId!),
              _infoRow(
                  tokens, 'دارنده/محل فعلی', row.currentHolderLabel ?? '—'),
              if (row.lastTransferJy != null)
                _infoRow(tokens, 'آخرین انتقال',
                    '${row.lastTransferJy}/${row.lastTransferJm}/${row.lastTransferJd}'),
              if (row.attachmentCount > 0)
                _infoRow(tokens, 'پیوست تصویر',
                    '${row.attachmentCount} پیوست ثبت شده'),
              if (row.notes != null && row.notes!.isNotEmpty)
                _infoRow(tokens, 'یادداشت', row.notes!),
              if (transfers.isNotEmpty) ...[
                const SizedBox(height: OniTokens.space8),
                Text('زنجیره واگذاری',
                    style: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                for (final transfer in transfers)
                  _infoRow(
                      tokens,
                      'انتقال ${transfer.transferSequence} — '
                          '${transfer.jy}/${transfer.jm}/${transfer.jd}',
                      '${transfer.fromHolderLabel} ← ${transfer.toHolderLabel}'),
              ],
              const SizedBox(height: OniTokens.space8),
              Text('تاریخچه وضعیت',
                  style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
              if (history.isEmpty)
                _infoRow(tokens, 'رویداد', '—')
              else
                for (final event in history)
                  _infoRow(
                      tokens,
                      '${_chequeEventTypeLabel(event.eventType)} — '
                      '${event.jy}/${event.jm}/${event.jd}',
                      event.reason ?? '—'),
              const SizedBox(height: OniTokens.space12),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('بستن'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // §4.7 info
  // ------------------------------------------------------------------

  Widget _profileTab(OniTokens tokens) {
    final person = _person!;
    final details = _details;
    final display = AppScope.of(context).display;
    String money(int rial) {
      final m = formatMoneyDisplay(rial,
          displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
      return '${m.amountText} ${m.unitLabel}';
    }

    String contactTypeLabel(String type) => switch (type) {
          'phone' => 'تلفن',
          'mobile' => 'موبایل',
          'email' => 'ایمیل',
          'address' => 'نشانی',
          'website' => 'وب‌سایت',
          _ => 'سایر',
        };
    final usage = _creditUsage;
    final summary = _periodSummary;
    final isCustomer = _context == PersonStatementContext.customer;
    return ListView(
      key: const Key('profile-list'),
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        _infoCard(tokens, 'مشخصات', [
          _infoRow(tokens, 'نام', person.displayName),
          if (person.personKind == 'cash_customer')
            _infoRow(tokens, 'نوع', 'مشتری نقدی (بدون حساب)'),
          _infoRow(tokens, 'نقش‌ها', person.roles.map(_roleLabel).join('، ')),
          _infoRow(tokens, 'وضعیت', person.isArchived ? 'آرشیو' : 'فعال'),
          if (details?.companyName != null && details!.companyName!.isNotEmpty)
            _infoRow(tokens, 'شرکت', details.companyName!),
          if (details?.nationalId != null && details!.nationalId!.isNotEmpty)
            _infoRow(tokens, 'شناسه ملی', details.nationalId!),
        ]),
        const SizedBox(height: OniTokens.space8),
        if (details != null && details.contacts.isNotEmpty) ...[
          _infoCardWithKey(tokens, 'اطلاعات تماس', 'info-contacts', [
            for (final contact in details.contacts)
              _infoRow(
                  tokens,
                  '${contactTypeLabel(contact.contactType)}'
                  '${contact.isPrimary ? ' (اصلی)' : ''}',
                  contact.contactValue),
          ]),
          const SizedBox(height: OniTokens.space8),
        ],
        if (details?.notes != null && details!.notes!.isNotEmpty) ...[
          _infoCard(tokens, 'یادداشت', [
            Text(details.notes!,
                style: TextStyle(color: tokens.textPrimary, fontSize: 13)),
          ]),
          const SizedBox(height: OniTokens.space8),
        ],
        if (details?.defaultSalePriceKind != null ||
            details?.creditLimitRial != null) ...[
          _infoCardWithKey(tokens, 'اعتبار و قیمت‌گذاری', 'info-credit', [
            if (details?.defaultSalePriceKind != null)
              _infoRow(
                  tokens,
                  'قیمت پیش‌فرض فروش',
                  switch (details!.defaultSalePriceKind) {
                    'sale_1' => 'قیمت ۱',
                    'sale_2' => 'قیمت ۲',
                    'sale_3' => 'قیمت ۳',
                    _ => details.defaultSalePriceKind!,
                  }),
            if (details?.creditLimitRial != null)
              _infoRow(tokens, 'سقف اعتبار', money(details!.creditLimitRial!)),
            if (isCustomer && usage != null && usage.applicable)
              _infoRow(tokens, 'مصرف سقف',
                  '${money(usage.usedRial)} از ${money(usage.limitRial ?? 0)}'),
          ]),
          const SizedBox(height: OniTokens.space8),
        ],
        _infoCardWithKey(tokens, 'خلاصه خرید و فروش', 'info-period-summary', [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('period-filter-from'),
                  controller: _periodFromController,
                  onSubmitted: (_) => unawaited(_load()),
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'از تاریخ',
                    hintText: '1405/01/01',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: OniTokens.space8),
              Expanded(
                child: TextField(
                  key: const Key('period-filter-to'),
                  controller: _periodToController,
                  onSubmitted: (_) => unawaited(_load()),
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'تا تاریخ',
                    hintText: '1405/12/29',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: OniTokens.space8),
          if (summary != null) ...[
            _infoRow(tokens, isCustomer ? 'فروش' : 'خرید',
                '${summary.invoiceCount} سند — ${money(summary.invoiceTotalRial)}'),
            _infoRow(tokens, isCustomer ? 'برگشت فروش' : 'برگشت خرید',
                '${summary.returnCount} سند — ${money(summary.returnTotalRial)}'),
          ],
        ]),
        const SizedBox(height: OniTokens.space8),
        Text(
          'مانده افتتاحیه و تاریخچه مالی از مسیر ویرایش عادی مشخصات قابل تغییر نیستند (D-165).',
          key: const Key('profile-opening-note'),
          style: TextStyle(color: tokens.textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  Widget _infoCard(OniTokens tokens, String title, List<Widget> children) {
    return _infoCardWithKey(tokens, title, null, children);
  }

  Widget _infoCardWithKey(
    OniTokens tokens,
    String title,
    String? key,
    List<Widget> children,
  ) {
    return Container(
      key: key == null ? null : Key(key),
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  color: tokens.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: OniTokens.space8),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(OniTokens tokens, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: TextStyle(color: tokens.textSecondary, fontSize: 12)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(color: tokens.textPrimary, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _chip(OniTokens tokens, String label) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: OniTokens.space8, vertical: 2),
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label,
          style: TextStyle(color: tokens.textSecondary, fontSize: 11)),
    );
  }

  String _roleLabel(String role) => switch (role) {
        'customer' => 'مشتری',
        'supplier' => 'تأمین‌کننده',
        'employee' => 'کارمند',
        _ => 'سایر',
      };
}
