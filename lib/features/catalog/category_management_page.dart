// Category / tag / attribute management surfaces (UX-06 Package §8, visual
// §18.6 owner-approved 2026-11-25).
//
// Category management: two-level tree with sticky group headers, row actions
// limited to the approved set (rename, move, deactivate, add subgroup), the
// protected default «دسته‌بندی‌نشده» row, and dependency-guarded deletion.
// Attribute management: per-category lists with inherited markers, typed
// forms, chip options. Tag management: flat list, deactivate as the safe
// default. D-146 tokens; empty states are real.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme/oni_tokens.dart';
import '../../l10n/generated/app_localizations.dart';
import '../shared/catalog_clock.dart';
import '../shared/state_views.dart';
import '../shared/digit_utils.dart';
import 'data/catalog_repositories.dart';
import 'data/catalog_usecases.dart';
import '../../../core/usecase/transactional_usecase.dart';
import 'domain/attribute_rules.dart';

class CategoryManagementPage extends StatefulWidget {
  const CategoryManagementPage({super.key});

  @override
  State<CategoryManagementPage> createState() => _CategoryManagementPageState();
}

enum _ManagementTab { categories, tags, attributes }

class _CategoryManagementPageState extends State<CategoryManagementPage> {
  List<Map<String, Object?>>? _categories;
  List<Map<String, Object?>>? _tags;
  String? _attributeCategoryId;
  List<Map<String, Object?>>? _attributeDefs;
  List<Map<String, Object?>>? _effectiveDefs;
  Map<String, List<Map<String, Object?>>> _defOptions = {};
  bool _loading = true;
  String? _error;
  _ManagementTab _tab = _ManagementTab.categories;

  String? get _storeId => AppScope.of(context).settings?.storeId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final storeId = _storeId!;
      final repo = CatalogReadRepository(AppScope.of(context).database);
      await repo.ensureUncategorizedCategory(storeId);
      final categories = await repo.listCategories(storeId);
      final tags = await repo.listTags(storeId);
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _tags = tags;
        _attributeCategoryId ??= categories
            .where((c) => (c['is_archived'] as int) == 0)
            .firstOrNull?['id'] as String?;
        _loading = false;
        _error = null;
      });
      if (_attributeCategoryId != null) {
        await _loadAttributes(_attributeCategoryId!);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _loadAttributes(String categoryId) async {
    final storeId = _storeId!;
    final repo = CatalogReadRepository(AppScope.of(context).database);
    final own = await repo.attributeDefinitionsForCategory(storeId, categoryId);
    final effective = await repo.effectiveDefinitionsRaw(storeId, categoryId);
    final options = <String, List<Map<String, Object?>>>{};
    for (final def in effective) {
      options[def['id'] as String] =
          await repo.attributeOptions(storeId, def['id'] as String);
    }
    if (!mounted) return;
    setState(() {
      _attributeDefs = own;
      _effectiveDefs = effective;
      _defOptions = options;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.oniTokens;
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        backgroundColor: tokens.background,
        title: Text(l10n.categoryPageTitle,
            style: TextStyle(color: tokens.textPrimary)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(OniTokens.space16),
            child: Wrap(
              spacing: 8,
              children: [
                for (final tab in _ManagementTab.values)
                  ChoiceChip(
                    label: Text(switch (tab) {
                      _ManagementTab.categories => l10n.categoryPageTitle,
                      _ManagementTab.tags => l10n.tagPageTitle,
                      _ManagementTab.attributes => l10n.attributePageTitle,
                    }),
                    selected: _tab == tab,
                    onSelected: (_) => setState(() => _tab = tab),
                  ),
              ],
            ),
          ),
          Expanded(child: _body(tokens, l10n)),
        ],
      ),
    );
  }

  Widget _body(OniTokens tokens, AppLocalizations l10n) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_error != null) {
      return StateMessageView(
        kind: SharedStateKind.error,
        title: l10n.productLoadFailed,
        explanation: _error,
        actionLabel: l10n.retryAction,
        onAction: _load,
      );
    }
    return switch (_tab) {
      _ManagementTab.categories => _categoriesList(tokens, l10n),
      _ManagementTab.tags => _tagsList(tokens, l10n),
      _ManagementTab.attributes => _attributesList(tokens, l10n),
    };
  }

  // ------------------------------------------------------------ categories

  Widget _categoriesList(OniTokens tokens, AppLocalizations l10n) {
    final categories = _categories!;
    final roots = categories.where((c) => c['parent_id'] == null).toList();
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        for (final root in roots)
          _categoryTile(tokens, l10n, root, 0, categories),
        if (roots.isEmpty)
          StateMessageView(
              kind: SharedStateKind.empty, title: l10n.stateEmptyCategories),
      ],
    );
  }

  bool _isProtectedCategory(Map<String, Object?> category) {
    final id = category['id'] as String?;
    if (id == null) return false;
    // resolved synchronously from the loaded list via the settings row when
    // present; the guard trigger is the authoritative enforcement anyway.
    return category['name'] == 'دسته‌بندی‌نشده';
  }

  Widget _categoryTile(
      OniTokens tokens,
      AppLocalizations l10n,
      Map<String, Object?> category,
      int depth,
      List<Map<String, Object?>> all) {
    final children =
        all.where((c) => c['parent_id'] == category['id']).toList();
    final isProtected = _isProtectedCategory(category);
    return Column(
      children: [
        Container(
          margin: EdgeInsets.only(
              bottom: OniTokens.space8, right: depth * OniTokens.space16),
          padding: const EdgeInsets.all(OniTokens.space12),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(OniTokens.radiusControl),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(category['name'] as String,
                        style:
                            TextStyle(color: tokens.textPrimary, fontSize: 15)),
                    Row(children: [
                      Text(
                        '${quantityText(category['product_count'] as int)} کالا · ${quantityText(category['child_count'] as int)} زیرگروه',
                        style: TextStyle(
                            color: tokens.textSecondary, fontSize: 12),
                      ),
                      if ((category['is_archived'] as int) == 1)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(l10n.productListArchivedBadge,
                              style: TextStyle(
                                  color: tokens.textSecondary, fontSize: 12)),
                        ),
                      if (isProtected)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Tooltip(
                            message: l10n.categoryProtected,
                            child: Icon(Icons.lock_outline,
                                size: 14, color: tokens.textSecondary),
                          ),
                        ),
                    ]),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                itemBuilder: (menuContext) => [
                  PopupMenuItem(
                      value: 'rename', child: Text(l10n.categoryRename)),
                  if (!isProtected)
                    PopupMenuItem(
                        value: 'add_sub',
                        child: Text(l10n.categoryAddSubgroup)),
                  if (!isProtected)
                    PopupMenuItem(
                        value: 'move', child: Text(l10n.categoryMove)),
                  if (!isProtected)
                    PopupMenuItem(
                        value: 'deactivate',
                        child: Text(l10n.categoryDeactivate)),
                ],
                onSelected: (value) => _categoryAction(value, category, l10n),
              ),
            ],
          ),
        ),
        for (final child in children)
          _categoryTile(tokens, l10n, child, depth + 1, all),
      ],
    );
  }

  String quantityText(int value) => toPersianDigits(value.toString());

  Future<void> _categoryAction(String action, Map<String, Object?> category,
      AppLocalizations l10n) async {
    final services = AppScope.of(context);
    final storeId = services.settings!.storeId;
    final nameController =
        TextEditingController(text: category['name'] as String);
    String? newName;
    String? moveTo;
    bool? deactivate;
    switch (action) {
      case 'rename':
        newName = await _textDialog(l10n.categoryRename, nameController);
        if (newName == null) return;
      case 'add_sub':
        newName = await _textDialog(l10n.categoryAddSubgroup, null);
        if (newName == null) return;
      case 'move':
        final categories = _categories!
            .where((c) =>
                c['id'] != category['id'] && (c['is_archived'] as int) == 0)
            .toList();
        moveTo = await _pickDialog(l10n.categoryMove, categories);
        if (moveTo == null) return;
      case 'deactivate':
        final productCount = category['product_count'] as int;
        final childCount = category['child_count'] as int;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.categoryDeactivate),
            content: Text(productCount > 0 || childCount > 0
                ? l10n.categoryHasDependencies
                : l10n.categoryDeactivate),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.productFormStay),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.categoryDeactivate),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        deactivate = true;
    }
    final result = await SaveCategoryUseCase(
      services.database,
      SaveCategoryInput(
        storeId: storeId,
        categoryId: action == 'add_sub' ? null : category['id'] as String,
        parentId: action == 'add_sub' ? category['id'] as String : null,
        name: newName ?? (category['name'] as String),
        renameTo: newName,
        moveToParentId: moveTo,
        deactivate: deactivate,
        today: catalogToday(),
      ),
    ).execute();
    if (!mounted) return;
    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text((result as UseCaseFailure<String>).failure.message)));
      return;
    }
    unawaited(_load());
  }

  Future<String?> _textDialog(
      String title, TextEditingController? controller) async {
    final textController = controller ?? TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(controller: textController, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.productFormStay),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(textController.text.trim()),
            child: Text(AppLocalizations.of(context)!.productListApplyFilter),
          ),
        ],
      ),
    );
    return result;
  }

  Future<String?> _pickDialog(
      String title, List<Map<String, Object?>> options) async {
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(title),
        children: [
          for (final option in options)
            SimpleDialogOption(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(option['id'] as String),
              child: Text(option['name'] as String),
            ),
        ],
      ),
    );
    return result;
  }

  // ------------------------------------------------------------------ tags

  Widget _tagsList(OniTokens tokens, AppLocalizations l10n) {
    final tags = _tags!;
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        FilledButton.icon(
          onPressed: () => _createTag(l10n),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.primary,
            foregroundColor: tokens.background,
          ),
          icon: const Icon(Icons.add, size: 18),
          label: Text(l10n.tagAdd),
        ),
        const SizedBox(height: OniTokens.space12),
        for (final tag in tags)
          Container(
            margin: const EdgeInsets.only(bottom: OniTokens.space8),
            padding: const EdgeInsets.all(OniTokens.space12),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(OniTokens.radiusControl),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tag['name'] as String,
                          style: TextStyle(
                              color: tokens.textPrimary, fontSize: 14)),
                      Text(
                        '${quantityText(tag['product_count'] as int)} کالا',
                        style: TextStyle(
                            color: tokens.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if ((tag['is_archived'] as int) == 1)
                  Text(l10n.productListArchivedBadge,
                      style:
                          TextStyle(color: tokens.textSecondary, fontSize: 12))
                else
                  TextButton(
                    onPressed: () => _deactivateTag(tag, l10n),
                    child: Text(l10n.tagDeactivate),
                  ),
              ],
            ),
          ),
        if (tags.isEmpty)
          StateMessageView(
              kind: SharedStateKind.empty, title: l10n.stateEmptyTags),
        const SizedBox(height: OniTokens.space8),
        Text(l10n.tagInactiveNote,
            style: TextStyle(color: tokens.textSecondary, fontSize: 12)),
      ],
    );
  }

  Future<void> _createTag(AppLocalizations l10n) async {
    final name = await _textDialog(l10n.tagAdd, null);
    if (name == null || name.isEmpty) return;
    final services = AppScope.of(context);
    final result = await SaveTagUseCase(
      services.database,
      SaveTagInput(
          storeId: services.settings!.storeId,
          name: name,
          today: catalogToday()),
    ).execute();
    if (!mounted) return;
    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text((result as UseCaseFailure<String>).failure.message)));
      return;
    }
    unawaited(_load());
  }

  Future<void> _deactivateTag(
      Map<String, Object?> tag, AppLocalizations l10n) async {
    final services = AppScope.of(context);
    final result = await SaveTagUseCase(
      services.database,
      SaveTagInput(
        storeId: services.settings!.storeId,
        tagId: tag['id'] as String,
        name: tag['name'] as String,
        deactivate: true,
        today: catalogToday(),
      ),
    ).execute();
    if (!mounted) return;
    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text((result as UseCaseFailure<String>).failure.message)));
      return;
    }
    unawaited(_load());
  }

  // ------------------------------------------------------------- attributes

  Widget _attributesList(OniTokens tokens, AppLocalizations l10n) {
    final categories =
        _categories!.where((c) => (c['is_archived'] as int) == 0).toList();
    final defs = _effectiveDefs ?? const [];
    final ownIds = {
      for (final d in _attributeDefs ?? const []) d['id'] as String
    };
    return ListView(
      padding: const EdgeInsets.all(OniTokens.space16),
      children: [
        DropdownButtonFormField<String>(
          initialValue: _attributeCategoryId,
          decoration: InputDecoration(
            labelText: l10n.productFormCategoryLabel,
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
          onChanged: (value) {
            setState(() => _attributeCategoryId = value);
            if (value != null) _loadAttributes(value);
          },
        ),
        const SizedBox(height: OniTokens.space12),
        FilledButton.icon(
          onPressed: () => _editAttribute(null, l10n),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.primary,
            foregroundColor: tokens.background,
          ),
          icon: const Icon(Icons.add, size: 18),
          label: Text(l10n.attributeAdd),
        ),
        const SizedBox(height: OniTokens.space12),
        for (final def in defs)
          Container(
            margin: const EdgeInsets.only(bottom: OniTokens.space8),
            padding: const EdgeInsets.all(OniTokens.space12),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(OniTokens.radiusControl),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(def['label'] as String,
                            style: TextStyle(
                                color: tokens.textPrimary, fontSize: 14)),
                        const SizedBox(width: 8),
                        Text(
                          ownIds.contains(def['id'])
                              ? l10n.attributeOwn
                              : l10n.attributeInherited,
                          style: TextStyle(
                              color: tokens.textSecondary, fontSize: 11),
                        ),
                      ]),
                      Text(
                        '${attributeTypeLabel(l10n, def['value_type'] as String)}'
                        ' · ${(def['is_required'] as int) == 1 ? l10n.attributeRequired : l10n.attributeOptional}'
                        '${(def['is_archived'] as int) == 1 ? ' · ${l10n.productListArchivedBadge}' : ''}',
                        style: TextStyle(
                            color: tokens.textSecondary, fontSize: 12),
                      ),
                      if (def['value_type'] == 'select')
                        Wrap(
                          spacing: 4,
                          children: [
                            for (final option
                                in _defOptions[def['id']] ?? const [])
                              Chip(
                                label: Text(
                                  '${option['value']}${(option['is_active'] as int) == 0 ? ' (غیرفعال)' : ''}',
                                  style: TextStyle(
                                      color: (option['is_active'] as int) == 0
                                          ? tokens.textSecondary
                                          : tokens.textPrimary,
                                      fontSize: 11),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (ownIds.contains(def['id']))
                  PopupMenuButton<String>(
                    itemBuilder: (menuContext) => [
                      PopupMenuItem(
                          value: 'edit', child: Text(l10n.categoryRename)),
                      PopupMenuItem(
                          value: 'deactivate',
                          child: Text(l10n.categoryDeactivate)),
                    ],
                    onSelected: (value) => _attributeAction(value, def, l10n),
                  )
                else
                  TextButton(
                    onPressed: () => _toggleInherited(def, l10n),
                    child: Text((def['is_hidden'] as int) == 1
                        ? l10n.attributeShowInherited
                        : l10n.attributeHideInherited),
                  ),
              ],
            ),
          ),
        if (defs.isEmpty)
          StateMessageView(
              kind: SharedStateKind.empty, title: l10n.stateEmptyAttributes),
      ],
    );
  }

  String attributeTypeLabel(AppLocalizations l10n, String type) =>
      switch (type) {
        'text' => l10n.attributeTypeText,
        'number' => l10n.attributeTypeNumber,
        'select' => l10n.attributeTypeSelect,
        'date' => l10n.attributeTypeDate,
        _ => type,
      };

  Future<void> _toggleInherited(
      Map<String, Object?> def, AppLocalizations l10n) async {
    final services = AppScope.of(context);
    final result = await HideInheritedAttributeUseCase(
      services.database,
      HideInheritedAttributeInput(
        storeId: services.settings!.storeId,
        categoryId: _attributeCategoryId!,
        definitionId: def['id'] as String,
        hide: (def['is_hidden'] as int) == 0,
      ),
    ).execute();
    if (!mounted) return;
    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text((result as UseCaseFailure<String>).failure.message)));
      return;
    }
    unawaited(_loadAttributes(_attributeCategoryId!));
  }

  Future<void> _attributeAction(
      String action, Map<String, Object?> def, AppLocalizations l10n) async {
    if (action == 'edit') {
      await _editAttribute(def, l10n);
      return;
    }
    final services = AppScope.of(context);
    final result = await SaveAttributeDefinitionUseCase(
      services.database,
      SaveAttributeDefinitionInput(
        storeId: services.settings!.storeId,
        definitionId: def['id'] as String,
        categoryId: def['category_id'] as String,
        key: def['key'] as String,
        label: def['label'] as String,
        valueType: AttributeValueTypeKey.fromKey(def['value_type'] as String),
        selectionMode: def['selection_mode'] as String,
        isRequired: (def['is_required'] as int) == 1,
        deactivate: true,
        today: catalogToday(),
      ),
    ).execute();
    if (!mounted) return;
    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text((result as UseCaseFailure<String>).failure.message)));
      return;
    }
    unawaited(_loadAttributes(_attributeCategoryId!));
  }

  Future<void> _editAttribute(
      Map<String, Object?>? def, AppLocalizations l10n) async {
    final services = AppScope.of(context);
    final keyController =
        TextEditingController(text: def?['key'] as String? ?? '');
    final labelController =
        TextEditingController(text: def?['label'] as String? ?? '');
    var valueType = def != null
        ? AttributeValueTypeKey.fromKey(def['value_type'] as String)
        : AttributeValueType.text;
    var isRequired = def != null && (def['is_required'] as int) == 1;
    final minController =
        TextEditingController(text: def?['number_min']?.toString() ?? '');
    final maxController =
        TextEditingController(text: def?['number_max']?.toString() ?? '');
    final optionsController = TextEditingController(
        text: def == null
            ? ''
            : (_defOptions[def['id'] as String] ?? const [])
                .map((o) => o['value'])
                .join('، '));
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(def == null ? l10n.attributeAdd : l10n.categoryRename),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: keyController,
                  decoration: const InputDecoration(labelText: 'کلید (key)'),
                ),
                TextField(
                  controller: labelController,
                  decoration: const InputDecoration(labelText: 'برچسب'),
                ),
                if (def == null)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final type in AttributeValueType.values)
                        ChoiceChip(
                          label: Text(attributeTypeLabel(l10n, type.key)),
                          selected: valueType == type,
                          onSelected: (_) =>
                              setDialogState(() => valueType = type),
                        ),
                    ],
                  ),
                SwitchListTile(
                  title: Text(l10n.attributeRequired),
                  value: isRequired,
                  onChanged: (value) =>
                      setDialogState(() => isRequired = value),
                ),
                if (valueType == AttributeValueType.number)
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: minController,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'حداقل (اختیاری)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: maxController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'حداکثر (اختیاری)'),
                      ),
                    ),
                  ]),
                if (valueType == AttributeValueType.select)
                  TextField(
                    controller: optionsController,
                    decoration: InputDecoration(
                      labelText: l10n.attributeOptionsLabel,
                      helperText: 'با ویرگول جدا کنید',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.productFormStay),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.productListApplyFilter),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final options = optionsController.text
        .split(RegExp(r'[،,]'))
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty)
        .toList();
    final result = await SaveAttributeDefinitionUseCase(
      services.database,
      SaveAttributeDefinitionInput(
        storeId: services.settings!.storeId,
        definitionId: def?['id'] as String?,
        categoryId: _attributeCategoryId!,
        key: keyController.text.trim(),
        label: labelController.text.trim(),
        valueType: valueType,
        selectionMode: 'single',
        isRequired: isRequired,
        numberMin: int.tryParse(minController.text.trim()),
        numberMax: int.tryParse(maxController.text.trim()),
        options: [
          for (final value in options) AttributeOptionInput(value: value),
        ],
        today: catalogToday(),
      ),
    ).execute();
    if (!mounted) return;
    if (!result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text((result as UseCaseFailure<String>).failure.message)));
      return;
    }
    unawaited(_loadAttributes(_attributeCategoryId!));
  }
}
