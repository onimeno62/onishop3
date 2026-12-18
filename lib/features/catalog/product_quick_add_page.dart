// Product quick-add — the approved four-field path (product-form.md §§1/§12.2,
// D-134 preservation: the separate quick path is NOT merged into the full
// form). Name, category, base unit, default sale price — nothing else is
// required; after save the user may continue to the full form (§1).
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../shared/catalog_clock.dart';
import '../shared/digit_utils.dart';
import '../shared/state_views.dart';
import '../shared/money_display.dart';
import 'catalog_strings.dart';
import 'data/catalog_repositories.dart';
import 'data/catalog_usecases.dart';
import '../../core/usecase/transactional_usecase.dart';
import 'product_form_page.dart';

class ProductQuickAddPage extends StatefulWidget {
  const ProductQuickAddPage({super.key});

  @override
  State<ProductQuickAddPage> createState() => _ProductQuickAddPageState();
}

class _ProductQuickAddPageState extends State<ProductQuickAddPage> {
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _categoryId;
  String? _baseUnitId;
  bool _saving = false;
  String? _savedProductId;
  String? _error;

  CatalogReadRepository? _repo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repo != null) return;
    _repo = CatalogReadRepository(AppScope.of(context).database);
    _bootstrapDefaults();
  }

  Future<void> _bootstrapDefaults() async {
    final services = AppScope.of(context);
    final storeId = services.settings!.storeId;
    final repo = _repo!;
    final (_, _) = await repo.ensureUncategorizedCategory(storeId);
    final categories = await repo.listCategories(storeId);
    final units = await repo.units();
    if (!mounted) return;
    setState(() {
      _categoryId = categories
          .where((c) => (c['is_archived'] as int) == 0)
          .firstOrNull?['id'] as String?;
      _baseUnitId = units.isNotEmpty ? units.first['id'] as String : null;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final services = AppScope.of(context);
      final display = services.display;
      final parsed = parseMoneyInput(_priceController.text);
      // D-162 (audit F-1): an empty field means UNSET — the product is saved
      // without a price row and shows «نیازمند تعیین قیمت». A typed zero is
      // rejected (validator + the domain layer); it is never sent as 0.
      final salePrices = <String, int>{};
      if (parsed != null) {
        salePrices['sale_1'] = display.moneyUnit == MoneyDisplayUnit.rial
            ? parsed
            : parsed * 10; // exact Toman→Rial (D-103)
      }
      final useCase = SaveProductUseCase(
        services.database,
        SaveProductInput(
          storeId: services.settings!.storeId,
          name: _nameController.text,
          categoryId: _categoryId!,
          baseUnitId: _baseUnitId!,
          salePrices: salePrices,
          today: catalogToday(),
        ),
      );
      final result = await useCase.execute();
      if (!mounted) return;
      if (!result.isSuccess) {
        setState(() {
          _saving = false;
          _error = (result as UseCaseFailure<String>).failure.message;
        });
        return;
      }
      setState(() {
        _saving = false;
        _savedProductId = (result as UseCaseSuccess<String>).value;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l10n.productSaveFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    if (_savedProductId != null) {
      return Scaffold(
        backgroundColor: tokens.background,
        appBar: AppBar(
          backgroundColor: tokens.background,
          title: Text(l10n.productQuickAddTitle,
              style: TextStyle(color: tokens.textPrimary)),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StateMessageView(
                kind: SharedStateKind.empty,
                title: l10n.saveSuccessGeneric,
              ),
              const SizedBox(height: OniTokens.space16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primary,
                  foregroundColor: tokens.background,
                ),
                onPressed: () {
                  Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
                    builder: (_) => ProductFormPage(productId: _savedProductId),
                  ));
                },
                child: Text(l10n.productQuickAddContinue),
              ),
            ],
          ),
        ),
      );
    }
    final categories = _categoriesFuture();
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: tokens.background,
        title: Text(l10n.productQuickAddTitle,
            style: TextStyle(color: tokens.textPrimary)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(OniTokens.space16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.productQuickAddNameLabel,
                border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(OniTokens.radiusControl)),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? l10n.productFormRequiredField
                  : null,
            ),
            const SizedBox(height: OniTokens.space16),
            _categoryField(l10n, tokens, categories),
            const SizedBox(height: OniTokens.space16),
            _unitField(l10n, tokens),
            const SizedBox(height: OniTokens.space16),
            TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.productQuickAddPriceLabel,
                border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(OniTokens.radiusControl)),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return null; // unset price is the approved «نیازمند تعیین قیمت» state
                }
                final parsed = parseMoneyInput(value);
                if (parsed == null) {
                  return l10n.productFormRequiredField;
                }
                // D-162: zero is not a price; the domain rejects it as well.
                if (parsed <= 0) {
                  return kPricePositiveRequired;
                }
                return null;
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: OniTokens.space12),
              StateMessageView(kind: SharedStateKind.error, title: _error!),
            ],
            const SizedBox(height: OniTokens.space24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: tokens.primary,
                foregroundColor: tokens.background,
                minimumSize: const Size.fromHeight(OniTokens.minTouchTarget),
              ),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.productQuickAddSave),
            ),
          ],
        ),
      ),
    );
  }

  Future<List<Map<String, Object?>>>? _categoriesFuture() => null;

  Widget _categoryField(AppLocalizations l10n, OniTokens tokens,
      Future<List<Map<String, Object?>>>? ignored) {
    final services = AppScope.of(context);
    final storeId = services.settings!.storeId;
    return FutureBuilder<List<Map<String, Object?>>>(
      future: _repo!.listCategories(storeId),
      builder: (context, snapshot) {
        final categories = (snapshot.data ?? const [])
            .where((c) => (c['is_archived'] as int) == 0)
            .toList();
        return DropdownButtonFormField<String>(
          initialValue: _categoryId,
          decoration: InputDecoration(
            labelText: l10n.productQuickAddCategoryLabel,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(OniTokens.radiusControl)),
          ),
          items: [
            for (final c in categories)
              DropdownMenuItem<String>(
                value: c['id'] as String,
                child: Text(c['name'] as String),
              ),
          ],
          onChanged: (value) => setState(() => _categoryId = value),
          validator: (value) =>
              value == null ? l10n.productFormRequiredField : null,
        );
      },
    );
  }

  Widget _unitField(AppLocalizations l10n, OniTokens tokens) {
    return FutureBuilder<List<Map<String, Object?>>>(
      future: _repo!.units(),
      builder: (context, snapshot) {
        final units = snapshot.data ?? const [];
        return DropdownButtonFormField<String>(
          initialValue: _baseUnitId,
          decoration: InputDecoration(
            labelText: l10n.productQuickAddUnitLabel,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(OniTokens.radiusControl)),
          ),
          items: [
            for (final u in units)
              DropdownMenuItem<String>(
                value: u['id'] as String,
                child: Text(u['name_fa'] as String),
              ),
          ],
          onChanged: (value) => setState(() => _baseUnitId = value),
          validator: (value) =>
              value == null ? l10n.productFormRequiredField : null,
        );
      },
    );
  }
}

/// Parses a normalized money input (Toman or Rial per the display unit is the
/// caller's conversion); accepts Persian/Arabic-Indic digits, returns integer.
int? parseMoneyInput(String input) {
  final normalized = normalizeDigits(input).replaceAll(RegExp(r'[,٬ ]'), '');
  return int.tryParse(normalized);
}
