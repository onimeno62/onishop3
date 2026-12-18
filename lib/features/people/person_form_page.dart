// Person form — create and profile edit (product design §14, D-165 opening
// balance at creation, D-156 group assignment, one-time Android contact
// import from the approved picker flow).
//
// The opening-balance section exists ONLY on the create path: D-165 makes it
// a one-time financial event captured at person creation (or later through
// the account page's one-time action on an inactive role account), never an
// ordinary editable profile field. Zero amounts post nothing. Editing an
// existing person never exposes the opening balance.
import 'package:flutter/material.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';
import 'package:flutter_native_contact_picker/model/contact.dart';

import '../../app/app_scope.dart';
import '../../core/database/db_access.dart';
import '../../core/database/db_exception.dart';
import '../../core/usecase/transactional_usecase.dart';
import '../../app/theme/oni_tokens.dart';
import '../shared/state_views.dart';
import '../../core/date_time/persian_date.dart';
import 'data/opening_balance_usecases.dart';
import 'data/people_repositories.dart';
import 'data/person_repository.dart';

class PersonFormPage extends StatefulWidget {
  const PersonFormPage({super.key, this.personId});

  /// null = create; non-null = profile edit (no opening-balance section).
  final String? personId;

  @override
  State<PersonFormPage> createState() => _PersonFormPageState();
}

class _ContactRow {
  _ContactRow({
    required this.type,
    required this.controller,
    this.isPrimary = false,
  });
  String type;
  final TextEditingController controller;
  bool isPrimary;
}

class _PersonFormPageState extends State<PersonFormPage> {
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _notesController = TextEditingController();
  final _creditLimitController = TextEditingController();
  final _openingCustomerController = TextEditingController();
  final _openingSupplierController = TextEditingController();
  final _openingSourceController = TextEditingController();

  final Set<String> _roles = {'customer'};
  final List<_ContactRow> _contactRows = [];
  String? _defaultPriceKind;
  String? _customerGroupId;
  List<CustomerGroupRow> _groups = const [];
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  bool _isCreate = true;
  bool _isArchived = false;

  @override
  void initState() {
    super.initState();
    _isCreate = widget.personId == null;
    if (_isCreate) {
      _contactRows.add(
          _ContactRow(type: 'mobile', controller: TextEditingController()));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _nationalIdController.dispose();
    _notesController.dispose();
    _creditLimitController.dispose();
    _openingCustomerController.dispose();
    _openingSupplierController.dispose();
    _openingSourceController.dispose();
    for (final row in _contactRows) {
      row.controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final db = AppScope.of(context).database;
    try {
      final groups = await CustomerGroupRepository(db)
          .list(AppScope.of(context).settings!.storeId);
      if (!_isCreate) {
        final person = await PersonRepository(db)
            .byId(AppScope.of(context).settings!.storeId, widget.personId!);
        if (person == null) {
          throw StateError('person not found');
        }
        _nameController.text = person.displayName;
        _roles
          ..clear()
          ..addAll(person.roles);
        _isArchived = person.isArchived;
        final detail = await db.queryOne(
          'SELECT company_name, national_id, notes, credit_limit_rial,'
          ' default_sale_price_kind, customer_group_id FROM persons'
          ' WHERE store_id = ? AND id = ?',
          [AppScope.of(context).settings!.storeId, widget.personId!],
        );
        _companyController.text = (detail?['company_name'] as String?) ?? '';
        _nationalIdController.text = (detail?['national_id'] as String?) ?? '';
        _notesController.text = (detail?['notes'] as String?) ?? '';
        final credit = detail?['credit_limit_rial'] as int?;
        _creditLimitController.text = credit == null ? '' : '$credit';
        _defaultPriceKind = detail?['default_sale_price_kind'] as String?;
        _customerGroupId = detail?['customer_group_id'] as String?;
        final contacts = await db.query(
          'SELECT contact_type, contact_value, is_primary FROM person_contacts'
          ' WHERE store_id = ? AND person_id = ? ORDER BY created_at_utc_us',
          [AppScope.of(context).settings!.storeId, widget.personId!],
        );
        _contactRows.clear();
        for (final c in contacts) {
          _contactRows.add(_ContactRow(
            type: c['contact_type'] as String,
            controller:
                TextEditingController(text: c['contact_value'] as String),
            isPrimary: (c['is_primary'] as int) == 1,
          ));
        }
      }
      if (!mounted) return;
      setState(() {
        _groups = groups;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = '$error';
        _loading = false;
      });
    }
  }

  /// The approved one-time Android contact import: the picker opens only on
  /// this explicit tap, permission is requested here, and only the selected
  /// contacts are read (product design §14; security reference).
  Future<void> _importFromContacts() async {
    try {
      // Only the explicitly selected contacts are read (product design §14);
      // the picker handles its own Android permission prompt.
      final selected = await FlutterNativeContactPicker().selectContacts();
      if (!mounted) return;
      for (final contact in selected ?? const <Contact>[]) {
        final name = contact.fullName;
        if (name != null && name.isNotEmpty && _nameController.text.isEmpty) {
          _nameController.text = name;
        }
        for (final phone in contact.phoneNumbers ?? const <String>[]) {
          _contactRows.add(_ContactRow(
            type: 'mobile',
            controller: TextEditingController(text: phone),
          ));
        }
      }
      setState(() {});
      final count = selected?.length ?? 0;
      if (count > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$count مخاطب انتخابی وارد فرم شد')));
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'ورود از دفترچه تلفن در دسترس نیست؛ ثبت دستی کار می‌کند ($error)')));
    }
  }

  int? _parseCreditLimit() {
    final text =
        _creditLimitController.text.replaceAll(RegExp(r'[\s,٬]'), '').trim();
    if (text.isEmpty) return null;
    return int.tryParse(text);
  }

  int? _parseOpeningAmount(TextEditingController controller) {
    final text = controller.text.replaceAll(RegExp(r'[\s,٬]'), '').trim();
    if (text.isEmpty) return null;
    return int.tryParse(text);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final services = AppScope.of(context);
      final storeId = services.settings!.storeId;
      final db = services.database;
      final contacts = [
        for (final row in _contactRows)
          if (row.controller.text.trim().isNotEmpty)
            PersonContactInput(
              contactType: row.type,
              contactValue: row.controller.text.trim(),
              isPrimary: row.isPrimary,
            ),
      ];
      if (_isCreate) {
        // D-165: at most one opening amount per role; zero posts nothing.
        final customerAmount = _parseOpeningAmount(_openingCustomerController);
        final supplierAmount = _parseOpeningAmount(_openingSupplierController);
        if (customerAmount != null && customerAmount < 0) {
          throw const OperationRejectedException(
              'مانده افتتاحیه دریافتنی نمی‌تواند منفی باشد');
        }
        if (supplierAmount != null && supplierAmount < 0) {
          throw const OperationRejectedException(
              'مانده افتتاحیه پرداختنی نمی‌تواند منفی باشد');
        }
        final result = await SavePersonUseCase(db,
            input: SavePersonInput(
              storeId: storeId,
              displayName: _nameController.text,
              roles: _roles.toList(),
              today: PersianDate.fromDateTime(DateTime.now().toUtc()),
              companyName: _companyController.text.trim().isEmpty
                  ? null
                  : _companyController.text.trim(),
              nationalId: _nationalIdController.text.trim().isEmpty
                  ? null
                  : _nationalIdController.text.trim(),
              notes: _notesController.text.trim().isEmpty
                  ? null
                  : _notesController.text.trim(),
              contacts: contacts,
              creditLimitRial: _parseCreditLimit(),
              defaultSalePriceKind: _defaultPriceKind,
              customerGroupId:
                  _roles.contains('customer') ? _customerGroupId : null,
              actorId: 'owner',
            )).execute();
        if (!result.isSuccess) {
          throw (result as UseCaseFailure<SavePersonResult>).failure;
        }
        final created = (result as UseCaseSuccess<SavePersonResult>).value;
        final postings = <(String, int)>[
          if (customerAmount != null && customerAmount > 0)
            ('customer', customerAmount),
          if (supplierAmount != null && supplierAmount > 0)
            ('supplier', supplierAmount),
        ];
        for (final (role, amount) in postings) {
          final posting = await PostOpeningBalanceUseCase(db,
              input: PostOpeningBalanceInput(
                storeId: storeId,
                personId: created.personId,
                role: role,
                amountRial: amount,
                effectiveDate: PersianDate.fromDateTime(DateTime.now().toUtc()),
                sourceReference: _openingSourceController.text.trim(),
                actorId: 'owner',
                idempotencyKey:
                    'person-create-opening:${created.personId}:$role',
              )).execute();
          if (!posting.isSuccess) {
            throw (posting as UseCaseFailure<OpeningBalanceResult>).failure;
          }
        }
        if (!mounted) return;
        if (created.duplicatePhoneWarnings.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                  'هشدار: شماره‌های تکراری نزد اشخاص دیگر: ${created.duplicatePhoneWarnings.join('، ')}')));
        }
      } else {
        final result = await UpdatePersonUseCase(db,
            input: UpdatePersonInput(
              storeId: storeId,
              personId: widget.personId!,
              displayName: _nameController.text,
              roles: _roles.toList(),
              companyName: _companyController.text.trim().isEmpty
                  ? null
                  : _companyController.text.trim(),
              nationalId: _nationalIdController.text.trim().isEmpty
                  ? null
                  : _nationalIdController.text.trim(),
              notes: _notesController.text.trim().isEmpty
                  ? null
                  : _notesController.text.trim(),
              contacts: contacts,
              creditLimitRial: _parseCreditLimit(),
              defaultSalePriceKind: _defaultPriceKind,
              customerGroupId:
                  _roles.contains('customer') ? _customerGroupId : null,
              actorId: 'owner',
            )).execute();
        if (!result.isSuccess) {
          throw (result as UseCaseFailure<String>).failure;
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('ثبت انجام نشد: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.oniTokens;
    if (_loading) {
      return Scaffold(
        backgroundColor: tokens.background,
        appBar: AppBar(title: Text(_isCreate ? 'شخص جدید' : 'ویرایش شخص')),
        body: const StateMessageView(
            kind: SharedStateKind.loading, title: 'در حال بارگذاری…'),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        backgroundColor: tokens.background,
        appBar: AppBar(title: Text(_isCreate ? 'شخص جدید' : 'ویرایش شخص')),
        body: StateMessageView(
            kind: SharedStateKind.error,
            title: 'بارگذاری شخص ناموفق بود',
            explanation: _loadError),
      );
    }
    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(title: Text(_isCreate ? 'شخص جدید' : 'ویرایش شخص')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(OniTokens.space16),
          child: FilledButton(
            key: const Key('person-save'),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('ذخیره'),
          ),
        ),
      ),
      body: _isCreate
          ? ListView(
              padding: const EdgeInsets.all(OniTokens.space16),
              children: _formSections(tokens, createMode: true),
            )
          : ListView(
              padding: const EdgeInsets.all(OniTokens.space16),
              children: [
                if (_isArchived)
                  Padding(
                    padding: const EdgeInsets.only(bottom: OniTokens.space8),
                    child: Text(
                        'این شخص آرشیو شده است؛ سوابق آن قابل مشاهده است',
                        style: TextStyle(
                            color: tokens.textSecondary, fontSize: 12)),
                  ),
                ..._formSections(tokens, createMode: false),
                const SizedBox(height: OniTokens.space8),
                OutlinedButton(
                  key: const Key('person-archive-toggle'),
                  onPressed: _saving
                      ? null
                      : () async {
                          final db = AppScope.of(context).database;
                          final result = await ArchivePersonUseCase(db,
                              input: ArchivePersonInput(
                                storeId: AppScope.of(context).settings!.storeId,
                                personId: widget.personId!,
                                archive: !_isArchived,
                                actorId: 'owner',
                              )).execute();
                          if (!mounted) return;
                          if (result.isSuccess) {
                            Navigator.of(context).pop();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(
                                    'بایگانی انجام نشد: ${(result as UseCaseFailure<String>).failure.message}')));
                          }
                        },
                  child: Text(_isArchived ? 'خروج از آرشیو' : 'بایگانی شخص'),
                ),
              ],
            ),
    );
  }

  List<Widget> _formSections(OniTokens tokens, {required bool createMode}) {
    return [
      _card(tokens, 'نام', [
        TextField(
          key: const Key('person-name'),
          controller: _nameController,
          decoration: const InputDecoration(
              labelText: 'نام (اجباری)', border: OutlineInputBorder()),
        ),
        if (_isCreate && !createMode) const SizedBox.shrink(),
        const SizedBox(height: OniTokens.space8),
        OutlinedButton.icon(
          key: const Key('person-import-contacts'),
          icon: const Icon(Icons.import_contacts_outlined),
          label: const Text('از دفترچه تلفن'),
          onPressed: _importFromContacts,
        ),
      ]),
      _card(tokens, 'نقش‌ها', [
        Wrap(
          spacing: OniTokens.space8,
          children: [
            for (final role in const [
              'customer',
              'supplier',
              'employee',
              'other'
            ])
              FilterChip(
                key: Key('person-role-$role'),
                label: Text(_roleLabel(role)),
                selected: _roles.contains(role),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _roles.add(role);
                    } else {
                      _roles.remove(role);
                    }
                  });
                },
              ),
          ],
        ),
      ]),
      _card(tokens, 'اطلاعات تماس', [
        for (var i = 0; i < _contactRows.length; i++) _contactField(tokens, i),
        TextButton.icon(
          key: const Key('person-add-contact'),
          icon: const Icon(Icons.add),
          label: const Text('افزودن شماره/تماس'),
          onPressed: () {
            setState(() {
              _contactRows.add(_ContactRow(
                  type: 'phone', controller: TextEditingController()));
            });
          },
        ),
      ]),
      _card(tokens, 'مشخصات', [
        TextField(
          controller: _companyController,
          decoration: const InputDecoration(
              labelText: 'نام شرکت/فروشگاه (اختیاری)',
              border: OutlineInputBorder()),
        ),
        const SizedBox(height: OniTokens.space8),
        TextField(
          controller: _nationalIdController,
          decoration: const InputDecoration(
              labelText: 'شناسه ملی (اختیاری)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: OniTokens.space8),
        TextField(
          controller: _creditLimitController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
              labelText: 'سقف اعتبار (ریال؛ اختیاری)',
              border: OutlineInputBorder()),
        ),
        const SizedBox(height: OniTokens.space8),
        DropdownButtonFormField<String>(
          initialValue: _defaultPriceKind,
          decoration: const InputDecoration(
              labelText: 'قیمت پیش‌فرض فروش', border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(value: 'sale_1', child: Text('سطح ۱')),
            DropdownMenuItem(value: 'sale_2', child: Text('سطح ۲')),
            DropdownMenuItem(value: 'sale_3', child: Text('سطح ۳')),
          ],
          onChanged: (value) => setState(() => _defaultPriceKind = value),
        ),
        if (_roles.contains('customer')) ...[
          const SizedBox(height: OniTokens.space8),
          DropdownButtonFormField<String>(
            key: const Key('person-group'),
            initialValue: _customerGroupId,
            decoration: const InputDecoration(
                labelText: 'گروه مشتری (D-156)', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem(value: null, child: Text('بدون گروه')),
              for (final group in _groups)
                if (!group.isArchived)
                  DropdownMenuItem(value: group.id, child: Text(group.name)),
            ],
            onChanged: (value) => setState(() => _customerGroupId = value),
          ),
        ],
        const SizedBox(height: OniTokens.space8),
        TextField(
          controller: _notesController,
          maxLines: 2,
          decoration: const InputDecoration(
              labelText: 'یادداشت', border: OutlineInputBorder()),
        ),
      ]),
      if (createMode)
        _card(
            tokens,
            'مانده افتتاحیه (D-165) — یک‌باره',
            [
              Text(
                'مبلغ صفر هیچ ثبت مالی ایجاد نمی‌کند؛ ثبت پس از ایجاد شخص '
                'فقط تا نخستین تراکنش نقش و بدون فعالیت مالی ممکن است.',
                style: TextStyle(color: tokens.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: OniTokens.space8),
              TextField(
                key: const Key('person-opening-customer'),
                controller: _openingCustomerController,
                keyboardType: TextInputType.number,
                enabled: _roles.contains('customer'),
                decoration: const InputDecoration(
                    labelText: 'افتتاحیه دریافتنی مشتری (ریال)',
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: OniTokens.space8),
              TextField(
                key: const Key('person-opening-supplier'),
                controller: _openingSupplierController,
                keyboardType: TextInputType.number,
                enabled: _roles.contains('supplier'),
                decoration: const InputDecoration(
                    labelText: 'افتتاحیه پرداختنی تأمین‌کننده (ریال)',
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: OniTokens.space8),
              TextField(
                controller: _openingSourceController,
                decoration: const InputDecoration(
                    labelText: 'مرجع/منبع ثبت (اختیاری)',
                    border: OutlineInputBorder()),
              ),
            ],
            key: 'person-opening-section'),
    ];
  }

  Widget _contactField(OniTokens tokens, int index) {
    final row = _contactRows[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: OniTokens.space8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: row.controller,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: row.type == 'address' ? 'آدرس' : 'شماره تماس',
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: OniTokens.space8),
          DropdownButton<String>(
            value: row.type,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'mobile', child: Text('موبایل')),
              DropdownMenuItem(value: 'phone', child: Text('تلفن')),
              DropdownMenuItem(value: 'address', child: Text('آدرس')),
              DropdownMenuItem(value: 'email', child: Text('ایمیل')),
            ],
            onChanged: (value) {
              setState(() => row.type = value ?? 'phone');
            },
          ),
          IconButton(
            tooltip: 'حذف',
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: () {
              setState(() => _contactRows.removeAt(index));
            },
          ),
        ],
      ),
    );
  }

  String _roleLabel(String role) => switch (role) {
        'customer' => 'مشتری',
        'supplier' => 'تأمین‌کننده',
        'employee' => 'کارمند',
        _ => 'سایر',
      };

  Widget _card(OniTokens tokens, String title, List<Widget> children,
      {String? key}) {
    return Container(
      key: key == null ? null : Key(key),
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
}
