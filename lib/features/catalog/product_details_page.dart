// Product details — approved frame and section compositions (D-135..D-141,
// visual application product-details.md §21, D-146 tokens).
//
// Read-oriented: identity header, separate stock/price summary items, sticky
// horizontally scrollable section bar, card-grouped sections. The Variants
// tab is omitted entirely when the product has none (§20.2). Stock, price and
// history values come from authoritative sources; no editing happens here —
// editing uses the product-edit flow, stock actions are entry points only.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../features/shared/catalog_clock.dart';
import '../../features/shared/digit_utils.dart';
import '../../features/shared/ltr_isolate.dart';
import '../../features/shared/money_display.dart';
import '../../features/shared/state_views.dart';
import 'data/catalog_repositories.dart';
import 'data/catalog_usecases.dart';
import 'catalog_strings.dart';
import '../../core/usecase/transactional_usecase.dart';
import 'product_form_page.dart';

class ProductDetailsPage extends StatefulWidget {
  const ProductDetailsPage({super.key, required this.productId});

  final String productId;

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

enum _Section {
  overview,
  inventory,
  prices,
  unitsBarcodes,
  variants,
  movements,
  documents
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  Map<String, Object?>? _product;
  Map<String, Map<String, Object?>>? _prices;
  Map<String, Map<String, Object?>>? _priceReview;
  List<Map<String, Object?>>? _stockRows;
  List<Map<String, Object?>>? _minimumRows;
  List<Map<String, Object?>>? _conversions;
  List<Map<String, Object?>>? _barcodes;
  List<Map<String, Object?>>? _variants;
  List<Map<String, Object?>>? _movements;
  List<Map<String, Object?>>? _history;
  List<Map<String, Object?>>? _attributeEvents;
  List<Map<String, Object?>>? _effectiveDefs;
  Map<String, List<Map<String, Object?>>> _defOptions = {};
  Map<String, String> _categoryNames = {};
  Map<String, String> _unitNames = {};
  Map<String, List<Map<String, Object?>>> _attributeValuesByDefinition = {};
  bool _loading = true;
  String? _error;
  _Section _section = _Section.overview;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final services = AppScope.of(context);
      final storeId = services.settings!.storeId;
      final repo = CatalogReadRepository(services.database);
      final today = catalogToday();
      final product = await repo.productById(storeId, widget.productId);
      if (product == null) {
        throw StateError('product not found');
      }
      final prices = await repo.currentPrices(
          storeId, widget.productId, today.year, today.month, today.day);
      // D-161 per-level review state (audit F-5): manual levels whose write
      // precedes the latest reference-price change are flagged here.
      final priceReview = await repo.priceReviewState(
          storeId, widget.productId, today.year, today.month, today.day);
      final stockRows = await repo.stockByWarehouse(storeId, widget.productId);
      final minimumRows =
          await repo.minimumStockRows(storeId, widget.productId);
      final conversions =
          await repo.productUnitConversions(storeId, widget.productId);
      final barcodes = await repo.productBarcodes(storeId, widget.productId);
      final variants = await repo.listVariants(storeId, widget.productId);
      final movements = await repo.stockMovements(storeId, widget.productId);
      final history = await repo.priceHistory(storeId, widget.productId);
      final attributeEvents =
          await repo.attributeValueEvents(storeId, widget.productId);
      final categoryId = product['category_id'] as String?;
      final defs = categoryId == null
          ? <Map<String, Object?>>[]
          : await repo.effectiveDefinitionsRaw(storeId, categoryId);
      final options = <String, List<Map<String, Object?>>>{};
      for (final def in defs) {
        options[def['id'] as String] =
            await repo.attributeOptions(storeId, def['id'] as String);
      }
      _categoryNames = await repo.categoryNames(storeId);
      _unitNames = await repo.unitNames();
      _attributeValuesByDefinition =
          await repo.productAttributeValuesGrouped(storeId, widget.productId);
      if (!mounted) return;
      setState(() {
        _product = product;
        _prices = prices;
        _priceReview = priceReview;
        _stockRows = stockRows;
        _minimumRows = minimumRows;
        _conversions = conversions;
        _barcodes = barcodes;
        _variants = variants;
        _movements = movements;
        _history = history;
        _attributeEvents = attributeEvents;
        _effectiveDefs = defs;
        _defOptions = options;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    if (_loading) {
      return Scaffold(
        backgroundColor: tokens.background,
        appBar: AppBar(backgroundColor: tokens.background),
        body: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: tokens.background,
        appBar: AppBar(backgroundColor: tokens.background),
        body: StateMessageView(
          kind: SharedStateKind.error,
          title: l10n.productLoadFailed,
          explanation: _error,
          actionLabel: l10n.retryAction,
          onAction: _load,
        ),
      );
    }
    final hasVariants = (_variants?.isNotEmpty ?? false);
    final sections = <_Section>[
      _Section.overview,
      _Section.inventory,
      _Section.prices,
      _Section.unitsBarcodes,
      if (hasVariants) _Section.variants,
      _Section.movements,
      _Section.documents,
    ];
    final isArchived = (_product!['is_archived'] as int) == 1;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: tokens.background,
        title: Text(l10n.productDetailsTitle,
            style: TextStyle(color: tokens.textPrimary)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context)
                  .push(MaterialPageRoute<void>(
                    builder: (_) =>
                        ProductFormPage(productId: widget.productId),
                  ))
                  .then((_) => _load());
            },
            child: Text(l10n.productDetailsEdit),
          ),
          PopupMenuButton<String>(
            itemBuilder: (menuContext) => [
              PopupMenuItem<String>(
                value: isArchived ? 'reactivate' : 'archive',
                child: Text(isArchived
                    ? l10n.productDetailsReactivateAction
                    : l10n.productDetailsArchiveAction),
              ),
            ],
            onSelected: (value) => _toggleArchive(value == 'archive'),
          ),
        ],
      ),
      body: Column(
        children: [
          _identityHeader(tokens, l10n, _product!),
          _summaryCards(tokens, l10n, _product!),
          _sectionBar(tokens, l10n, sections),
          Expanded(child: _sectionContent(tokens, l10n, _section)),
        ],
      ),
    );
  }

  Future<void> _toggleArchive(bool archive) async {
    final l10n = AppLocalizations.of(context)!;
    final services = AppScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(archive
            ? l10n.productDetailsArchiveAction
            : l10n.productDetailsReactivateAction),
        content: Text(l10n.productFormArchiveConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.productFormStay),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.productDetailsArchiveAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final product = _product!;
    final result = await SaveProductUseCase(
      services.database,
      SaveProductInput(
        storeId: services.settings!.storeId,
        productId: widget.productId,
        name: product['name'] as String,
        categoryId: product['category_id'] as String,
        baseUnitId: product['base_unit_id'] as String,
        quantityPrecision: product['quantity_precision'] as int,
        archive: archive,
        today: catalogToday(),
      ),
    ).execute();
    if (!mounted) return;
    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text((result as UseCaseFailure<String>).failure.message)),
      );
      return;
    }
    unawaited(_load());
  }

  Widget _identityHeader(
      OniTokens tokens, AppLocalizations l10n, Map<String, Object?> product) {
    return Container(
      color: tokens.surface,
      padding: const EdgeInsets.all(OniTokens.space16),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: tokens.surfaceSecondary,
              borderRadius: BorderRadius.circular(OniTokens.radiusCard),
            ),
            child: Icon(Icons.image_outlined, color: tokens.textSecondary),
          ),
          const SizedBox(width: OniTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product['name'] as String,
                    style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(
                        text: product['internal_code'] as String? ?? ''));
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.productDetailsCopied)));
                  },
                  child: Text(
                    ltrIsolate(product['internal_code'] as String? ?? ''),
                    style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                  ),
                ),
                Row(children: [
                  Text(
                    (product['is_archived'] as int) == 1
                        ? l10n.productListArchivedBadge
                        : l10n.productDetailsVariantActive,
                    style: TextStyle(
                      color: (product['is_archived'] as int) == 1
                          ? tokens.textSecondary
                          : tokens.success,
                      fontSize: 12,
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCards(
      OniTokens tokens, AppLocalizations l10n, Map<String, Object?> product) {
    final services = AppScope.of(context);
    final display = services.display;
    final onHand =
        _stockRows!.fold<int>(0, (sum, row) => sum + (row['on_hand'] as int));
    final sale1 = _prices?['sale_1']?['amount_rial'] as int?;
    final sale1Money = sale1 == null || sale1 == 0
        ? null
        : formatMoneyDisplay(sale1,
            displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    // D-161: a stale manual sale_1 must not present itself as the up-to-date
    // price — the summary item carries the warning styling too (audit F-5).
    final sale1NeedsReview = _priceReview?['sale_1']?['needs_review'] == true;
    return Padding(
      padding: const EdgeInsets.all(OniTokens.space16),
      child: Row(
        children: [
          Expanded(
            child: _summaryItem(
              tokens,
              l10n.productListStatusInStock,
              quantityTextDisplay(display, onHand),
              onTap: () => _selectSection(_Section.inventory),
            ),
          ),
          const SizedBox(width: OniTokens.space12),
          Expanded(
            child: _summaryItem(
              tokens,
              sale1Money == null
                  ? l10n.productListNeedsPrice
                  : '${sale1Money.amountText} ${sale1Money.unitLabel}',
              l10n.productDetailsPrices,
              warning: sale1Money == null || sale1NeedsReview,
              onTap: () => _selectSection(_Section.prices),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(OniTokens tokens, String value, String label,
      {bool warning = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(OniTokens.radiusCard),
      child: Container(
        padding: const EdgeInsets.all(OniTokens.space12),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(OniTokens.radiusCard),
          border: Border.all(
              color: warning ? tokens.warning : tokens.border,
              width: warning ? 1.2 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(color: tokens.textSecondary, fontSize: 12)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    color: warning ? tokens.warning : tokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  void _selectSection(_Section section) {
    setState(() => _section = section);
  }

  Widget _sectionBar(
      OniTokens tokens, AppLocalizations l10n, List<_Section> sections) {
    String label(_Section s) => switch (s) {
          _Section.overview => l10n.productDetailsOverview,
          _Section.inventory => l10n.productDetailsInventory,
          _Section.prices => l10n.productDetailsPrices,
          _Section.unitsBarcodes => l10n.productDetailsUnitsBarcodes,
          _Section.variants => l10n.productDetailsVariants,
          _Section.movements => l10n.productDetailsMovements,
          _Section.documents => l10n.productDetailsDocuments,
        };
    return Container(
      color: tokens.background,
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: OniTokens.space16),
        children: [
          for (final s in sections)
            Padding(
              padding: const EdgeInsets.only(left: OniTokens.space8),
              child: ChoiceChip(
                label: Text(label(s)),
                selected: _section == s,
                onSelected: (_) => _selectSection(s),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionContent(OniTokens tokens, AppLocalizations l10n, _Section s) {
    switch (s) {
      case _Section.overview:
        return _overview(tokens, l10n);
      case _Section.inventory:
        return _inventorySectionImpl2(tokens, l10n);
      case _Section.prices:
        return _pricesSection(tokens, l10n);
      case _Section.unitsBarcodes:
        return _unitsBarcodes(tokens, l10n);
      case _Section.variants:
        return _variantsSection(tokens, l10n);
      case _Section.movements:
        return _movementsSection(tokens, l10n);
      case _Section.documents:
        return _documents(tokens, l10n);
    }
  }

  Widget _card(OniTokens tokens, {required Widget child, EdgeInsets? padding}) {
    return Container(
      margin: const EdgeInsets.only(bottom: OniTokens.space12),
      padding: padding ?? const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: child,
    );
  }

  Widget _overview(OniTokens tokens, AppLocalizations l10n) {
    final product = _product!;
    final display = AppScope.of(context).display;
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        _card(
          tokens,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row(tokens, l10n.productFormCategoryLabel,
                  _categoryName(product['category_id'] as String?)),
              if ((product['notes'] as String?)?.isNotEmpty ?? false)
                _row(tokens, 'یادداشت', product['notes'] as String),
              _row(tokens, l10n.productFormBaseUnitLabel, _baseUnitName()),
              _row(
                  tokens,
                  'دقت مقدار',
                  quantityTextDisplay(
                      display, product['quantity_precision'] as int)),
            ],
          ),
        ),
        // attribute values per the selected category (chips render in edit)
        _card(
          tokens,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final def in _effectiveDefs ?? const [])
                _row(
                  tokens,
                  def['label'] as String,
                  _attributeDisplay(def['id'] as String),
                ),
              if ((_effectiveDefs ?? const []).isEmpty)
                StateMessageView(
                    kind: SharedStateKind.empty,
                    title: l10n.stateEmptyAttributes),
            ],
          ),
        ),
      ],
    );
  }

  String _categoryName(String? categoryId) {
    if (categoryId == null) return '—';
    // loaded in the detail bundle via categories lookup
    return _categoryNames[categoryId] ?? '—';
  }

  String _baseUnitName() {
    final id = _product?['base_unit_id'] as String?;
    return _unitNames[id] ?? '—';
  }

  String _attributeDisplay(String definitionId) {
    final options = _defOptions[definitionId] ?? const [];
    final values = _attributeValuesByDefinition[definitionId] ?? const [];
    if (values.isEmpty) return '—';
    return values.map((v) {
      final optionId = v['option_id'] as String?;
      if (optionId != null) {
        final option = options.where((o) => o['id'] == optionId).firstOrNull;
        return option?['value'] as String? ?? optionId;
      }
      final text = v['value_text'] as String?;
      if (text != null) return text;
      final number = v['value_integer'] as int?;
      if (number != null) {
        return quantityTextDisplay(AppScope.of(context).display, number);
      }
      final jy = v['value_jy'] as int?;
      if (jy != null) {
        return toPersianDigits('$jy/${v['value_jm']}/${v['value_jd']}');
      }
      return '—';
    }).join('، ');
  }

  Widget _row(OniTokens tokens, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(color: tokens.textPrimary, fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _inventorySectionImpl2(OniTokens tokens, AppLocalizations l10n) {
    final display = AppScope.of(context).display;
    final rows = _stockRows!;
    final minimums = {
      for (final m in _minimumRows!) m['warehouse_id'] as String: m
    };
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        // read-only warehouse breakdown (D-136) — no inline quantity editor
        _card(
          tokens,
          child: Column(
            children: [
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(row['warehouse_name'] as String,
                            style: TextStyle(
                                color: tokens.textPrimary, fontSize: 14)),
                      ),
                      Text(
                        quantityTextDisplay(display, row['on_hand'] as int),
                        style:
                            TextStyle(color: tokens.textPrimary, fontSize: 14),
                      ),
                      finalMinBadge(tokens, l10n, row, minimums, display),
                    ],
                  ),
                ),
              if (rows.isEmpty)
                StateMessageView(
                    kind: SharedStateKind.empty,
                    title: l10n.productFormStockNotRecorded),
            ],
          ),
        ),
      ],
    );
  }

  Widget finalMinBadge(
      OniTokens tokens,
      AppLocalizations l10n,
      Map<String, Object?> row,
      Map<String, Map<String, Object?>> minimums,
      DisplaySettings display) {
    final warehouseId = row['warehouse_id'] as String;
    final minimum = minimums[warehouseId]?['minimum_stock_qty'] as int?;
    final onHand = row['on_hand'] as int;
    if (minimum == null || minimum <= 0 || onHand >= minimum) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(l10n.productListLowStockLabel,
          style: TextStyle(color: tokens.warning, fontSize: 11)),
    );
  }

  Widget _pricesSection(OniTokens tokens, AppLocalizations l10n) {
    final display = AppScope.of(context).display;
    final prices = _prices!;
    final purchaseRef = prices['purchase_reference']?['amount_rial'] as int?;
    final history = _history ?? const [];
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        // three named levels; read-only here (D-137)
        _card(
          tokens,
          child: Column(
            children: [
              for (final kind in const ['sale_1', 'sale_2', 'sale_3'])
                _priceRow(tokens, l10n, display, kind),
            ],
          ),
        ),
        if (purchaseRef != null)
          _card(
            tokens,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.productDetailsPurchaseRefNote,
                          style: TextStyle(
                              color: tokens.textSecondary, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(
                        formatMoneyDisplay(purchaseRef,
                                displayUnit: display.moneyUnit,
                                digitStyle: display.digitStyle)
                            .amountText,
                        style:
                            TextStyle(color: tokens.textPrimary, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        // recent price-change history (append-only, newest first)
        _card(
          tokens,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final h in history.take(10))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '${priceLevelLabel(l10n, h['price_kind'] as String)}: '
                    '${quantityTextDisplay(display, h['new_amount_rial'] as int)}'
                    ' (${h['change_kind']})',
                    style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                  ),
                ),
              if (history.isEmpty)
                Text('—',
                    style:
                        TextStyle(color: tokens.textSecondary, fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _priceRow(OniTokens tokens, AppLocalizations l10n,
      DisplaySettings display, String kind) {
    final price = _prices![kind];
    final amount = price?['amount_rial'] as int?;
    final money = amount == null || amount == 0
        ? null
        : formatMoneyDisplay(amount,
            displayUnit: display.moneyUnit, digitStyle: display.digitStyle);
    // D-161 (audit F-5): the review warning names the level and the cause;
    // the stale price is never presented as the up-to-date one.
    final needsReview = _priceReview?[kind]?['needs_review'] == true;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  priceLevelLabel(l10n, kind),
                  style: TextStyle(color: tokens.textSecondary, fontSize: 13),
                ),
              ),
              Text(
                money == null
                    ? l10n.productListNeedsPrice
                    : '${money.amountText} ${money.unitLabel}',
                style: TextStyle(
                  color: money == null ? tokens.warning : tokens.textPrimary,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          if (needsReview)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${priceLevelLabel(l10n, kind)} — $kPriceReviewBadge: $kPriceReviewReason',
                style: TextStyle(color: tokens.warning, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  Widget _unitsBarcodes(OniTokens tokens, AppLocalizations l10n) {
    final conversions = _conversions!;
    final barcodes = _barcodes!;
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        _card(
          tokens,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row(tokens, l10n.productFormBaseUnitLabel, _baseUnitName()),
              for (final c in conversions)
                _row(
                  tokens,
                  c['unit_name'] as String,
                  '${quantityTextDisplay(AppScope.of(context).display, c['numerator'] as int)}'
                  ' / ${c['denominator']}',
                ),
            ],
          ),
        ),
        _card(
          tokens,
          child: Column(
            children: [
              for (final b in barcodes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(ltrIsolate(b['barcode'] as String),
                            style: TextStyle(
                                color: tokens.textPrimary, fontSize: 13)),
                      ),
                      Text(
                        b['variant_id'] != null
                            ? l10n.productDetailsVariants
                            : (b['unit_id'] != null
                                ? l10n.productFormBarcodeUnit
                                : l10n.productFormBarcodeProduct),
                        style: TextStyle(
                            color: tokens.textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              if (barcodes.isEmpty)
                StateMessageView(
                    kind: SharedStateKind.empty,
                    title: l10n.productFormBarcodesSection),
            ],
          ),
        ),
      ].map((w) => w is Column ? w : w).toList(),
    );
  }

  Widget _variantsSection(OniTokens tokens, AppLocalizations l10n) {
    final display = AppScope.of(context).display;
    final variants = _variants!;
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        for (final variant in variants)
          _card(
            tokens,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        variant['variant_code'] as String? ??
                            ltrIsolate(variant['id'] as String),
                        style:
                            TextStyle(color: tokens.textPrimary, fontSize: 14),
                      ),
                    ),
                    Text(
                      (variant['is_active'] as int) == 1
                          ? l10n.productDetailsVariantActive
                          : l10n.productDetailsVariantInactive,
                      style: TextStyle(
                        color: (variant['is_active'] as int) == 1
                            ? tokens.success
                            : tokens.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${quantityTextDisplay(display, variant['on_hand'] as int? ?? 0)}'
                  '${(variant['barcode'] as String?) != null ? ' · ${ltrIsolate(variant['barcode'] as String)}' : ''}',
                  style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
        if (variants.isEmpty)
          StateMessageView(
              kind: SharedStateKind.empty, title: l10n.productDetailsVariants),
      ],
    );
  }

  Widget _movementsSection(OniTokens tokens, AppLocalizations l10n) {
    final display = AppScope.of(context).display;
    final movements = _movements!;
    if (movements.isEmpty) {
      return StateMessageView(
          kind: SharedStateKind.empty, title: l10n.productDetailsNoMovements);
    }
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        for (final m in movements)
          _card(
            tokens,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(movementLabel(l10n, m['movement_type'] as String),
                          style: TextStyle(
                              color: tokens.textPrimary, fontSize: 14)),
                      Text(
                        '${quantityTextDisplay(display, m['effective_jy'] as int)}/${toPersianDigits('${m['effective_jm']}')}/${toPersianDigits('${m['effective_jd']}')}'
                        ' · ${m['warehouse_name']}',
                        style: TextStyle(
                            color: tokens.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${(m['quantity_delta'] as int) > 0 ? '+' : ''}${quantityTextDisplay(display, m['quantity_delta'] as int)}',
                  style: TextStyle(
                    color: (m['quantity_delta'] as int) > 0
                        ? tokens.success
                        : tokens.danger,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _documents(OniTokens tokens, AppLocalizations l10n) {
    final events = _attributeEvents!;
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        Text(l10n.productDetailsHistoryGroup,
            style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
        const SizedBox(height: OniTokens.space8),
        if (events.isEmpty)
          StateMessageView(
              kind: SharedStateKind.empty, title: l10n.productDetailsNoHistory),
        for (final e in events)
          _card(
            tokens,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    '${e['definition_label']} — ${eventKindLabel(e['event_kind'] as String)}',
                    style: TextStyle(color: tokens.textPrimary, fontSize: 13)),
                if ((e['old_value_json'] as String?)?.isNotEmpty ?? false)
                  Text('قبلی: ${e['old_value_json']}',
                      style:
                          TextStyle(color: tokens.textSecondary, fontSize: 11)),
                if ((e['new_value_json'] as String?)?.isNotEmpty ?? false)
                  Text('بعدی: ${e['new_value_json']}',
                      style:
                          TextStyle(color: tokens.textSecondary, fontSize: 11)),
              ],
            ),
          ),
        const SizedBox(height: OniTokens.space8),
        Text(l10n.productDetailsDocumentsGroup,
            style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
        const SizedBox(height: OniTokens.space8),
        StateMessageView(
            kind: SharedStateKind.empty, title: l10n.productDetailsNoDocuments),
      ],
    );
  }

  String eventKindLabel(String kind) => switch (kind) {
        'set' => 'ثبت',
        'changed' => 'تغییر',
        'mapped' => 'نگاشت',
        'kept_legacy' => 'نگهداری مقدار قدیمی',
        'removed_from_active' => 'حذف از مشخصات فعال',
        _ => kind,
      };

  String priceLevelLabel(AppLocalizations l10n, String kind) => switch (kind) {
        'sale_1' => l10n.productFormPriceLevel(1),
        'sale_2' => l10n.productFormPriceLevel(2),
        'sale_3' => l10n.productFormPriceLevel(3),
        _ => kind,
      };

  String movementLabel(AppLocalizations l10n, String type) => switch (type) {
        'opening_in' => 'ورود اولیه',
        'purchase_in' => 'خرید',
        'sale_out' => 'فروش',
        'sales_return_in' => 'مرجوعی فروش',
        'supplier_return_out' => 'مرجوعی خرید',
        'transfer_out' => 'خروج انتقال',
        'transfer_in' => 'ورود انتقال',
        'adjustment_in' => 'تعدیل افزایشی',
        'adjustment_out' => 'تعدیل کاهشی',
        _ => type,
      };
}

String quantityTextDisplay(DisplaySettings display, int value) =>
    display.digitStyle == DigitStyle.persian
        ? toPersianDigits(groupThousands(value.toString()))
        : groupThousands(value.toString());
