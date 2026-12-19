// Person account — the five approved surfaces (person-account.md §§4/10,
// D-150 structural, D-151 visual; person-account-ledger-and-reconciliation.md).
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
// Cheque/installment tabs honor the module-off rules and C-3c is never
// rendered. Statement PDF export stays a documented gap: no approved export
// infrastructure exists yet (see PR #29 issue #30 section C).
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
import 'data/person_repository.dart';
import 'person_form_page.dart';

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
  PersonBalanceRow? _balance;
  PersonStatementResult? _statement;
  List<Map<String, Object?>>? _invoices;
  List<Map<String, Object?>>? _installments;
  List<Map<String, Object?>>? _cheques;
  bool? _chequesEnabled;
  bool? _installmentsEnabled;
  Set<String> _openingEligibleRoles = <String>{};

  /// The active account context. Dual-role people switch between the two
  /// approved contexts; single-role people are pinned to their role.
  PersonStatementContext _context = PersonStatementContext.customer;
  bool _loading = true;
  String? _error;

  PersonRepository? _personRepo;
  PersonStatementRepository? _statementRepo;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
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
    setState(() => _context = context);
    unawaited(_load());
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
      final balances = await PersonBalancesRepository(db).forStore(_storeId);
      final balance = balances
          .where((b) => b.personId == widget.personId)
          .toList()
          .firstOrNull;
      final statementResult = await _statementRepo!.statement(
        _storeId,
        widget.personId,
        context: _context,
      );
      final openingEligibleRoles = await _statementRepo!
          .openingBalanceEligibleRoles(_storeId, widget.personId);
      final documentTypes = _context == PersonStatementContext.customer
          ? "('sale','sales_return')"
          : "('purchase','supplier_return')";
      final invoices = await db.query(
        'SELECT id, document_type, status, final_number, document_jy,'
        ' document_jm, document_jd, total_rial FROM documents'
        ' WHERE store_id = ? AND person_id = ?'
        " AND document_type IN $documentTypes ORDER BY document_jy DESC,"
        ' document_jm DESC,'
        ' document_jd DESC',
        [_storeId, widget.personId],
      );
      final installments = await db.query(
        'SELECT i.id, i.installment_no, i.due_jy, i.due_jm, i.due_jd,'
        ' i.amount_rial, ob.status AS obligation_status'
        ' FROM installments i JOIN obligations ob'
        '  ON ob.store_id = i.store_id AND ob.id = i.obligation_id'
        ' WHERE i.store_id = ? AND ob.person_id = ?'
        ' ORDER BY i.due_jy, i.due_jm, i.due_jd',
        [_storeId, widget.personId],
      );
      final cheques = await db.query(
        'SELECT id, direction, amount_rial, due_jy, due_jm, due_jd,'
        ' current_status, cheque_number, bank_key FROM cheques'
        ' WHERE store_id = ? AND person_id = ?'
        ' ORDER BY due_jy, due_jm, due_jd',
        [_storeId, widget.personId],
      );
      final moduleRow = await db.queryOne(
        "SELECT COALESCE(GROUP_CONCAT(module_id), '') AS enabled"
        ' FROM store_modules WHERE store_id = ? AND is_enabled = 1',
        [_storeId],
      );
      final enabled = ((moduleRow?['enabled'] as String?) ?? '').split(',');
      if (!mounted) return;
      setState(() {
        _person = person;
        _balance = balance;
        _statement = statementResult;
        _openingEligibleRoles = openingEligibleRoles;
        _invoices = invoices;
        _installments = installments;
        _cheques = cheques;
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
        ],
      ),
    );
  }

  Widget _header(OniTokens tokens) {
    final person = _person!;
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
          ],
          if (balance != null && balance.hasUnclassifiedEntries) ...[
            const SizedBox(height: OniTokens.space4),
            // Fail-closed partial-data marker (§8): ledger rows exist that no
            // role context can attribute; the totals must not be presented
            // as complete.
            Text(
              '${balance.unclassifiedEntryCount} ردیف دفتر قابل انتساب به نقش نیست؛ مانده نمایش‌داده‌شده کامل نیست.',
              key: const Key('person-unclassified-warning'),
              style: TextStyle(color: tokens.danger, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statementTab(OniTokens tokens) {
    final result = _statement;
    final rows = result?.rows ?? const <PersonStatementRow>[];
    if (rows.isEmpty) {
      return Column(
        children: [
          if (result != null && !result.isComplete)
            _unclassifiedBanner(tokens, result),
          const SizedBox(height: OniTokens.space16),
          StateMessageView(
            kind: SharedStateKind.empty,
            title: 'گردشی در این حساب ثبت نشده است',
            explanation: _openingBalanceActionAvailable
                ? 'در صورت نیاز، مانده افتتاحیه از اقدام یک‌باره ثبت می‌شود'
                : null,
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(OniTokens.space16),
      itemCount: rows.length + (result!.isComplete ? 0 : 1),
      separatorBuilder: (_, __) => const SizedBox(height: OniTokens.space8),
      itemBuilder: (context, index) {
        if (index == rows.length) {
          return _unclassifiedBanner(tokens, result);
        }
        final row = rows[index];
        final money = formatMoneyDisplay(
          (row.debitRial - row.creditRial).abs(),
          displayUnit: AppScope.of(context).display.moneyUnit,
          digitStyle: AppScope.of(context).display.digitStyle,
        );
        final description = switch (row.eventType) {
          'opening_balance' => 'مانده افتتاحیه',
          'document_reversed' => 'سند اصلاحی/معکوس',
          _ => 'تراکنش',
        };
        final running = row.runningBalanceRial;
        final runningMoney = formatMoneyDisplay(
          running.abs(),
          displayUnit: AppScope.of(context).display.moneyUnit,
          digitStyle: AppScope.of(context).display.digitStyle,
        );
        final runningDirection = running > 0
            ? 'بدهکار'
            : running < 0
                ? 'بستانکار'
                : 'تسویه';
        return Container(
          key: Key('statement-row-$index'),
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
                            style: TextStyle(
                                color: tokens.success, fontSize: 12))),
                ],
              ),
              if (result.isComplete)
                Text(
                    'مانده تجمعی: ${runningMoney.amountText} ${runningMoney.unitLabel} ($runningDirection)',
                    style:
                        TextStyle(color: tokens.textSecondary, fontSize: 11)),
            ],
          ),
        );
      },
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

  Widget _documentsTab(OniTokens tokens) {
    final rows = _invoices ?? const <Map<String, Object?>>[];
    if (rows.isEmpty) {
      return const StateMessageView(
          kind: SharedStateKind.empty, title: 'فاکتوری ثبت نشده است');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(OniTokens.space16),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        return Card(
          margin: const EdgeInsets.only(bottom: OniTokens.space8),
          color: tokens.surface,
          child: ListTile(
            title: Text('${row['document_type']} — ${row['final_number']}'),
            subtitle: Text(
                '${row['document_jy']}/${row['document_jm']}/${row['document_jd']} — ${row['total_rial']} ریال'),
            trailing: Text('${row['status']}'),
          ),
        );
      },
    );
  }

  Widget _installmentsTab(OniTokens tokens) {
    if (_installmentsEnabled == false) {
      return const StateMessageView(
          kind: SharedStateKind.disabled, title: 'ماژول اقساط خاموش است');
    }
    final rows = _installments ?? const <Map<String, Object?>>[];
    if (rows.isEmpty) {
      return const StateMessageView(
          kind: SharedStateKind.empty, title: 'قسطی ثبت نشده است');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(OniTokens.space16),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        return Card(
          margin: const EdgeInsets.only(bottom: OniTokens.space8),
          color: tokens.surface,
          child: ListTile(
            title: Text(
                'قسط ${row['installment_no']} — ${row['amount_rial']} ریال'),
            subtitle: Text(
                'سررسید: ${row['due_jy']}/${row['due_jm']}/${row['due_jd']}'),
            trailing: Text('${row['obligation_status']}'),
          ),
        );
      },
    );
  }

  Widget _chequesTab(OniTokens tokens) {
    if (_chequesEnabled == false) {
      return const StateMessageView(
          kind: SharedStateKind.disabled, title: 'ماژول چک خاموش است');
    }
    final rows = _cheques ?? const <Map<String, Object?>>[];
    if (rows.isEmpty) {
      return const StateMessageView(
          kind: SharedStateKind.empty, title: 'چکی ثبت نشده است');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(OniTokens.space16),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        return Card(
          margin: const EdgeInsets.only(bottom: OniTokens.space8),
          color: tokens.surface,
          child: ListTile(
            title:
                Text('چک ${row['cheque_number']} — ${row['amount_rial']} ریال'),
            subtitle: Text(
                '${row['direction'] == 'received' ? 'دریافتی' : 'پرداختی'} — سررسید ${row['due_jy']}/${row['due_jm']}/${row['due_jd']}'),
            trailing: Text('${row['current_status']}'),
          ),
        );
      },
    );
  }

  Widget _profileTab(OniTokens tokens) {
    final person = _person!;
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        _infoCard(tokens, 'مشخصات', [
          _infoRow(tokens, 'نام', person.displayName),
          if (person.personKind == 'cash_customer')
            _infoRow(tokens, 'نوع', 'مشتری نقدی (بدون حساب)'),
          _infoRow(tokens, 'نقش‌ها', person.roles.map(_roleLabel).join('، ')),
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
    return Container(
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
            width: 80,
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
