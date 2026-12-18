// People list — the approved People destination (product design §14,
// person-account.md §§2.1/3, D-146 tokens, D-150/D-151 composition).
//
// Approved composition: header with the new-person action, full-width search
// (name and phone, Persian/Arabic normalized), the five approved filter
// tabs, the authoritative gross receivable/payable summary shown separately
// (never netted), role chips + balance direction + last transaction per row,
// the approved sorts, and the empty/loading/error states. All balances come
// from the authoritative view; the UI computes nothing.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/app_services.dart';
import '../../app/theme/oni_tokens.dart';
import '../shared/money_display.dart';
import '../shared/state_views.dart';
import 'data/people_repositories.dart';
import 'person_account_page.dart';
import 'person_form_page.dart';

class PeopleListPage extends StatefulWidget {
  const PeopleListPage({super.key});

  @override
  State<PeopleListPage> createState() => _PeopleListPageState();
}

class _PeopleListPageState extends State<PeopleListPage> {
  List<PeopleListRow>? _rows;
  PeopleListSummary? _summary;
  String? _error;
  bool _loading = true;

  PeopleFilter _filter = PeopleFilter.all;
  PeopleSort _sort = PeopleSort.nameAsc;
  bool _archivedOnly = false;
  String _searchText = '';
  final TextEditingController _searchController = TextEditingController();

  PeopleListRepository? _repo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _repo ??= PeopleListRepository(AppScope.of(context).database);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final services = AppScope.of(context);
      final storeId = services.settings!.storeId;
      final (rows, summary) = await _repo!.query(
        storeId,
        searchText: _searchText,
        filter: _filter,
        sort: _sort,
        archivedOnly: _archivedOnly,
      );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _summary = summary;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    final display = AppScope.of(context).display;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        title: const Text('اشخاص'),
        actions: [
          IconButton(
            key: const Key('people-archived-toggle'),
            tooltip: _archivedOnly ? 'نمایش فعال‌ها' : 'نمایش آرشیو',
            isSelected: _archivedOnly,
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () {
              setState(() => _archivedOnly = !_archivedOnly);
              _load();
            },
          ),
          IconButton(
            key: const Key('people-new-person'),
            tooltip: 'شخص جدید',
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const PersonFormPage(),
              ));
              unawaited(_load());
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                OniTokens.space16, OniTokens.space8, OniTokens.space16, 0),
            child: TextField(
              key: const Key('people-search'),
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              onChanged: (value) {
                _searchText = value;
              },
              decoration: const InputDecoration(
                hintText: 'جست‌وجوی نام یا شماره تلفن',
                prefixIcon: Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: OniTokens.space16, vertical: OniTokens.space8),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<int>(
                    key: const Key('people-filters'),
                    segments: const [
                      ButtonSegment(value: 0, label: Text('همه')),
                      ButtonSegment(value: 1, label: Text('مشتری‌ها')),
                      ButtonSegment(value: 2, label: Text('تأمین‌کننده‌ها')),
                      ButtonSegment(value: 3, label: Text('بدهکاران')),
                      ButtonSegment(value: 4, label: Text('بستانکاران')),
                    ],
                    selected: {_filter.index},
                    onSelectionChanged: (selection) {
                      setState(
                          () => _filter = PeopleFilter.values[selection.first]);
                      unawaited(_load());
                    },
                  ),
                ),
                const SizedBox(width: OniTokens.space8),
                PopupMenuButton<PeopleSort>(
                  key: const Key('people-sort'),
                  tooltip: 'مرتب‌سازی',
                  icon: const Icon(Icons.sort),
                  onSelected: (sort) {
                    setState(() => _sort = sort);
                    unawaited(_load());
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                        value: PeopleSort.nameAsc, child: Text('نام')),
                    PopupMenuItem(
                        value: PeopleSort.balanceDesc, child: Text('مانده')),
                    PopupMenuItem(
                        value: PeopleSort.lastTransactionDesc,
                        child: Text('آخرین تراکنش')),
                  ],
                ),
              ],
            ),
          ),
          if (_summary != null)
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: OniTokens.space16),
              child: _summaryRow(tokens, display),
            ),
          const SizedBox(height: OniTokens.space4),
          Expanded(child: _body(tokens, display)),
        ],
      ),
    );
  }

  Widget _summaryRow(OniTokens tokens, DisplaySettings display) {
    final summary = _summary!;
    final receivable = formatMoneyDisplay(summary.totalReceivableRial,
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    final payable = formatMoneyDisplay(summary.totalPayableRial,
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    return Container(
      key: const Key('people-summary'),
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryCell(tokens, 'جمع طلب از مشتری‌ها',
                '${receivable.amountText} ${receivable.unitLabel}',
                color: tokens.success),
          ),
          Container(width: 1, height: 36, color: tokens.border),
          Expanded(
            child: _summaryCell(tokens, 'جمع بدهی به تأمین‌کننده‌ها',
                '${payable.amountText} ${payable.unitLabel}',
                color: tokens.danger),
          ),
        ],
      ),
    );
  }

  Widget _summaryCell(OniTokens tokens, String label, String value,
      {required Color color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(color: tokens.textSecondary, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _body(OniTokens tokens, DisplaySettings display) {
    if (_loading) {
      return const StateMessageView(
          kind: SharedStateKind.loading, title: 'در حال بارگذاری…');
    }
    if (_error != null) {
      return StateMessageView(
        kind: SharedStateKind.error,
        title: 'خطا در بارگذاری اشخاص',
        explanation: _error,
        actionLabel: 'تلاش مجدد',
        onAction: _load,
      );
    }
    final rows = _rows!;
    if (rows.isEmpty) {
      return StateMessageView(
        kind: SharedStateKind.empty,
        title: _archivedOnly ? 'شخص آرشیوشده‌ای نیست' : 'شخصی ثبت نشده است',
        explanation:
            _searchText.isEmpty ? null : 'نتیجه‌ای برای این جست‌وجو یافت نشد',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(OniTokens.space16),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: OniTokens.space8),
      itemBuilder: (context, index) {
        final row = rows[index];
        return _personCard(tokens, display, row);
      },
    );
  }

  Widget _personCard(
      OniTokens tokens, DisplaySettings display, PeopleListRow row) {
    final money = formatMoneyDisplay(row.netBalanceRial.abs(),
        displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    final directionLabel = row.netBalanceRial > 0
        ? 'بدهکار'
        : row.netBalanceRial < 0
            ? 'بستانکار'
            : 'تسویه';
    final directionColor = row.netBalanceRial > 0
        ? tokens.danger
        : row.netBalanceRial < 0
            ? tokens.success
            : tokens.textSecondary;
    final lastTxn = row.lastTransactionJy == null
        ? null
        : '${row.lastTransactionJy}/${row.lastTransactionJm}/${row.lastTransactionJd}';
    return Card(
      margin: EdgeInsets.zero,
      color: tokens.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        side: BorderSide(color: tokens.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => PersonAccountPage(personId: row.id),
          ));
          unawaited(_load());
        },
        child: Padding(
          padding: const EdgeInsets.all(OniTokens.space12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (row.isArchived)
                    Padding(
                      padding: const EdgeInsets.only(left: OniTokens.space8),
                      child: Text('آرشیو',
                          style: TextStyle(
                              color: tokens.textSecondary, fontSize: 11)),
                    ),
                ],
              ),
              const SizedBox(height: OniTokens.space4),
              Wrap(
                spacing: OniTokens.space4,
                runSpacing: OniTokens.space4,
                children: [
                  for (final role in row.roles) _roleChip(tokens, role),
                  if (row.customerGroupName != null)
                    _roleChip(tokens, row.customerGroupName!),
                ],
              ),
              const SizedBox(height: OniTokens.space8),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${money.amountText} ${money.unitLabel}',
                            style: TextStyle(
                                color: tokens.textPrimary, fontSize: 13)),
                        Text(directionLabel,
                            style:
                                TextStyle(color: directionColor, fontSize: 11)),
                      ],
                    ),
                  ),
                  if (lastTxn != null)
                    Text('آخرین: $lastTxn',
                        style: TextStyle(
                            color: tokens.textSecondary, fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleChip(OniTokens tokens, String label) {
    const roleLabels = {
      'customer': 'مشتری',
      'supplier': 'تأمین‌کننده',
      'employee': 'کارمند',
      'other': 'سایر',
    };
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: OniTokens.space8, vertical: 2),
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(roleLabels[label] ?? label,
          style: TextStyle(color: tokens.textSecondary, fontSize: 11)),
    );
  }
}
