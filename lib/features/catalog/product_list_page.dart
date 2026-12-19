// Product list — the approved Products destination (product-list.md §10-§12,
// D-142/D-143/D-144/D-147, D-146 visual tokens).
//
// Approved composition: compact header (title + excel import + new product),
// full-width search with the RTL-end scan affordance, collapsible summary
// (count + authoritative inventory value at purchase cost), status chips +
// warehouse selector + view modes, the four approved view modes, per-row
// cart action with a separate 48dp target, the D-144 active-invoice bar
// position above bottom navigation (rendered here as the sales-unavailable
// boundary — the sales module ships in a later Stage 1 module), and the
// approved state matrix. All values are read from authoritative sources.
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../shared/catalog_clock.dart';
import '../shared/digit_utils.dart';
import '../shared/ltr_isolate.dart';
import '../shared/money_display.dart';
import '../shared/state_views.dart';
import '../../../core/database/db_access.dart';
import 'catalog_strings.dart';
import 'data/catalog_repositories.dart';
import 'data/catalog_usecases.dart';
import 'category_management_page.dart';
import 'product_form_page.dart';
import 'product_quick_add_page.dart';
import 'product_details_page.dart';

enum _ProductListViewMode { compact, card, grid, table }

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  List<ProductListRow>? _rows;
  ProductListSummary? _summary;
  List<Map<String, Object?>>? _warehouses;
  String? _error;
  bool _loading = true;
  bool _controlsCollapsed = false;
  double _scrollDownAccumulated = 0;
  double _scrollUpAccumulated = 0;

  String _stockStatus = 'all';
  String? _warehouseId;
  String? _categoryId;
  bool _archivedOnly = false;
  String _sort = 'name_asc';
  _ProductListViewMode _view = _ProductListViewMode.compact;
  String _searchText = '';
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selected = <String>{};
  bool _selectionMode = false;

  CatalogReadRepository? _repo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _repo ??= CatalogReadRepository(AppScope.of(context).database);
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
      final repo = _repo!;
      final viewModeKey = await services.database.queryOne(
        'SELECT value_text FROM store_settings WHERE store_id = ?'
        ' AND setting_key = ?',
        [storeId, 'product_list.view_mode'],
      );
      final storedView = viewModeKey?['value_text'] as String?;
      if (storedView != null && mounted) {
        _view = switch (storedView) {
          'card' => _ProductListViewMode.card,
          'grid' => _ProductListViewMode.grid,
          'table' => _ProductListViewMode.table,
          _ => _ProductListViewMode.compact,
        };
      }
      final warehouses = await repo.productWarehouses(storeId);
      final (rows, summary) = await repo.listProducts(ProductListQuery(
        storeId: storeId,
        searchText: _searchText,
        categoryId: _categoryId,
        warehouseId: _warehouseId,
        archivedOnly: _archivedOnly,
        includeArchived: _archivedOnly,
        stockStatus: _stockStatus,
        sort: _sort,
      ));
      if (!mounted) return;
      setState(() {
        _warehouses = warehouses;
        _rows = rows;
        _summary = summary;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _refresh() => _load();

  void _toggleControlsCollapsed() {
    setState(() => _controlsCollapsed = !_controlsCollapsed);
    _scrollDownAccumulated = 0;
    _scrollUpAccumulated = 0;
  }

  bool _handleOuterScroll(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification is! ScrollUpdateNotification ||
        notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final delta = notification.scrollDelta ?? 0;
    if (delta > 0) {
      _scrollDownAccumulated += delta;
      _scrollUpAccumulated = 0;
      if (!_controlsCollapsed && _scrollDownAccumulated >= 48) {
        setState(() => _controlsCollapsed = true);
        _scrollDownAccumulated = 0;
      }
    } else if (delta < 0) {
      _scrollUpAccumulated += -delta;
      _scrollDownAccumulated = 0;
      if (_controlsCollapsed && _scrollUpAccumulated >= 24) {
        setState(() => _controlsCollapsed = false);
        _scrollUpAccumulated = 0;
      }
    }
    return false;
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchText = '');
    _refresh();
  }

  Future<void> _persistViewMode(_ProductListViewMode mode) async {
    setState(() => _view = mode); // the choice is remembered (design §12)
    final services = AppScope.of(context);
    await services.database.exec(
      'INSERT INTO store_settings(store_id, setting_key, value_type, value_text,'
      ' updated_at_utc_us) VALUES (?, ?, ?, ?, ?)'
      ' ON CONFLICT(store_id, setting_key) DO UPDATE SET'
      ' value_text = excluded.value_text, updated_at_utc_us = excluded.updated_at_utc_us',
      [
        services.settings!.storeId,
        'product_list.view_mode',
        'text',
        mode.name,
        DateTime.now().microsecondsSinceEpoch,
      ],
    );
  }

  void _openProduct(String productId) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(
          builder: (_) => ProductDetailsPage(productId: productId),
        ))
        .then((_) => _refresh());
  }

  void _showSalesUnavailable() {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.productListInvoiceUnavailable)),
    );
  }

  void _showScanUnavailable() {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.productListScanUnavailable)),
    );
  }

  Future<void> _bulkArchive() async {
    final l10n = AppLocalizations.of(context)!;
    final services = AppScope.of(context);
    final count = _selected.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.productListBulkArchive),
        content: Text(l10n.productListBulkArchiveConfirm(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.productFormStay),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.productListBulkArchive),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final today = catalogToday();
      for (final productId in _selected) {
        await SaveProductUseCase(
            services.database,
            SaveProductInput(
              storeId: services.settings!.storeId,
              productId: productId,
              // keep the stored name; only the archive flag changes
              name: _rows!.firstWhere((r) => r.id == productId).name,
              categoryId:
                  _rows!.firstWhere((r) => r.id == productId).categoryId,
              baseUnitId: 'unit-piece',
              archive: true,
              today: today,
            )).execute();
      }
      if (!mounted) return;
      setState(() {
        _selected.clear();
        _selectionMode = false;
      });
      _refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.productSaveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: tokens.background,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.productListTitle,
            style: TextStyle(color: tokens.textPrimary)),
        centerTitle: false,
        actions: [
          // both header actions are icons in the approved wireframe (§2);
          // icon-only buttons keep the 48dp targets and never overflow at
          // 320 dp (§12.1's narrow-width boundary).
          IconButton(
            tooltip: l10n.productListExcelImport,
            visualDensity: VisualDensity.standard,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: _showSalesUnavailable, // excel import lands with its
            // owning module flow; no dead wizard is invented here
            icon: const Icon(Icons.upload_file_outlined),
          ),
          IconButton(
            tooltip: l10n.productListNewProduct,
            visualDensity: VisualDensity.standard,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(
                    builder: (_) => const ProductFormPage(),
                  ))
                  .then((_) => _refresh());
            },
            icon: Icon(Icons.add_box_outlined, color: tokens.primary),
          ),
          const SizedBox(width: OniTokens.space8),
        ],
      ),
      body: _buildBody(context, l10n, tokens),
    );
  }

  Widget _buildBody(
      BuildContext context, AppLocalizations l10n, OniTokens tokens) {
    if (_loading && _rows == null) {
      return ListView(
        padding: const EdgeInsets.all(OniTokens.space16),
        children: List.generate(
            6,
            (index) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: LinearProgressIndicator(
                      minHeight: 2,
                      color: tokens.textSecondary.withValues(alpha: 0.3)),
                )),
      );
    }
    if (_error != null) {
      return StateMessageView(
        kind: SharedStateKind.error,
        title: l10n.productLoadFailed,
        explanation: _error,
        actionLabel: l10n.retryAction,
        onAction: _refresh,
      );
    }
    final rows = _rows!;
    final hasFilter = _searchText.isNotEmpty ||
        _categoryId != null ||
        _stockStatus != 'all' ||
        _warehouseId != null ||
        _archivedOnly;
    if (rows.isEmpty && !hasFilter) {
      return _emptyState(l10n, tokens);
    }
    if (rows.isEmpty) {
      return _resultsScaffold(
        l10n,
        tokens,
        Center(
          child: StateMessageView(
            kind: SharedStateKind.empty,
            title: l10n.productListNoResults,
            explanation: _searchText.isNotEmpty
                ? null
                : l10n.productListCategoryFilter,
            actionLabel:
                _searchText.isNotEmpty ? l10n.productListClearSearch : null,
            onAction: _searchText.isNotEmpty ? _clearSearch : null,
          ),
        ),
      );
    }
    return _resultsScaffold(l10n, tokens, _listFor(tokens, l10n, rows));
  }

  Widget _resultsScaffold(
      AppLocalizations l10n, OniTokens tokens, Widget listBody) {
    return Column(
      children: [
        _searchField(l10n, tokens),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _handleOuterScroll,
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverToBoxAdapter(child: _controlsArea(l10n, tokens)),
              ],
              body: listBody,
            ),
          ),
        ),
      ],
    );
  }

  Widget _searchField(AppLocalizations l10n, OniTokens tokens) {
    return Container(
      color: tokens.background,
      padding: const EdgeInsets.symmetric(horizontal: OniTokens.space16),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onSubmitted: (value) {
          setState(() => _searchText = value.trim());
          _refresh();
        },
        decoration: InputDecoration(
          hintText: l10n.productListSearchHint,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
            if (_searchController.text.isNotEmpty)
              IconButton(
                tooltip: l10n.productListClearSearch,
                onPressed: _clearSearch,
                visualDensity: VisualDensity.standard,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.close, size: 20),
              ),
            IconButton(
              tooltip: l10n.productListScanAction,
              onPressed: _showScanUnavailable,
              visualDensity: VisualDensity.standard,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.qr_code_scanner),
            ),
          ]),
          suffixIconConstraints:
              const BoxConstraints(minWidth: 48, minHeight: 48),
          isDense: true,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(OniTokens.radiusControl)),
        ),
      ),
    );
  }

  Widget _emptyState(AppLocalizations l10n, OniTokens tokens) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(OniTokens.space16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StateMessageView(
              kind: SharedStateKind.empty,
              title: l10n.productListEmptyTitle,
              explanation: l10n.productListEmptyExplanation,
            ),
            const SizedBox(height: OniTokens.space16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: OniTokens.space12,
              runSpacing: OniTokens.space8,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(
                          builder: (_) => const ProductQuickAddPage(),
                        ))
                        .then((_) => _refresh());
                  },
                  icon: const Icon(Icons.flash_on_outlined),
                  label: Text(l10n.productListQuickAdd),
                ),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(
                          builder: (_) => const ProductFormPage(),
                        ))
                        .then((_) => _refresh());
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.primary,
                    foregroundColor: tokens.background,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.productListNewProduct),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _controlsArea(AppLocalizations l10n, OniTokens tokens) {
    final services = AppScope.of(context);
    final display = services.display;
    return Container(
      color: tokens.background,
      padding: const EdgeInsets.symmetric(horizontal: OniTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: OniTokens.space8),
          _summaryCard(l10n, tokens, display),
          if (!_controlsCollapsed) ...[
            const SizedBox(height: OniTokens.space8),
            // Approved touch chips: stock status + warehouse + view modes.
            Row(children: [
              Expanded(
                child: _statusChips(l10n, tokens),
              ),
            ]),
            const SizedBox(height: OniTokens.space8),
            // At narrow widths the warehouse selector and view-mode buttons
            // stack without reducing their touch targets.
            LayoutBuilder(builder: (context, constraints) {
              final narrow = constraints.maxWidth < 380;
              final selector = _warehouseSelector(l10n, tokens);
              final modes = _viewModeButtons(l10n, tokens);
              return narrow
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [selector, modes],
                    )
                  : Row(children: [
                      Expanded(child: selector),
                      const SizedBox(width: OniTokens.space8),
                      modes,
                    ]);
            }),
            const SizedBox(height: OniTokens.space8),
            LayoutBuilder(builder: (context, constraints) {
              final filterButton = OutlinedButton.icon(
                onPressed: _openFilterSheet,
                icon: const Icon(Icons.tune, size: 18),
                label: Text(l10n.productListSortPanelTitle),
              );
              final categoryButton = OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(
                        builder: (_) => const CategoryManagementPage(),
                      ))
                      .then((_) => _refresh());
                },
                icon: const Icon(Icons.account_tree_outlined, size: 18),
                label: Text(l10n.productListManageCategories),
              );
              if (constraints.maxWidth < 380) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    filterButton,
                    const SizedBox(height: OniTokens.space8),
                    categoryButton,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: filterButton),
                  const SizedBox(width: OniTokens.space8),
                  categoryButton,
                ],
              );
            }),
          ],
          const SizedBox(height: OniTokens.space8),
        ],
      ),
    );
  }

  Widget _summaryCard(
      AppLocalizations l10n, OniTokens tokens, DisplaySettings display) {
    final summary = _summary!;
    final services = AppScope.of(context);
    final displaySettings = services.display;
    final money = formatMoneyDisplay(
      summary.valueRial,
      displayUnit: displaySettings.moneyUnit,
      digitStyle: displaySettings.digitStyle,
    );
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: OniTokens.space12, vertical: OniTokens.space8),
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
      ),
      child: Row(
        children: [
          Text(
            quantityText(displaySettings, summary.count),
            style: TextStyle(color: tokens.textPrimary, fontSize: 14),
          ),
          const SizedBox(width: OniTokens.space8),
          // the amount and its unit stay together and wrap rather than clip
          // (D-146: text reflows, never clips, at large text / narrow width)
          Expanded(
            child: Text(
              '${l10n.productListSummaryValue}: ${money.amountText} ${money.unitLabel}',
              style: TextStyle(color: tokens.textPrimary, fontSize: 13),
              textDirection: TextDirection.rtl,
              maxLines: 2,
              overflow: TextOverflow.visible,
              softWrap: true,
            ),
          ),
          // approved collapse toggle («جمع/باز», product-list §10.1): keeps
          // the filters/status visible through state, never clearing them
          IconButton(
            tooltip: l10n.productListSortPanelTitle,
            onPressed: _toggleControlsCollapsed,
            icon: Icon(
              _controlsCollapsed
                  ? Icons.keyboard_arrow_down
                  : Icons.keyboard_arrow_up,
              size: 20,
            ),
            visualDensity: VisualDensity.standard,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
        ],
      ),
    );
  }

  Widget _statusChips(AppLocalizations l10n, OniTokens tokens) {
    Widget chip(String value, String label) {
      final active = _stockStatus == value;
      return Padding(
        padding: const EdgeInsets.only(left: OniTokens.space8),
        child: ChoiceChip(
          label: Text(label),
          selected: active,
          onSelected: (_) {
            setState(() => _stockStatus = value);
            _refresh();
          },
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    return Wrap(
      children: [
        chip('all', l10n.productListStatusAll),
        chip('in_stock', l10n.productListStatusInStock),
        chip('out_of_stock', l10n.productListStatusOut),
        chip('below_minimum', l10n.productListStatusBelowMin),
        chip('archived', l10n.productListArchivedBadge),
      ],
    );
  }

  Widget _warehouseSelector(AppLocalizations l10n, OniTokens tokens) {
    final warehouses = _warehouses ?? const [];
    return DropdownButtonFormField<String?>(
      initialValue: _warehouseId,
      isExpanded: true,
      isDense: true,
      decoration: InputDecoration(
        labelText: l10n.productListAllWarehouses,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(OniTokens.radiusControl)),
      ),
      items: [
        DropdownMenuItem<String?>(
          value: null,
          child: Text(
            l10n.productListAllWarehouses,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        for (final w in warehouses)
          DropdownMenuItem<String?>(
            value: w['id'] as String,
            child: Text(
              w['name'] as String,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (value) {
        setState(() => _warehouseId = value);
        _refresh();
      },
    );
  }

  Widget _viewModeButtons(AppLocalizations l10n, OniTokens tokens) {
    Widget modeButton(
        _ProductListViewMode mode, IconData icon, String tooltip) {
      final active = _view == mode;
      return IconButton(
        tooltip: tooltip,
        onPressed: () => _persistViewMode(mode),
        icon: Icon(icon, size: 20),
        visualDensity: VisualDensity.standard,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        style: IconButton.styleFrom(
          backgroundColor: active ? tokens.primaryContainer : null,
          minimumSize: const Size(48, 48),
        ),
        color: active ? tokens.textPrimary : tokens.textSecondary,
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        modeButton(_ProductListViewMode.compact, Icons.view_agenda_outlined,
            l10n.productListViewCompact),
        modeButton(_ProductListViewMode.card, Icons.view_day_outlined,
            l10n.productListViewCard),
        modeButton(_ProductListViewMode.grid, Icons.grid_view_outlined,
            l10n.productListViewGrid),
        modeButton(_ProductListViewMode.table, Icons.table_rows_outlined,
            l10n.productListViewTable),
      ],
    );
  }

  Future<void> _openFilterSheet() async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showModalBottomSheet<({String sort, bool archived})>(
      context: context,
      builder: (sheetContext) {
        var sort = _sort;
        var archived = _archivedOnly;
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) => Padding(
            padding: const EdgeInsets.all(OniTokens.space16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.productListSortPanelTitle,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: OniTokens.space12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                        label: Text(l10n.productListSortName),
                        selected: sort == 'name_asc',
                        onSelected: (_) =>
                            setSheetState(() => sort = 'name_asc')),
                    ChoiceChip(
                        label: Text(l10n.productListSortStock),
                        selected: sort == 'stock_asc',
                        onSelected: (_) =>
                            setSheetState(() => sort = 'stock_asc')),
                    ChoiceChip(
                        label: Text(l10n.productListSortPrice),
                        selected: sort == 'price_asc',
                        onSelected: (_) =>
                            setSheetState(() => sort = 'price_asc')),
                    ChoiceChip(
                        label: Text(l10n.productListSortNewest),
                        selected: sort == 'newest',
                        onSelected: (_) =>
                            setSheetState(() => sort = 'newest')),
                    ChoiceChip(
                        label: Text(l10n.productListSortBestSelling),
                        selected: sort == 'best_selling',
                        onSelected: (_) =>
                            setSheetState(() => sort = 'best_selling')),
                    ChoiceChip(
                        label: Text(l10n.productListSortLastSold),
                        selected: sort == 'last_sold',
                        onSelected: (_) =>
                            setSheetState(() => sort = 'last_sold')),
                  ],
                ),
                SwitchListTile(
                  title: Text(l10n.productListArchivedBadge),
                  value: archived,
                  onChanged: (value) => setSheetState(() => archived = value),
                ),
                const SizedBox(height: OniTokens.space8),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(
                        (sort: 'name_asc', archived: false),
                      ),
                      child: Text(l10n.productListClearFilter),
                    ),
                  ),
                  const SizedBox(width: OniTokens.space12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetContext)
                          .pop((sort: sort, archived: archived)),
                      child: Text(l10n.productListApplyFilter),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        );
      },
    );
    if (result != null) {
      setState(() {
        _sort = result.sort;
        _archivedOnly = result.archived;
      });
      _refresh();
    }
  }

  Widget _listFor(
      OniTokens tokens, AppLocalizations l10n, List<ProductListRow> rows) {
    final DisplaySettings display = AppScope.of(context).display;
    if (_selectionMode) {
      return Stack(
        children: [
          _listBody(tokens, l10n, rows, display),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: tokens.primaryContainer,
              padding: const EdgeInsets.all(OniTokens.space12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.productListSelectionCount(_selected.length),
                      style: TextStyle(color: tokens.textPrimary),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selected.clear();
                        _selectionMode = false;
                      });
                    },
                    child: Text(l10n.productListCancelSelection),
                  ),
                  const SizedBox(width: OniTokens.space8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.primary,
                      foregroundColor: tokens.background,
                    ),
                    onPressed: _selected.isEmpty ? null : _bulkArchive,
                    child: Text(_archivedOnly
                        ? l10n.productListBulkActivate
                        : l10n.productListBulkArchive),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return _listBody(tokens, l10n, rows, display);
  }

  Widget _listBody(OniTokens tokens, AppLocalizations l10n,
      List<ProductListRow> rows, DisplaySettings display) {
    switch (_view) {
      case _ProductListViewMode.grid:
        return GridView.builder(
          padding: const EdgeInsets.all(OniTokens.space16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: OniTokens.space12,
            crossAxisSpacing: OniTokens.space12,
            childAspectRatio: 1.6,
          ),
          itemCount: rows.length,
          itemBuilder: (context, index) =>
              _gridTile(tokens, l10n, rows[index], display),
        );
      case _ProductListViewMode.table:
        return SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(OniTokens.space16),
            child: DataTable(
              headingTextStyle: TextStyle(
                  color: tokens.textPrimary, fontWeight: FontWeight.bold),
              columns: [
                DataColumn(label: Text(l10n.productFormNameLabel)),
                DataColumn(label: Text(l10n.productFormCodeLabel)),
                DataColumn(label: Text(l10n.productListStatusInStock)),
                DataColumn(label: Text(l10n.productFormSalePriceLabel)),
              ],
              rows: [
                for (final row in rows)
                  DataRow(
                    onSelectChanged: (_) => _openProduct(row.id),
                    cells: [
                      DataCell(Text(row.name,
                          style: TextStyle(color: tokens.textPrimary))),
                      DataCell(Text(ltrIsolate(row.internalCode),
                          style: TextStyle(color: tokens.textSecondary))),
                      DataCell(Text(quantityText(display, row.onHandScaled),
                          style: TextStyle(color: tokens.textPrimary))),
                      DataCell(
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                row.hasSale1Price
                                    ? quantityText(display, row.sale1Rial)
                                    : l10n.productListNeedsPrice,
                                style: TextStyle(
                                    color: row.hasSale1Price
                                        ? tokens.textPrimary
                                        : tokens.warning)),
                            if (row.sale1NeedsReview)
                              Text(kPriceReviewBadge,
                                  style: TextStyle(
                                      color: tokens.warning, fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      case _ProductListViewMode.card:
        return ListView.builder(
          padding: const EdgeInsets.all(OniTokens.space16),
          itemCount: rows.length,
          itemBuilder: (context, index) =>
              _cardTile(tokens, l10n, rows[index], display),
        );
      case _ProductListViewMode.compact:
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(OniTokens.space16,
              OniTokens.space8, OniTokens.space16, OniTokens.space24),
          itemCount: rows.length,
          itemBuilder: (context, index) =>
              _compactRow(tokens, l10n, rows[index], display),
        );
    }
  }

  Widget _productAvatar(OniTokens tokens, ProductListRow row) {
    // The product image is optional; a neutral placeholder is shown (D-135).
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
      ),
      child: Icon(Icons.image_outlined, color: tokens.textSecondary, size: 20),
    );
  }

  Widget _statusBadge(
      OniTokens tokens, AppLocalizations l10n, ProductListRow row) {
    String? label;
    Color? color;
    if (row.isArchived) {
      label = l10n.productListArchivedBadge;
      color = tokens.textSecondary;
    } else if (!row.hasSale1Price) {
      label = l10n.productListNeedsPrice;
      color = tokens.warning;
    } else if (row.sale1NeedsReview) {
      // D-161: the stale manual price must be flagged in the list itself;
      // the reason and the level detail live on the details screen.
      label = kPriceReviewBadge;
      color = tokens.warning;
    } else if (row.onHandScaled <= 0) {
      label = l10n.productListOutOfStockLabel;
      color = tokens.danger;
    } else if (row.minimumStockScaled > 0 &&
        row.onHandScaled < row.minimumStockScaled) {
      label = l10n.productListLowStockLabel;
      color = tokens.warning;
    }
    if (label == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color?.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11)),
    );
  }

  Widget _compactRow(OniTokens tokens, AppLocalizations l10n,
      ProductListRow row, DisplaySettings display) {
    final money = formatMoneyDisplay(
      row.sale1Rial,
      displayUnit: MoneyDisplayUnit.toman,
      digitStyle: DigitStyle.persian,
    );
    return Container(
      margin: const EdgeInsets.only(bottom: OniTokens.space8),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusControl),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(OniTokens.radiusControl),
              onLongPress: () {
                setState(() {
                  _selectionMode = true;
                  _selected.add(row.id);
                });
              },
              onTap: () => _openProduct(row.id),
              child: Padding(
                padding: const EdgeInsets.all(OniTokens.space12),
                child: Row(
                  children: [
                    _productAvatar(tokens, row),
                    const SizedBox(width: OniTokens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: tokens.textPrimary, fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  ltrIsolate(row.internalCode),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: tokens.textSecondary,
                                      fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _statusBadge(tokens, l10n, row),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${quantityText(display, row.onHandScaled)} ${row.baseUnitName}'
                            '${row.hasSale1Price ? '  ·  ${money.amountText} ${money.unitLabel}' : ''}',
                            style: TextStyle(
                                color: tokens.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // separate 48dp cart target — never merged with the row body (D-143)
          Padding(
            padding: const EdgeInsets.only(
                left: OniTokens.space4, right: OniTokens.space8),
            child: IconButton(
              tooltip: l10n.productListAddToInvoice,
              onPressed: row.isArchived ? null : _showSalesUnavailable,
              visualDensity: VisualDensity.standard,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                Icons.shopping_cart_outlined,
                color: row.isArchived ? tokens.textSecondary : tokens.primary,
              ),
              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardTile(OniTokens tokens, AppLocalizations l10n, ProductListRow row,
      DisplaySettings display) {
    final money = formatMoneyDisplay(
      row.sale1Rial,
      displayUnit: MoneyDisplayUnit.toman,
      digitStyle: DigitStyle.persian,
    );
    return Container(
      margin: const EdgeInsets.only(bottom: OniTokens.space12),
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            _productAvatar(tokens, row),
            const SizedBox(width: OniTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(color: tokens.textPrimary, fontSize: 15)),
                  Text(ltrIsolate(row.internalCode),
                      style:
                          TextStyle(color: tokens.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            _statusBadge(tokens, l10n, row),
          ]),
          const SizedBox(height: OniTokens.space8),
          Text(
            '${quantityText(display, row.onHandScaled)} ${row.baseUnitName}',
            style: TextStyle(color: tokens.textSecondary, fontSize: 13),
          ),
          if (row.hasSale1Price)
            Text('${money.amountText} ${money.unitLabel}',
                style: TextStyle(color: tokens.textPrimary, fontSize: 14)),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              tooltip: l10n.productListAddToInvoice,
              onPressed: row.isArchived ? null : _showSalesUnavailable,
              visualDensity: VisualDensity.standard,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                Icons.shopping_cart_outlined,
                color: row.isArchived ? tokens.textSecondary : tokens.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gridTile(OniTokens tokens, AppLocalizations l10n, ProductListRow row,
      DisplaySettings display) {
    final money = formatMoneyDisplay(
      row.sale1Rial,
      displayUnit: MoneyDisplayUnit.toman,
      digitStyle: DigitStyle.persian,
    );
    return InkWell(
      onTap: () => _openProduct(row.id),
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(row.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: tokens.textPrimary, fontSize: 14)),
            const SizedBox(height: 4),
            Text(
              row.hasSale1Price
                  ? '${money.amountText} ${money.unitLabel}'
                  : l10n.productListNeedsPrice,
              style: TextStyle(
                color: row.hasSale1Price ? tokens.textPrimary : tokens.warning,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String quantityText(DisplaySettings display, int value) =>
    display.digitStyle == DigitStyle.persian
        ? toPersianDigits(groupThousands(value.toString()))
        : groupThousands(value.toString());
