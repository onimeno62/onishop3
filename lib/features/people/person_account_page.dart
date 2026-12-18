// Person account — the five approved surfaces (person-account.md §§4/10,
// D-150 structural, D-151 visual; person-account-ledger-and-reconciliation.md).
//
// The header shows one authoritative balance with its direction, the compact
// transition on scroll, and the role chips; the five tabs are statement,
// invoices, installments, cheques and profile. Every figure comes from the
// authoritative tables (v_person_balances / person_ledger_entries); the UI
// never recomputes balances. Customer and supplier contexts stay separate —
// no netting. The D-165 one-time opening-balance action is offered only
// while the role account has no financial activity (the use case re-validates
// fail-closed). Cheque/installment tabs honor the module-off rules and C-3c
// is never rendered. Statement PDF export is a documented gap (no approved
// export infrastructure yet).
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
  List<PersonStatementRow>? _statement;
  List<Map<String, Object?>>? _invoices;
  List<Map<String, Object?>>? _installments;
  List<Map<String, Object?>>? _cheques;
  bool? _chequesEnabled;
  bool? _installmentsEnabled;
  Set<String> _openingEligibleRoles = <String>{};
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

  Future<void> _load() async {
    final db = AppScope.of(context).database;
    try {
      final person = await _personRepo!.byId(_storeId, widget.personId);
      if (person == null) {
        throw StateError('person not found');
      }
      final balances = await PersonBalancesRepository(db).forStore(_storeId);
      final balance = balances
          .where((b) => b.personId == widget.personId)
          .toList()
          .firstOrNull;
      final statement =
          await _statementRepo!.statement(_storeId, widget.personId);
      final openingEligibleRoles = await _statementRepo!
          .openingBalanceEligibleRoles(_storeId, widget.personId);
      final invoices = await db.query(
        "SELECT id, document_type, status, final_number, document_jy,"
        ' document_jm, document_jd, total_rial FROM documents'
        ' WHERE store_id = ? AND person_id = ?'
        " AND document_type IN ('sale','purchase','sales_return',"
        "'supplier_return') ORDER BY document_jy DESC, document_jm DESC,"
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
        _statement = statement;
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
    final person = _person!;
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
    final net = balance?.netBalanceRial ?? 0;
    final display = AppScope.of(context).display;
    final money = formatMoneyDisplay(net.abs(),
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    final directionLabel = net > 0
        ? 'بدهکار'
        : net < 0
            ? 'بستانکار'
            : 'تسویه';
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
          const SizedBox(height: OniTokens.space8),
          Text('${money.amountText} ${money.unitLabel}',
              key: const Key('person-balance'),
              style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700)),
          Text(directionLabel,
              style: TextStyle(
                  color: net > 0
                      ? tokens.danger
                      : net < 0
                          ? tokens.success
                          : tokens.textSecondary,
                  fontSize: 12)),
        ],
      ),
    );
  }

  Widget _statementTab(OniTokens tokens) {
    final rows = _statement ?? const <PersonStatementRow>[];
    if (rows.isEmpty) {
      return Column(
        children: [
          const SizedBox(height: OniTokens.space16),
          StateMessageView(
            kind: SharedStateKind.empty,
            title: 'گردشی در حساب ثبت نشده است',
            explanation: _openingBalanceActionAvailable
                ? 'در صورت نیاز، مانده افتتاحیه از اقدام یک‌باره ثبت می‌شود'
                : null,
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(OniTokens.space16),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: OniTokens.space8),
      itemBuilder: (context, index) {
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
              Text(
                  'مانده تجمعی: ${formatMoneyDisplay(row.runningBalanceRial.abs(), displayUnit: AppScope.of(context).display.moneyUnit, digitStyle: AppScope.of(context).display.digitStyle).amountText}',
                  style: TextStyle(color: tokens.textSecondary, fontSize: 11)),
            ],
          ),
        );
      },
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
