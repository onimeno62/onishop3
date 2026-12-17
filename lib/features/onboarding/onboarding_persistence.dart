// Onboarding state persistence on the global app_metadata table.
//
// Before a store exists (guided setup not finished) store_settings is not
// usable — it carries a stores foreign key — so pre-bootstrap first-run
// progress lives in the global key/value app_metadata table, written on
// every transition. The onboarding progress write is deliberately outside
// financial flows; it never participates in business events.
import 'dart:convert';

import '../../core/database/app_database.dart';
import '../../core/database/db_access.dart';
import 'onboarding_state.dart';

const String kOnboardingMetadataKey = 'onboarding_state_v1';

class OnboardingPersistence {
  OnboardingPersistence(this._db);

  final AppDatabase _db;

  Future<OnboardingState?> load() async {
    final row = await _db.queryOne(
      'SELECT value FROM app_metadata WHERE key = ?',
      [kOnboardingMetadataKey],
    );
    if (row == null) return null;
    try {
      final decoded =
          jsonDecode(row['value'] as String) as Map<String, Object?>;
      return OnboardingState.fromJson(decoded);
    } on FormatException {
      // Corrupt progress never fabricates a store; treat as first run so
      // the user keeps their (still empty) database and can restart setup.
      return null;
    }
  }

  Future<void> save(OnboardingState state) async {
    final encoded = jsonEncode(state.toJson());
    // Single-statement UPSERT: no read-then-write race between overlapping
    // transitions, and the write stays atomic.
    await _db.exec(
      'INSERT INTO app_metadata (key, value, updated_at_utc_us)'
      ' VALUES (?, ?, ?)'
      ' ON CONFLICT(key) DO UPDATE SET'
      ' value = excluded.value, updated_at_utc_us = excluded.updated_at_utc_us',
      [
        kOnboardingMetadataKey,
        encoded,
        DateTime.now().toUtc().microsecondsSinceEpoch,
      ],
    );
  }
}
