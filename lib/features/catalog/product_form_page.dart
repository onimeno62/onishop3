// Product full create/edit form — approved D-134 order with the §12 visual
// application and the approved §9 behaviors.
//
// One continuous page: code/archive → image (optional) → name → category →
// units → barcodes → stock (read-only summary) → minimum stock per warehouse
// → purchase reference price → primary sale price → «بیشتر» (tags, attributes,
// variants) → fixed save bar above the navigation area. Pricing details live
// in the approved collapsible section (levels, methods, rules, temporary
// prices). A category change shows the D-163 compatibility preview BEFORE
// saving; incompatible values need an explicit user decision; the save is
// atomic (one transaction).
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../shared/catalog_clock.dart';
import '../shared/digit_utils.dart';
import '../shared/money_display.dart';
import '../../../core/database/db_exception.dart';
import 'data/catalog_repositories.dart';
import 'data/catalog_usecases.dart';
import '../../../core/usecase/transactional_usecase.dart';
import 'domain/attribute_rules.dart';

class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, this.productId});

  final String? productId;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _notesController = TextEditingController();
  final _priceControllers = <String, TextEditingController>{};
  final _purchaseRefController = TextEditingController();
  final _minSalePriceController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _archived = false;
  String? _categoryId;
  String? _originalCategoryId;
  String? _baseUnitId;
  int _precision = 0;
  String? _defaultPriceKind;
  bool _priceDetailsExpanded = false;
  bool _moreExpanded = false;

  List<Map<String, Object?>>? _categories;
  List<Map<String, Object?>>? _units;
  List<Map<String, Object?>>? _warehouses;
  List<Map<String, Object?>>? _tags;
  List<String> _selectedTagIds = [];
  List<SubUnitInput> _subUnits = [];
  List<_BarcodeRow> _barcodeRows = [];
  List<_MinStockRow> _minStockRows = [];
  final List<_VariantAxisRow> _axes = [];
  final List<_VariantCombinationRow> _combinations = [];
  bool _variantsEnabled = false;
  List<Map<String, Object?>>? _existingVariants;
  List<Map<String, Object?>>? _existingRules;
  List<Map<String, Object?>>? _activeTemporaries;

  /// D-163 plan state for a category change: definitionId -> decision.
  Map<String, _IncompatibleDecision> _incompatibleDecisions = {};
  List<Map<String, Object?>>? _incompatibleCurrentValues;

  bool get _isEdit => widget.productId != null;

  @override
  void initState() {
    super.initState();
    for (final kind in const ['sale_1', 'sale_2', 'sale_3']) {
      _priceControllers[kind] = TextEditingController();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final services = AppScope.of(context);
      final storeId = services.settings!.storeId;
      final repo = CatalogReadRepository(services.database);
      await repo.ensureUncategorizedCategory(storeId);
      final refreshed = await repo.listCategories(storeId);
      final units = await repo.units();
      final warehouses = await repo.productWarehouses(storeId);
      final tags = await repo.listTags(storeId);
      if (!mounted) return;
      setState(() {
        _categories = refreshed;
        _units = units;
        _warehouses = warehouses;
        _tags = tags;
        _categoryId ??= refreshed
            .where((c) => (c['is_archived'] as int) == 0)
            .firstOrNull?['id'] as String?;
        _baseUnitId ??= units.isNotEmpty ? units.first['id'] as String : null;
      });
      if (_isEdit) {
        await _loadProduct(repo, storeId);
      }
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context)!.productLoadFailed)));
    }
  }

  Future<void> _loadProduct(CatalogReadRepository repo, String storeId) async {
    final product = await repo.productById(storeId, widget.productId!);
    if (product == null) return;
    final today = catalogToday();
    final prices = await repo.currentPrices(
        storeId, widget.productId!, today.year, today.month, today.day);
    final conversions =
        await repo.productUnitConversions(storeId, widget.productId!);
    final barcodes = await repo.productBarcodes(storeId, widget.productId!);
    final minimums = await repo.minimumStockRows(storeId, widget.productId!);
    final tagIds = await repo.productTagIds(storeId, widget.productId!);
    final variants = await repo.listVariants(storeId, widget.productId!);
    final axes = await repo.variantAxes(storeId, widget.productId!);
    final rules = await repo.pricingRules(storeId, widget.productId!);
    final temporaries =
        await repo.activeTemporaries(storeId, widget.productId!);
    if (!mounted) return;
    setState(() {
      _nameController.text = product['name'] as String;
      _codeController.text = product['internal_code'] as String? ?? '';
      _notesController.text = product['notes'] as String? ?? '';
      _archived = (product['is_archived'] as int) == 1;
      _categoryId = product['category_id'] as String?;
      _originalCategoryId = _categoryId;
      _baseUnitId = product['base_unit_id'] as String?;
      _precision = product['quantity_precision'] as int;
      _defaultPriceKind = product['default_price_kind'] as String?;
      for (final kind in const ['sale_1', 'sale_2', 'sale_3']) {
        final amount = prices[kind]?['amount_rial'] as int?;
        _priceControllers[kind]!.text =
            amount == null || amount == 0 ? '' : (amount ~/ 10).toString();
      }
      final purchaseRef = prices['purchase_reference']?['amount_rial'] as int?;
      _purchaseRefController.text = purchaseRef == null || purchaseRef == 0
          ? ''
          : (purchaseRef ~/ 10).toString();
      final minSale = product['minimum_sale_price_rial'] as int?;
      _minSalePriceController.text =
          minSale == null ? '' : (minSale ~/ 10).toString();
      _subUnits = [
        for (final c in conversions)
          SubUnitInput(
            unitId: c['unit_id'] as String,
            numerator: c['numerator'] as int,
            denominator: c['denominator'] as int,
          ),
      ];
      _barcodeRows = [
        for (final b in barcodes)
          if (b['variant_id'] == null)
            _BarcodeRow(
              barcode: b['barcode'] as String,
              unitId: b['unit_id'] as String?,
            ),
      ];
      _minStockRows = [
        for (final m in minimums)
          _MinStockRow(
            warehouseId: m['warehouse_id'] as String,
            qtyScaled: m['minimum_stock_qty'] as int,
          ),
      ];
      _selectedTagIds = tagIds;
      _existingVariants = variants;
      _variantsEnabled = variants.isNotEmpty;
      _existingRules = rules;
      _activeTemporaries = temporaries;
    });
    for (final axis in axes) {
      final values = await repo.axisValues(storeId, axis['id'] as String);
      if (!mounted) return;
      setState(() {
        _axes.add(_VariantAxisRow(
          name: axis['name'] as String,
          values: values.map((v) => v['value'] as String).toList(),
        ));
      });
    }
    for (final variant in variants) {
      final options =
          await repo.variantOptions(storeId, variant['id'] as String);
      if (!mounted) return;
      setState(() {
        _combinations.add(_VariantCombinationRow(
          valuesByAxis: {
            for (final o in options)
              o['axis_name'] as String: o['value_text'] as String
          },
          isActive: (variant['is_active'] as int) == 1,
          existingId: variant['id'] as String,
        ));
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _notesController.dispose();
    _purchaseRefController.dispose();
    _minSalePriceController.dispose();
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final categoryChanged =
        _originalCategoryId != null && _originalCategoryId != _categoryId;
    if (categoryChanged && _incompatibleCurrentValues == null) {
      await _previewCategoryChange();
      return;
    }
    setState(() => _saving = true);
    try {
      final services = AppScope.of(context);
      final display = services.display;
      int? toRial(String text) {
        final parsed = int.tryParse(
            normalizeDigits(text).replaceAll(RegExp(r'[,٬ ]'), ''));
        if (parsed == null) return null;
        return display.moneyUnit == MoneyDisplayUnit.rial
            ? parsed
            : parsed * 10;
      }

      final salePrices = <String, int>{};
      for (final kind in const ['sale_1', 'sale_2', 'sale_3']) {
        final text = _priceControllers[kind]!.text.trim();
        if (text.isEmpty) continue;
        final value = toRial(text);
        if (value != null) salePrices[kind] = value;
      }
      final purchaseRef = toRial(_purchaseRefController.text.trim());
      final minSale = toRial(_minSalePriceController.text.trim());

      // D-163 attribute payload for a category change
      final legacyValues = <String, RawAttributeValue>{};
      final removedValues = <String, RawAttributeValue>{};
      final mappedValues = <String, MappedAttributeValue>{};
      if (!categoryChanged) {
        // keep the current active values as-is on a normal save (they are
        // edited through the dedicated attribute editors)
      } else {
        for (final entry in _incompatibleDecisions.entries) {
          switch (entry.value.resolution) {
            case null:
              throw const OperationRejectedException(
                  'همه مقادیر ناسازگار باید پیش از انتقال تعیین تکلیف شوند (D-163)');
            case _IncompatibleResolution.keepLegacy:
              legacyValues[entry.key] = entry.value.rawValue;
            case _IncompatibleResolution.remove:
              removedValues[entry.key] = entry.value.rawValue;
            case _IncompatibleResolution.map:
              // D-163: the mapping carries the SOURCE definition id and the
              // chosen same-value-type destination definition; the use case
              // re-validates the value against the target and records the
              // explicit 'mapped' history event.
              final targetId = entry.value.targetDefinitionId;
              if (targetId == null) {
                throw const OperationRejectedException(
                    'همه مقادیر ناسازگار باید پیش از انتقال تعیین تکلیف شوند (D-163)');
              }
              mappedValues[entry.key] = MappedAttributeValue(
                targetDefinitionId: targetId,
                value: entry.value.rawValue,
              );
          }
        }
      }

      final input = SaveProductInput(
        storeId: services.settings!.storeId,
        productId: widget.productId,
        name: _nameController.text,
        categoryId: _categoryId!,
        baseUnitId: _baseUnitId!,
        quantityPrecision: _precision,
        salePrices: salePrices,
        purchaseReferenceRial: purchaseRef,
        minimumSalePriceRial: minSale,
        defaultPriceKind: _defaultPriceKind,
        minimumStock: [
          for (final row in _minStockRows)
            MinimumStockInput(
                warehouseId: row.warehouseId, minQtyScaled: row.qtyScaled),
        ],
        subUnits: _subUnits,
        barcodes: [
          for (final row in _barcodeRows)
            if (row.barcode.trim().isNotEmpty)
              BarcodeInput(barcode: row.barcode.trim(), unitId: row.unitId),
        ],
        tagIds: _selectedTagIds,
        attributeValues: const {},
        legacyAttributeValues: legacyValues,
        removedFromActiveValues: removedValues,
        mappedAttributeValues: mappedValues,
        categoryChanged: categoryChanged,
        notes: _notesController.text.isEmpty ? null : _notesController.text,
        archive: _isEdit ? _archived : null,
        today: catalogToday(),
      );
      final result =
          await SaveProductUseCase(services.database, input).execute();
      if (!mounted) return;
      if (!result.isSuccess) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text((result as UseCaseFailure<String>).failure.message)));
        return;
      }
      final productId = (result as UseCaseSuccess<String>).value;
      // variant setup rides in the same flow (separate transactional use case;
      // a variant failure keeps the product saved and reports the variant error)
      if (_variantsEnabled || (_existingVariants?.isNotEmpty ?? false)) {
        final variantResult = await SaveVariantSetupUseCase(
          services.database,
          SaveVariantSetupInput(
            storeId: services.settings!.storeId,
            productId: productId,
            enabled: _variantsEnabled,
            axes: [
              for (final axis in _axes)
                VariantAxisInput(name: axis.name, values: axis.values),
            ],
            combinations: [
              for (final c in _combinations)
                if (c.existingId == null)
                  VariantCombinationInput(
                    valuesByAxis: c.valuesByAxis,
                    isActive: c.isActive,
                  ),
            ],
            today: catalogToday(),
          ),
        ).execute();
        if (!variantResult.isSuccess && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                  (variantResult as UseCaseFailure<void>).failure.message)));
          setState(() => _saving = false);
          return;
        }
      }
      if (!mounted) return;
      setState(() => _saving = false);
      Navigator.of(context).pop(productId);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.productSaveFailed)));
    }
  }

  /// Builds the D-163 compatibility preview when the category changed: the
  /// affected old values are listed with their explicit resolution choices.
  Future<void> _previewCategoryChange() async {
    final services = AppScope.of(context);
    final storeId = services.settings!.storeId;
    final repo = CatalogReadRepository(services.database);
    final sourceDefs =
        await repo.effectiveDefinitionsRaw(storeId, _originalCategoryId!);
    final sourceValues =
        await repo.productAttributeValuesGrouped(storeId, widget.productId!);
    final sourceOptions = <String, List<Map<String, Object?>>>{};
    for (final def in sourceDefs) {
      sourceOptions[def['id'] as String] =
          await repo.attributeOptions(storeId, def['id'] as String);
    }
    // values whose definition does not exist (same key+type) in the
    // destination category are incompatible
    final destinationDefs =
        await repo.effectiveDefinitionsRaw(storeId, _categoryId!);
    final destinationKeys = {
      for (final d in destinationDefs) '${d['key']}\u0000${d['value_type']}': d
    };
    final incompatible = <Map<String, Object?>>[];
    for (final def in sourceDefs) {
      final key = '${def['key']}\u0000${def['value_type']}';
      if (destinationKeys.containsKey(key)) continue;
      final values = sourceValues[def['id'] as String] ?? const [];
      for (final value in values) {
        if ((value['is_legacy'] as int) == 1) continue;
        incompatible.add({...def, 'currentValue': value});
      }
    }
    if (!mounted) return;
    setState(() {
      _incompatibleCurrentValues = incompatible;
      _incompatibleDecisions = {
        for (final item in incompatible)
          (item['id'] as String): _IncompatibleDecision(
            rawValue:
                _rawFromValue(item['currentValue'] as Map<String, Object?>),
          ),
      };
    });
    if (incompatible.isEmpty) {
      await _save();
      return;
    }
    await _showIncompatibleSheet();
  }

  RawAttributeValue _rawFromValue(Map<String, Object?> value) {
    return RawAttributeValue(
      text: value['value_text'] as String?,
      scaledNumber: value['value_integer'] as int?,
      optionId: value['option_id'] as String?,
      dateJy: value['value_jy'] as int?,
      dateJm: value['value_jm'] as int?,
      dateJd: value['value_jd'] as int?,
    );
  }

  Future<void> _showIncompatibleSheet() async {
    final l10n = AppLocalizations.of(context)!;
    final destinationDefs =
        await CatalogReadRepository(AppScope.of(context).database)
            .effectiveDefinitionsRaw(
                AppScope.of(context).settings!.storeId, _categoryId!);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) => Padding(
            padding: const EdgeInsets.all(OniTokens.space16),
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(l10n.productCategoryMovePreviewTitle,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(l10n.productCategoryMoveChangedNotice,
                    style: const TextStyle(fontSize: 12)),
                const SizedBox(height: OniTokens.space12),
                for (final item in _incompatibleCurrentValues!)
                  Container(
                    margin: const EdgeInsets.only(bottom: OniTokens.space12),
                    padding: const EdgeInsets.all(OniTokens.space12),
                    decoration: BoxDecoration(
                      color: Theme.of(sheetContext).colorScheme.surface,
                      borderRadius:
                          BorderRadius.circular(OniTokens.radiusControl),
                      border: Border.all(color: context.oniTokens.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${item['label']} (${item['value_type']})',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        // D-163: mapping is only offered toward destination
                        // definitions with the SAME value type (audit fix).
                        Wrap(spacing: 8, children: [
                          for (final decision in [
                            if (destinationDefs.any(
                                (d) => d['value_type'] == item['value_type']))
                              _IncompatibleResolution.map,
                            _IncompatibleResolution.keepLegacy,
                            _IncompatibleResolution.remove,
                          ])
                            ChoiceChip(
                              label: Text(switch (decision) {
                                _IncompatibleResolution.map =>
                                  l10n.productCategoryMoveMap,
                                _IncompatibleResolution.keepLegacy =>
                                  l10n.productCategoryMoveKeepLegacy,
                                _IncompatibleResolution.remove =>
                                  l10n.productCategoryMoveRemove,
                              }),
                              selected:
                                  _incompatibleDecisions[item['id'] as String]
                                          ?.resolution ==
                                      decision,
                              onSelected: (_) => setSheetState(() {
                                _incompatibleDecisions[item['id'] as String] =
                                    _IncompatibleDecision(
                                  rawValue: _incompatibleDecisions[
                                          item['id'] as String]!
                                      .rawValue,
                                  resolution: decision,
                                  targetDefinitionId:
                                      decision == _IncompatibleResolution.map
                                          ? (destinationDefs
                                              .where((d) =>
                                                  d['value_type'] ==
                                                  item['value_type'])
                                              .firstOrNull?['id'] as String?)
                                          : null,
                                );
                              }),
                            ),
                        ]),
                        if (_incompatibleDecisions[item['id'] as String]
                                ?.resolution ==
                            _IncompatibleResolution.map)
                          DropdownButtonFormField<String>(
                            initialValue:
                                _incompatibleDecisions[item['id'] as String]!
                                    .targetDefinitionId,
                            items: [
                              for (final d in destinationDefs)
                                if (d['value_type'] == item['value_type'])
                                  DropdownMenuItem<String>(
                                    value: d['id'] as String,
                                    child: Text(
                                        '${d['label']} (${d['value_type']})'),
                                  ),
                            ],
                            onChanged: (value) => setSheetState(() {
                              _incompatibleDecisions[item['id'] as String] =
                                  _IncompatibleDecision(
                                rawValue: _incompatibleDecisions[
                                        item['id'] as String]!
                                    .rawValue,
                                resolution: _IncompatibleResolution.map,
                                targetDefinitionId: value,
                              );
                            }),
                          ),
                      ],
                    ),
                  ),
                FilledButton(
                  onPressed: () {
                    final allResolved = _incompatibleDecisions.values
                        .every((d) => d.resolution != null);
                    if (!allResolved) return;
                    Navigator.of(sheetContext).pop();
                    _save();
                  },
                  child: Text(l10n.productCategoryMoveApply),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _confirmLeave() async {
    final l10n = AppLocalizations.of(context)!;
    if (!_isEdit &&
        _nameController.text.isEmpty &&
        _priceControllers['sale_1']!.text.isEmpty) {
      return true;
    }
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.productFormUnsavedChangesTitle),
        content: Text(l10n.productFormUnsavedChangesBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.productFormStay),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.productFormLeave),
          ),
        ],
      ),
    );
    return result ?? false;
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await _confirmLeave();
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: tokens.background,
        appBar: AppBar(
          backgroundColor: tokens.background,
          title: Text(
              _isEdit ? l10n.productFormTitleEdit : l10n.productFormTitleNew),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(OniTokens.space16),
            children: [
              _sectionTitle(tokens, l10n.productFormCodeLabel),
              _card(tokens,
                  child: Column(children: [
                    TextFormField(
                      controller: _codeController,
                      decoration: InputDecoration(
                        labelText: l10n.productFormCodeLabel,
                        helperText: l10n.productFormCodeAuto,
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(OniTokens.radiusControl)),
                      ),
                    ),
                    if (_isEdit)
                      SwitchListTile(
                        title: Text(l10n.productFormArchiveToggle),
                        value: _archived,
                        onChanged: (value) async {
                          if (value) {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: Text(l10n.productFormArchiveToggle),
                                content: Text(l10n.productFormArchiveConfirm),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(false),
                                    child: Text(l10n.productFormStay),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(true),
                                    child: Text(l10n.productFormLeave),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true) return;
                          }
                          setState(() => _archived = value);
                        },
                      ),
                  ])),
              _sectionTitle(tokens, l10n.productFormImageSection),
              _card(tokens,
                  child: Row(children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: tokens.surfaceSecondary,
                        borderRadius:
                            BorderRadius.circular(OniTokens.radiusControl),
                      ),
                      child: Icon(Icons.image_outlined,
                          color: tokens.textSecondary),
                    ),
                    const SizedBox(width: OniTokens.space12),
                    Text(l10n.productFormImageAdd,
                        style: TextStyle(color: tokens.textSecondary)),
                  ])),
              _sectionTitle(tokens, l10n.productFormNameLabel),
              _card(tokens,
                  child: TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: l10n.productFormNameLabel,
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(OniTokens.radiusControl)),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? l10n.productFormRequiredField
                        : null,
                  )),
              _sectionTitle(tokens, l10n.productFormCategoryLabel),
              _card(tokens,
                  child: DropdownButtonFormField<String>(
                    initialValue: _categoryId,
                    decoration: InputDecoration(
                      labelText: l10n.productFormCategoryLabel,
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(OniTokens.radiusControl)),
                    ),
                    items: [
                      for (final c in _categories!)
                        if ((c['is_archived'] as int) == 0)
                          DropdownMenuItem<String>(
                            value: c['id'] as String,
                            child: Text(c['name'] as String),
                          ),
                    ],
                    onChanged: (value) => setState(() => _categoryId = value),
                    validator: (value) =>
                        value == null ? l10n.productFormRequiredField : null,
                  )),
              _sectionTitle(tokens, l10n.productFormUnitsSection),
              _card(tokens,
                  child: Column(children: [
                    DropdownButtonFormField<String>(
                      initialValue: _baseUnitId,
                      decoration: InputDecoration(
                        labelText: l10n.productFormBaseUnitLabel,
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(OniTokens.radiusControl)),
                      ),
                      items: [
                        for (final u in _units!)
                          DropdownMenuItem<String>(
                            value: u['id'] as String,
                            child: Text(u['name_fa'] as String),
                          ),
                      ],
                      onChanged: (value) => setState(() => _baseUnitId = value),
                      validator: (value) =>
                          value == null ? l10n.productFormRequiredField : null,
                    ),
                    for (var i = 0; i < _subUnits.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(top: OniTokens.space8),
                        child: Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _subUnits[i].unitId,
                                decoration: InputDecoration(
                                  labelText: l10n.productFormSubUnitLabel,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                          OniTokens.radiusControl)),
                                ),
                                items: [
                                  for (final u in _units!)
                                    if (u['id'] != _baseUnitId)
                                      DropdownMenuItem<String>(
                                        value: u['id'] as String,
                                        child: Text(u['name_fa'] as String),
                                      ),
                                ],
                                onChanged: (value) =>
                                    setState(() => _subUnits[i] = SubUnitInput(
                                          unitId: value!,
                                          numerator: _subUnits[i].numerator,
                                          denominator: _subUnits[i].denominator,
                                        )),
                              ),
                            ),
                            const SizedBox(width: OniTokens.space8),
                            Expanded(
                              child: TextFormField(
                                initialValue:
                                    '${_subUnits[i].numerator}/${_subUnits[i].denominator}',
                                decoration: InputDecoration(
                                  labelText: l10n.productFormConversionLabel,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                          OniTokens.radiusControl)),
                                ),
                                onChanged: (value) {
                                  final parts = value.split('/');
                                  final n = int.tryParse(
                                      normalizeDigits(parts.first.trim()));
                                  final d = parts.length > 1
                                      ? int.tryParse(
                                          normalizeDigits(parts[1].trim()))
                                      : null;
                                  if (n != null &&
                                      d != null &&
                                      n > 0 &&
                                      d > 0) {
                                    setState(() => _subUnits[i] = SubUnitInput(
                                        unitId: _subUnits[i].unitId,
                                        numerator: n,
                                        denominator: d));
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _subUnits.removeAt(i)),
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ],
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () {
                        final candidate = _units!
                            .map((u) => u['id'] as String)
                            .where((id) =>
                                id != _baseUnitId &&
                                !_subUnits.any((s) => s.unitId == id))
                            .firstOrNull;
                        if (candidate == null) return;
                        setState(() => _subUnits.add(SubUnitInput(
                            unitId: candidate, numerator: 1, denominator: 1)));
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.productFormAddSubUnit),
                    ),
                  ])),
              _sectionTitle(tokens, l10n.productFormBarcodesSection),
              _card(tokens,
                  child: Column(children: [
                    for (var i = 0; i < _barcodeRows.length; i++)
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: OniTokens.space8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                initialValue: _barcodeRows[i].barcode,
                                decoration: InputDecoration(
                                  labelText: _barcodeRows[i].unitId == null
                                      ? l10n.productFormBarcodeProduct
                                      : l10n.productFormBarcodeUnit,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                          OniTokens.radiusControl)),
                                ),
                                onChanged: (value) =>
                                    _barcodeRows[i].barcode = value,
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _barcodeRows.removeAt(i)),
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ],
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () => setState(() => _barcodeRows
                          .add(_BarcodeRow(barcode: '', unitId: null))),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.productFormAddBarcode),
                    ),
                  ])),
              _sectionTitle(tokens, l10n.productFormStockSection),
              _card(tokens,
                  child: Text(
                      _isEdit
                          ? l10n.productFormStockNotRecorded
                          : l10n.productFormStockNotRecorded,
                      style: TextStyle(color: tokens.textSecondary))),
              _sectionTitle(tokens, l10n.productFormMinStockSection),
              _card(tokens,
                  child: Column(children: [
                    for (var i = 0; i < _minStockRows.length; i++)
                      Padding(
                        padding:
                            const EdgeInsets.only(bottom: OniTokens.space8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                (_warehouses!
                                        .where((w) =>
                                            w['id'] ==
                                            _minStockRows[i].warehouseId)
                                        .firstOrNull?['name'] as String?) ??
                                    '',
                                style: TextStyle(
                                    color: tokens.textPrimary, fontSize: 14),
                              ),
                            ),
                            SizedBox(
                              width: 120,
                              child: TextFormField(
                                initialValue:
                                    _minStockRows[i].qtyScaled.toString(),
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                          OniTokens.radiusControl)),
                                ),
                                onChanged: (value) {
                                  final parsed =
                                      int.tryParse(normalizeDigits(value));
                                  if (parsed != null && parsed >= 0) {
                                    _minStockRows[i].qtyScaled = parsed;
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _minStockRows.removeAt(i)),
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ],
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () {
                        final candidate = _warehouses!
                            .map((w) => w['id'] as String)
                            .where((id) =>
                                !_minStockRows.any((m) => m.warehouseId == id))
                            .firstOrNull;
                        if (candidate == null) return;
                        setState(() => _minStockRows.add(_MinStockRow(
                            warehouseId: candidate, qtyScaled: 0)));
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.productFormAddMinStock),
                    ),
                  ])),
              _sectionTitle(tokens, l10n.productFormPurchaseRefLabel),
              _card(tokens,
                  child: Column(children: [
                    TextFormField(
                      controller: _purchaseRefController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.productFormPurchaseRefLabel,
                        helperText: l10n.productFormPurchaseRefHint,
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(OniTokens.radiusControl)),
                      ),
                    ),
                  ])),
              _sectionTitle(tokens, l10n.productFormSalePriceLabel),
              _card(tokens,
                  child: Column(children: [
                    TextFormField(
                      controller: _priceControllers['sale_1'],
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText:
                            '${l10n.productFormSalePriceLabel} — ${priceLevelName(context, 'sale_1')}',
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(OniTokens.radiusControl)),
                      ),
                    ),
                    if (_defaultPriceKind == null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: () =>
                              setState(() => _defaultPriceKind = 'sale_1'),
                          child: Text(l10n.productFormDefaultLevel),
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () => setState(
                          () => _priceDetailsExpanded = !_priceDetailsExpanded),
                      icon: Icon(
                          _priceDetailsExpanded
                              ? Icons.expand_less
                              : Icons.expand_more,
                          size: 18),
                      label: Text(l10n.productFormPriceDetails),
                    ),
                    if (_priceDetailsExpanded)
                      _priceDetailsSection(tokens, l10n),
                  ])),
              _sectionTitle(tokens, l10n.productFormMoreSection),
              _card(tokens,
                  child: Column(children: [
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _moreExpanded = !_moreExpanded),
                      icon: Icon(
                          _moreExpanded ? Icons.expand_less : Icons.expand_more,
                          size: 18),
                      label: Text(l10n.productFormMoreSection),
                    ),
                    if (_moreExpanded) _moreSection(tokens, l10n),
                  ])),
              const SizedBox(height: OniTokens.space16),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.all(OniTokens.space16),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.border)),
            ),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: tokens.primary,
                foregroundColor: tokens.background,
                minimumSize: const Size.fromHeight(OniTokens.minTouchTarget),
              ),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: tokens.background),
                    )
                  : Text(_isEdit
                      ? l10n.productFormSaveChanges
                      : l10n.productFormSave),
            ),
          ),
        ),
      ),
    );
  }

  Widget _priceDetailsSection(OniTokens tokens, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final kind in const ['sale_2', 'sale_3'])
          Padding(
            padding: const EdgeInsets.only(bottom: OniTokens.space8),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceControllers[kind],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: priceLevelName(context, kind),
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(OniTokens.radiusControl)),
                    ),
                  ),
                ),
                if (_defaultPriceKind == kind)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(l10n.productFormDefaultLevel,
                        style: TextStyle(color: tokens.primary, fontSize: 12)),
                  )
                else
                  TextButton(
                    onPressed: () => setState(() => _defaultPriceKind = kind),
                    child: Text(l10n.productFormDefaultLevel),
                  ),
              ],
            ),
          ),
        TextFormField(
          controller: _minSalePriceController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: l10n.productFormMinimumSalePrice,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(OniTokens.radiusControl)),
          ),
        ),
        const SizedBox(height: OniTokens.space12),
        Text(l10n.productFormRulesSection,
            style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
        for (final rule in _existingRules ?? const [])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              '${rule['group_name'] ?? ''}'
              '${rule['min_base_qty_scaled'] != null ? ' · ${rule['min_base_qty_scaled']}' : ''}'
              ' → ${priceLevelName(context, rule['price_kind'] as String)}',
              style: TextStyle(color: tokens.textPrimary, fontSize: 13),
            ),
          ),
        // rule editing opens in the pricing sheet (single domain reference)
        TextButton.icon(
          onPressed: () => _openRulesSheet(l10n),
          icon: const Icon(Icons.tune, size: 18),
          label: Text(l10n.productFormAddRule),
        ),
        const SizedBox(height: OniTokens.space8),
        Text(l10n.productFormTemporarySection,
            style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
        for (final temp in _activeTemporaries ?? const [])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Expanded(
                child: Text(l10n.productFormTemporaryActiveNotice,
                    style: TextStyle(color: tokens.warning, fontSize: 12)),
              ),
              TextButton(
                onPressed: () async {
                  final services = AppScope.of(context);
                  final result = await EndTemporaryPriceUseCase(
                    services.database,
                    EndTemporaryPriceInput(
                      storeId: services.settings!.storeId,
                      temporaryId: temp['id'] as String,
                      today: catalogToday(),
                    ),
                  ).execute();
                  if (!mounted) return;
                  if (result.isSuccess) {
                    setState(() {
                      (_activeTemporaries ??= [])
                          .removeWhere((t) => t['id'] == temp['id']);
                    });
                  }
                },
                child: Text(l10n.productFormEndTemporary),
              ),
            ]),
          ),
        if ((_activeTemporaries ?? const []).isEmpty)
          TextButton.icon(
            onPressed: () => _openTemporarySheet(l10n),
            icon: const Icon(Icons.schedule, size: 18),
            label: Text(l10n.productFormStartTemporary),
          ),
      ],
    );
  }

  Future<void> _openRulesSheet(AppLocalizations l10n) async {
    final services = AppScope.of(context);
    final repo = CatalogReadRepository(services.database);
    final groups = await repo.customerGroups(services.settings!.storeId);
    if (!mounted) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        String? groupType = 'quantity_tier';
        String? groupId;
        final qtyController = TextEditingController();
        String targetKind = 'sale_2';
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) => Padding(
            padding: const EdgeInsets.all(OniTokens.space16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.productFormRulesSection,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: OniTokens.space12),
                Wrap(spacing: 8, children: [
                  for (final (type, label) in [
                    ('quantity_tier', l10n.productFormRuleQtyOnly),
                    if (groups.isNotEmpty)
                      ('customer_group', l10n.productFormRuleGroupOnly),
                    if (groups.isNotEmpty)
                      ('combined', l10n.productFormRuleCombined),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: groupType == type,
                      onSelected: (_) => setSheetState(() => groupType = type),
                    ),
                ]),
                if (groups.isNotEmpty && groupType != 'quantity_tier')
                  DropdownButtonFormField<String>(
                    initialValue: groupId,
                    decoration: InputDecoration(
                      labelText: l10n.productFormRuleGroup,
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(OniTokens.radiusControl)),
                    ),
                    items: [
                      for (final g in groups)
                        if ((g['is_archived'] as int) == 0)
                          DropdownMenuItem<String>(
                            value: g['id'] as String,
                            child: Text(g['name'] as String),
                          ),
                    ],
                    onChanged: (value) => setSheetState(() => groupId = value),
                  ),
                if (groupType != 'customer_group')
                  TextFormField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.productFormRuleMinQty,
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(OniTokens.radiusControl)),
                    ),
                  ),
                DropdownButtonFormField<String>(
                  initialValue: targetKind,
                  decoration: InputDecoration(
                    labelText: l10n.productFormRuleTargetLevel,
                    border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(OniTokens.radiusControl)),
                  ),
                  items: [
                    for (final kind in const ['sale_1', 'sale_2', 'sale_3'])
                      DropdownMenuItem<String>(
                        value: kind,
                        child: Text(priceLevelName(context, kind)),
                      ),
                  ],
                  onChanged: (value) =>
                      setSheetState(() => targetKind = value!),
                ),
                if (groups.isEmpty)
                  Text(l10n.productFormNoGroups,
                      style: TextStyle(
                          color: Theme.of(sheetContext)
                              .colorScheme
                              .onSurfaceVariant,
                          fontSize: 12)),
                const SizedBox(height: OniTokens.space12),
                FilledButton(
                  onPressed: () async {
                    final qty = int.tryParse(
                        normalizeDigits(qtyController.text.trim()));
                    final rules = [
                      PricingRuleInput(
                        priceKind: targetKind,
                        ruleType: groupType!,
                        customerGroupId:
                            groupType == 'quantity_tier' ? null : groupId,
                        minBaseQtyScaled:
                            groupType == 'customer_group' ? null : qty,
                      ),
                    ];
                    final result = await SavePricingRulesUseCase(
                      services.database,
                      SavePricingRulesInput(
                        storeId: services.settings!.storeId,
                        productId: widget.productId!,
                        rules: [
                          ...?_existingRules?.map((r) => PricingRuleInput(
                                priceKind: r['price_kind'] as String,
                                ruleType: r['rule_type'] as String,
                                customerGroupId:
                                    r['customer_group_id'] as String?,
                                minBaseQtyScaled:
                                    r['min_base_qty_scaled'] as int?,
                              )),
                          ...rules,
                        ],
                        today: catalogToday(),
                      ),
                    ).execute();
                    if (!sheetContext.mounted) return;
                    if (result.isSuccess) {
                      Navigator.of(sheetContext).pop(true);
                    } else {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(
                          content: Text((result as UseCaseFailure<void>)
                              .failure
                              .message)));
                    }
                  },
                  child: Text(l10n.productFormAddRule),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (saved == true) {
      final refreshed = await repo.pricingRules(
          services.settings!.storeId, widget.productId!);
      if (!mounted) return;
      setState(() => _existingRules = refreshed);
    }
  }

  Future<void> _openTemporarySheet(AppLocalizations l10n) async {
    final services = AppScope.of(context);
    final today = catalogToday();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        String target = 'level_amount';
        String? priceKind = 'sale_1';
        String? defaultKind;
        String mode = 'fixed';
        final amountController = TextEditingController();
        final percentController = TextEditingController();
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) => Padding(
            padding: const EdgeInsets.all(OniTokens.space16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.productFormTemporarySection,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: OniTokens.space12),
                Wrap(spacing: 8, children: [
                  ChoiceChip(
                    label: Text(l10n.productFormTemporaryLevel),
                    selected: target == 'level_amount',
                    onSelected: (_) =>
                        setSheetState(() => target = 'level_amount'),
                  ),
                  ChoiceChip(
                    label: Text(l10n.productFormTemporaryDefault),
                    selected: target == 'default_level',
                    onSelected: (_) =>
                        setSheetState(() => target = 'default_level'),
                  ),
                ]),
                if (target == 'level_amount')
                  Wrap(spacing: 8, children: [
                    for (final kind in const ['sale_1', 'sale_2', 'sale_3'])
                      ChoiceChip(
                        label: Text(priceLevelName(context, kind)),
                        selected: priceKind == kind,
                        onSelected: (_) =>
                            setSheetState(() => priceKind = kind),
                      ),
                  ]),
                if (target == 'default_level')
                  Wrap(spacing: 8, children: [
                    for (final kind in const ['sale_1', 'sale_2', 'sale_3'])
                      ChoiceChip(
                        label: Text(priceLevelName(context, kind)),
                        selected: defaultKind == kind,
                        onSelected: (_) =>
                            setSheetState(() => defaultKind = kind),
                      ),
                  ]),
                if (target == 'level_amount')
                  Wrap(spacing: 8, children: [
                    ChoiceChip(
                      label: Text(l10n.productFormTemporaryFixed),
                      selected: mode == 'fixed',
                      onSelected: (_) => setSheetState(() => mode = 'fixed'),
                    ),
                    ChoiceChip(
                      label: Text(l10n.productFormTemporaryFormula),
                      selected: mode == 'formula',
                      onSelected: (_) => setSheetState(() => mode = 'formula'),
                    ),
                  ]),
                if (target == 'level_amount' && mode == 'fixed')
                  TextFormField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.productQuickAddPriceLabel,
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(OniTokens.radiusControl)),
                    ),
                  ),
                if (target == 'level_amount' && mode == 'formula')
                  TextFormField(
                    controller: percentController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.productFormPercentValue,
                      border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(OniTokens.radiusControl)),
                    ),
                  ),
                Text(
                    '${l10n.productFormTemporaryStart}: ${today.year}/${today.month}/${today.day}',
                    style: TextStyle(
                        color:
                            Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                        fontSize: 12)),
                FilledButton(
                  onPressed: () async {
                    final amount =
                        int.tryParse(normalizeDigits(amountController.text));
                    final percent =
                        int.tryParse(normalizeDigits(percentController.text));
                    final display = services.display;
                    final amountRial = mode == 'fixed' && amount != null
                        ? (display.moneyUnit == MoneyDisplayUnit.rial
                            ? amount
                            : amount * 10)
                        : null;
                    final result = await StartTemporaryPriceUseCase(
                      services.database,
                      StartTemporaryPriceInput(
                        storeId: services.settings!.storeId,
                        productId: widget.productId!,
                        target: target,
                        priceKind: target == 'level_amount' ? priceKind : null,
                        tempDefaultPriceKind:
                            target == 'default_level' ? defaultKind : null,
                        mode: target == 'level_amount' ? mode : null,
                        amountRial: amountRial,
                        percentNumerator: mode == 'formula' && percent != null
                            ? percent
                            : null,
                        percentDenominator:
                            mode == 'formula' && percent != null ? 100 : null,
                        startJy: today.year,
                        startJm: today.month,
                        startJd: today.day,
                        endJy: today.year,
                        endJm: today.month,
                        endJd: today.day,
                        today: today,
                      ),
                    ).execute();
                    if (!sheetContext.mounted) return;
                    if (result.isSuccess) {
                      Navigator.of(sheetContext).pop(true);
                    } else {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(
                          content: Text((result as UseCaseFailure<String>)
                              .failure
                              .message)));
                    }
                  },
                  child: Text(l10n.productFormStartTemporary),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (saved == true) {
      final refreshed = await CatalogReadRepository(services.database)
          .activeTemporaries(services.settings!.storeId, widget.productId!);
      if (!mounted) return;
      setState(() => _activeTemporaries = refreshed);
    }
  }

  Widget _moreSection(OniTokens tokens, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _notesController,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'یادداشت',
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(OniTokens.radiusControl)),
          ),
        ),
        const SizedBox(height: OniTokens.space12),
        Text(l10n.productFormTagsLabel,
            style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
        Wrap(
          spacing: 8,
          children: [
            for (final tag in _tags!)
              FilterChip(
                label: Text(tag['name'] as String),
                selected: _selectedTagIds.contains(tag['id']),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedTagIds.add(tag['id'] as String);
                    } else {
                      _selectedTagIds.remove(tag['id']);
                    }
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: OniTokens.space12),
        Text(l10n.productFormVariantsLabel,
            style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
        SwitchListTile(
          title: Text(l10n.productFormVariantsEnable),
          value: _variantsEnabled,
          onChanged: (value) => setState(() => _variantsEnabled = value),
        ),
        if (_variantsEnabled) ...[
          for (var i = 0; i < _axes.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: OniTokens.space8),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _axes[i].name,
                      decoration: InputDecoration(
                        labelText: l10n.productFormAddVariantAxis,
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(OniTokens.radiusControl)),
                      ),
                      onChanged: (value) => _axes[i].name = value,
                    ),
                  ),
                  Expanded(
                    child: TextFormField(
                      initialValue: _axes[i].values.join('، '),
                      decoration: InputDecoration(
                        labelText: l10n.attributeOptionsLabel,
                        border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(OniTokens.radiusControl)),
                      ),
                      onChanged: (value) => _axes[i].values = value
                          .split(RegExp(r'[،,]'))
                          .map((e) => e.trim())
                          .toList(),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _axes.removeAt(i)),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
            ),
          TextButton.icon(
            onPressed: () => setState(
                () => _axes.add(_VariantAxisRow(name: '', values: []))),
            icon: const Icon(Icons.add, size: 18),
            label: Text(l10n.productFormAddVariantAxis),
          ),
          for (final combination in _combinations)
            if (combination.existingId == null)
              Padding(
                padding: const EdgeInsets.only(bottom: OniTokens.space4),
                child: Text(
                  combination.valuesByAxis.entries
                      .map((e) => '${e.key}: ${e.value}')
                      .join(' · '),
                  style: TextStyle(color: tokens.textPrimary, fontSize: 13),
                ),
              ),
          if (_axes.isNotEmpty && _axes.every((a) => a.values.isNotEmpty))
            TextButton.icon(
              onPressed: () {
                // real combination picker: one value per axis, manually chosen
                _openCombinationPicker(l10n);
              },
              icon: const Icon(Icons.add, size: 18),
              label: Text(l10n.productFormAddCombination),
            ),
        ],
      ],
    );
  }

  Future<void> _openCombinationPicker(AppLocalizations l10n) async {
    final selections = {for (final axis in _axes) axis.name: axis.values.first};
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l10n.productFormAddCombination),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final axis in _axes)
                DropdownButtonFormField<String>(
                  initialValue: selections[axis.name],
                  decoration: InputDecoration(labelText: axis.name),
                  items: [
                    for (final value in axis.values)
                      DropdownMenuItem<String>(
                          value: value, child: Text(value)),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => selections[axis.name] = value!),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.productFormLeave),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.productFormAddCombination),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      setState(() => _combinations.add(_VariantCombinationRow(
          valuesByAxis: Map.of(selections), isActive: true)));
    }
  }

  Widget _sectionTitle(OniTokens tokens, String title) {
    return Padding(
      padding: const EdgeInsets.only(
          top: OniTokens.space16, bottom: OniTokens.space8),
      child: Text(title,
          style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold)),
    );
  }

  Widget _card(OniTokens tokens, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(OniTokens.space12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(OniTokens.radiusCard),
        border: Border.all(color: tokens.border),
      ),
      child: child,
    );
  }
}

enum _IncompatibleResolution { map, keepLegacy, remove }

class _IncompatibleDecision {
  _IncompatibleDecision({
    required this.rawValue,
    this.resolution,
    this.targetDefinitionId,
  });
  final RawAttributeValue rawValue;
  final _IncompatibleResolution? resolution;
  final String? targetDefinitionId;
}

class _BarcodeRow {
  _BarcodeRow({required this.barcode, this.unitId});
  String barcode;
  final String? unitId;
}

class _MinStockRow {
  _MinStockRow({required this.warehouseId, required this.qtyScaled});
  final String warehouseId;
  int qtyScaled;
}

class _VariantAxisRow {
  _VariantAxisRow({required this.name, required this.values});
  String name;
  List<String> values;
}

class _VariantCombinationRow {
  _VariantCombinationRow({
    required this.valuesByAxis,
    required this.isActive,
    this.existingId,
  });
  final Map<String, String> valuesByAxis;
  final bool isActive;
  final String? existingId;
}

String priceLevelName(BuildContext context, String kind) {
  final l10n = AppLocalizations.of(context)!;
  return switch (kind) {
    'sale_1' => l10n.productFormPriceLevel(1),
    'sale_2' => l10n.productFormPriceLevel(2),
    'sale_3' => l10n.productFormPriceLevel(3),
    _ => kind,
  };
}
