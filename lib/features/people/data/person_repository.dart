// People feature data layer: the reference write path (registered person via
// the transactional use-case pattern) and derived person balances.
import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';
import '../../../core/database/db_exception.dart';
import '../../../core/ids/ids.dart';
import '../../../core/usecase/transactional_usecase.dart';

class PersonSummary {
  const PersonSummary({
    required this.id,
    required this.displayName,
    required this.personKind,
    required this.isArchived,
    required this.roles,
  });

  final String id;
  final String displayName;
  final String personKind;
  final bool isArchived;
  final List<String> roles;
}

class PersonRepository {
  PersonRepository(this._db);

  final AppDatabase _db;

  static const String cashCustomerKind = 'cash_customer';

  Future<PersonSummary?> byId(String storeId, String personId) async {
    final row = await _db.queryOne(
      'SELECT id, display_name, person_kind, is_archived FROM persons'
      ' WHERE store_id = ? AND id = ?',
      [storeId, personId],
    );
    if (row == null) return null;
    final roleRows = await _db.query(
      'SELECT role FROM person_roles WHERE store_id = ? AND person_id = ?'
      ' ORDER BY role',
      [storeId, personId],
    );
    return PersonSummary(
      id: row['id'] as String,
      displayName: row['display_name'] as String,
      personKind: row['person_kind'] as String,
      isArchived: (row['is_archived'] as int) == 1,
      roles: [for (final r in roleRows) r['role'] as String],
    );
  }

  Future<PersonSummary?> cashCustomer(String storeId) async {
    final row = await _db.queryOne(
      "SELECT id FROM persons WHERE store_id = ? AND person_kind = 'cash_customer'",
      [storeId],
    );
    if (row == null) return null;
    return byId(storeId, row['id'] as String);
  }

  Future<List<PersonSummary>> all(String storeId) async {
    final rows = await _db.query(
      'SELECT id FROM persons WHERE store_id = ?'
      ' ORDER BY display_name COLLATE NOCASE',
      [storeId],
    );
    return [
      for (final row in rows) (await byId(storeId, row['id'] as String))!,
    ];
  }
}

/// Registers a person with roles in one transaction.
///
/// Master data write: no business_event is created; archival, never delete
/// (skill rule 4). Role values are validated against the schema CHECK.
class CreatePersonUseCase extends TransactionalUseCase<String> {
  CreatePersonUseCase(
    super.db, {
    required this.storeId,
    required this.displayName,
    required this.roles,
    this.companyName,
    this.nationalId,
    this.notes,
  });

  final String storeId;
  final String displayName;
  final List<String> roles;
  final String? companyName;
  final String? nationalId;
  final String? notes;

  static const Set<String> _allowedRoles = {
    'customer',
    'supplier',
    'employee',
    'other',
  };

  @override
  Future<String> action() async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      throw const ConstraintViolationException('person name is empty');
    }
    if (roles.isEmpty) {
      throw const ConstraintViolationException(
          'person needs at least one role');
    }
    for (final role in roles) {
      if (!_allowedRoles.contains(role)) {
        throw ConstraintViolationException('unknown person role: $role');
      }
    }

    final personId = newId();
    final now = DateTime.now().toUtc().microsecondsSinceEpoch;
    await db.exec(
      'INSERT INTO persons (id, store_id, person_kind, display_name,'
      ' company_name, national_id, notes, is_archived, created_at_utc_us,'
      ' updated_at_utc_us) VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?, ?)',
      [
        personId,
        storeId,
        'normal',
        trimmed,
        companyName,
        nationalId,
        notes,
        now,
        now,
      ],
    );
    for (final role in roles) {
      await db.exec(
        'INSERT INTO person_roles (id, store_id, person_id, role,'
        ' created_at_utc_us) VALUES (?, ?, ?, ?, ?)',
        [newId(), storeId, personId, role, now],
      );
    }
    return personId;
  }
}

class PersonBalanceRow {
  const PersonBalanceRow({
    required this.personId,
    required this.debitRial,
    required this.creditRial,
    required this.netBalanceRial,
  });

  final String personId;
  final int debitRial;
  final int creditRial;
  final int netBalanceRial;

  /// Positive = person owes the store (receivable).
  bool get isReceivable => netBalanceRial > 0;
}

/// Derived person balances (v_person_balances).
class PersonBalancesRepository {
  PersonBalancesRepository(this._db);

  final AppDatabase _db;

  Future<List<PersonBalanceRow>> forStore(String storeId) async {
    final rows = await _db.query(
      'SELECT person_id, debit_rial, credit_rial, net_balance_rial'
      ' FROM v_person_balances WHERE store_id = ?',
      [storeId],
    );
    return [
      for (final row in rows)
        PersonBalanceRow(
          personId: row['person_id'] as String,
          debitRial: row['debit_rial'] as int,
          creditRial: row['credit_rial'] as int,
          netBalanceRial: row['net_balance_rial'] as int,
        ),
    ];
  }
}
