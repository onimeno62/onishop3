// Settings persistence over the approved store_settings table
// (database/migrations/0001_core.sql) — the shell's regional display,
// navigation, appearance and assistant preferences.
//
// Contract:
//  - every write is a single-key upsert inside a transaction; the UNIQUE
//    (store_id, setting_key) guard makes re-writes safe and idempotent;
//  - money storage is never touched: the display-unit preference only
//    changes presentation (D-103/D-011, settings §4 rules);
//  - unknown keys fail closed: typed getters return approved defaults and
//    never invent a third option.
import '../../core/database/app_database.dart';
import '../../core/database/db_access.dart';
import '../../core/ids/ids.dart' as ids;

/// Approved setting keys (namespaced, English identifiers).
abstract final class SettingKeys {
  static const currencyUnit = 'display.currency_unit'; // TOMAN | RIAL
  static const digitStyle = 'display.digit_style'; // persian | latin
  static const calendarDisplay = 'display.calendar'; // jalali | gregorian
  static const thousandSeparator = 'display.thousand_separator'; // on | off
  static const threeZeroHelper = 'display.three_zero_helper'; // on | off
  static const themeMode = 'appearance.theme_mode'; // light | dark | system
  static const greetingEnabled = 'home.greeting_enabled'; // 1 | 0
  static const navFourthDestination = 'nav.fourth_destination'; // route id | ''
  static const assistantEnabled = 'assistant.enabled'; // 1 | 0
  static const assistantCategoryLowStock = 'assistant.category.low_stock';
  static const assistantCategoryLowMovement = 'assistant.category.low_movement';
  static const assistantCategoryDueCheque = 'assistant.category.due_cheque';
  static const assistantCategoryIncompleteOps =
      'assistant.category.incomplete_ops';
  static const notificationsEnabled =
      'assistant.notifications_enabled'; // 1 | 0
  static const productStartChoice =
      'onboarding.product_start'; // import | addLater | empty
  static const ownerName = 'store.owner_name';
  static const addressName = 'store.address_name';
  static const storeTypeNote = 'store.store_type_status'; // deferred
}

class SettingsService {
  SettingsService(this._db, this.storeId);

  final AppDatabase _db;
  final String storeId;

  Future<Map<String, String>> readAll() async {
    final rows = await _db.query(
      'SELECT setting_key, value_text FROM store_settings WHERE store_id = ?',
      [storeId],
    );
    return {
      for (final row in rows)
        row['setting_key'] as String: row['value_text'] as String,
    };
  }

  Future<String?> read(String key) async {
    final row = await _db.queryOne(
      'SELECT value_text FROM store_settings'
      ' WHERE store_id = ? AND setting_key = ?',
      [storeId, key],
    );
    return row?['value_text'] as String?;
  }

  /// Idempotent upsert of one setting (store_settings UNIQUE guard).
  Future<void> write(
    String key,
    String value, {
    String valueType = 'text',
  }) async {
    await _db.runInTransaction(() async {
      final now = DateTime.now().toUtc().microsecondsSinceEpoch;
      final existing = await _db.queryOne(
        'SELECT id, version FROM store_settings'
        ' WHERE store_id = ? AND setting_key = ?',
        [storeId, key],
      );
      if (existing == null) {
        await _db.exec(
          'INSERT INTO store_settings (id, store_id, setting_key, value_type,'
          ' value_text, version, updated_at_utc_us) VALUES (?, ?, ?, ?, ?, 1, ?)',
          [ids.newId(), storeId, key, valueType, value, now],
        );
      } else {
        final version = existing['version'] as int;
        await _db.exec(
          'UPDATE store_settings SET value_type = ?, value_text = ?,'
          ' version = ?, updated_at_utc_us = ?'
          ' WHERE store_id = ? AND setting_key = ?',
          [valueType, value, version + 1, now, storeId, key],
        );
      }
    });
  }

  /// Seeds the approved defaults for keys the user never touched.
  /// Idempotent: re-running on a configured store writes nothing.
  Future<void> ensureDefaults() async {
    final existing = await readAll();
    Future<void> seed(String key, String value, {String type = 'text'}) =>
        existing.containsKey(key)
            ? Future.value()
            : write(key, value, valueType: type);
    await seed(SettingKeys.currencyUnit, 'TOMAN');
    await seed(SettingKeys.digitStyle, 'persian');
    await seed(SettingKeys.calendarDisplay, 'jalali');
    await seed(SettingKeys.thousandSeparator, 'on');
    await seed(SettingKeys.threeZeroHelper, 'off');
    await seed(SettingKeys.themeMode, 'system');
    await seed(SettingKeys.greetingEnabled, '1', type: 'boolean');
    await seed(SettingKeys.navFourthDestination, '');
    await seed(SettingKeys.assistantEnabled, '1', type: 'boolean');
    await seed(SettingKeys.assistantCategoryLowStock, '1', type: 'boolean');
    await seed(SettingKeys.assistantCategoryLowMovement, '1', type: 'boolean');
    await seed(SettingKeys.assistantCategoryDueCheque, '1', type: 'boolean');
    await seed(SettingKeys.assistantCategoryIncompleteOps, '1',
        type: 'boolean');
    await seed(SettingKeys.notificationsEnabled, '0', type: 'boolean');
    await seed(SettingKeys.storeTypeNote, 'deferred');
  }

  Future<String> ownerName() async => await read(SettingKeys.ownerName) ?? '';
  Future<String> addressName() async =>
      await read(SettingKeys.addressName) ?? '';
}
