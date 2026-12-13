// Optional-module catalog over the approved modules/store_modules schema
// (migration 0001 + seed 0001_optional_modules.sql).
//
// SKILL rule 9: modules can be off — when a module is off, every creation
// path is hidden everywhere; data is kept and returns when the module is
// re-enabled. Stage 1 configurable modules are exactly design §20.4's
// approved list (cheques, installments); stage 2 modules are never shown
// in Stage 1 settings (settings §5).
import '../../core/database/app_database.dart';
import '../../core/database/db_access.dart';
import '../../core/ids/ids.dart' as ids;

/// Stage 1 configurable module keys (design §20.4 / settings §14.7).
/// Stage 2 keys (full_expenses, pricing_formulas, bank_reconciliation) are
/// excluded from the Stage 1 settings surface.
const List<String> stage1ModuleKeys = <String>['cheques', 'installments'];

class ModuleState {
  const ModuleState({
    required this.moduleKey,
    required this.nameFa,
    required this.isEnabled,
  });

  final String moduleKey;
  final String nameFa;
  final bool isEnabled;
}

class ModuleCatalogService {
  ModuleCatalogService(this._db, this.storeId);

  final AppDatabase _db;
  final String storeId;

  /// Stage 1 modules with their store-level enabled state. Modules missing
  /// a store_modules row (bootstrap normally inserts all) read as disabled.
  Future<List<ModuleState>> stage1Modules() async {
    final rows = await _db.query(
      'SELECT m.module_key, m.name_fa,'
      ' COALESCE(sm.is_enabled, 0) AS is_enabled'
      ' FROM modules m'
      ' LEFT JOIN store_modules sm'
      '   ON sm.module_id = m.id AND sm.store_id = ?'
      ' WHERE m.module_key IN (?, ?)'
      ' ORDER BY m.id',
      [storeId, ...stage1ModuleKeys],
    );
    return [
      for (final row in rows)
        ModuleState(
          moduleKey: row['module_key'] as String,
          nameFa: row['name_fa'] as String,
          isEnabled: (row['is_enabled'] as int) == 1,
        ),
    ];
  }

  Future<bool> isEnabled(String moduleKey) async {
    final row = await _db.queryOne(
      'SELECT COALESCE(sm.is_enabled, 0) AS is_enabled'
      ' FROM modules m LEFT JOIN store_modules sm'
      '   ON sm.module_id = m.id AND sm.store_id = ?'
      ' WHERE m.module_key = ?',
      [storeId, moduleKey],
    );
    return row != null && (row['is_enabled'] as int) == 1;
  }

  /// Enables/disables one module inside a transaction (SKILL rule 9
  /// semantics: no data is deleted, no historical document is touched).
  Future<void> setEnabled(String moduleKey, bool enabled) async {
    await _db.runInTransaction(() async {
      final now = DateTime.now().toUtc().microsecondsSinceEpoch;
      await _db.exec(
        'UPDATE store_modules SET is_enabled = ?, version = version + 1,'
        ' updated_at_utc_us = ?'
        ' WHERE store_id = ? AND module_id ='
        '   (SELECT id FROM modules WHERE module_key = ?)',
        [enabled ? 1 : 0, now, storeId, moduleKey],
      );
      final after = await _db.queryOne(
        'SELECT COALESCE(sm.is_enabled, 0) AS is_enabled'
        ' FROM modules m LEFT JOIN store_modules sm'
        '   ON sm.module_id = m.id AND sm.store_id = ?'
        ' WHERE m.module_key = ?',
        [storeId, moduleKey],
      );
      if (after == null ||
          (after['is_enabled'] as int) != (enabled ? 1 : 0)) {
        // Missing store_modules row (bootstrap normally inserts all):
        // insert it so the requested state is durable.
        final module = await _db.queryOne(
          'SELECT id FROM modules WHERE module_key = ?',
          [moduleKey],
        );
        if (module == null) {
          throw StateError('unknown module key: $moduleKey');
        }
        await _db.exec(
          'INSERT INTO store_modules (id, store_id, module_id, is_enabled,'
          ' configuration_json, version, updated_at_utc_us)'
          " VALUES (?, ?, ?, ?, '{}', 1, ?)",
          [
            ids.newId(),
            storeId,
            module['id'] as String,
            enabled ? 1 : 0,
            now,
          ],
        );
      }
    });
  }
}
