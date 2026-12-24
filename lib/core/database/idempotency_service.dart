// Idempotency contract for finalized operations (database/README.md).
//
// Every finalized business event carries a stable idempotency key and a
// payload hash. Retrying the SAME command returns the original event id;
// reusing a key with a DIFFERENT payload is a conflict, never a silent
// duplicate. business_events has UNIQUE(store_id, idempotency_key).
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../date_time/persian_date.dart';
import '../ids/ids.dart';
import 'app_database.dart';
import 'db_access.dart';
import 'db_exception.dart';

class IdempotencyService {
  IdempotencyService(this._db);

  final AppDatabase _db;

  /// Canonical payload hash: sha256 of compact JSON with sorted keys.
  static String payloadHash(Map<String, Object?> payload) {
    final canonical = jsonEncode(_sort(payload));
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  static Object? _sort(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((k) => k.toString()).toList()..sort();
      return {
        for (final k in keys) k: _sort(value[k]),
      };
    }
    if (value is List) return [for (final v in value) _sort(v)];
    return value;
  }

  /// Records a finalized event; returns (eventId, alreadyRecorded).
  ///
  /// Must be called inside the use-case transaction that applies the event's
  /// effects, so a duplicate attempt either sees the committed original or
  /// shares the current transaction's atomic outcome.
  ///
  /// [reversesEventId] links a correction/reversal to the original event
  /// (D-115; migration 0005's partial unique index allows exactly one
  /// reversal per event).
  Future<(String, bool)> recordEvent({
    required String storeId,
    required String eventType,
    required String idempotencyKey,
    required Map<String, Object?> payload,
    required PersianDate effectiveDate,
    String? documentId,
    String? actorId,
    String? algorithmVersion,
    String? reversesEventId,
  }) async {
    final hash = payloadHash(payload);
    final existing = await _db.queryOne(
      'SELECT id, payload_hash FROM business_events'
      ' WHERE store_id = ? AND idempotency_key = ?',
      [storeId, idempotencyKey],
    );
    if (existing != null) {
      if (existing['payload_hash'] != hash) {
        throw IdempotencyConflictException(idempotencyKey);
      }
      return (existing['id'] as String, true);
    }

    final eventId = newId();
    await _db.exec(
      'INSERT INTO business_events (id, store_id, document_id, event_type,'
      ' idempotency_key, payload_hash, effective_jy, effective_jm,'
      ' effective_jd, algorithm_version, recorded_at_utc_us, actor_id,'
      ' reverses_event_id)'
      ' VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        eventId,
        storeId,
        documentId,
        eventType,
        idempotencyKey,
        hash,
        effectiveDate.year,
        effectiveDate.month,
        effectiveDate.day,
        algorithmVersion,
        _nowEpochMicros(),
        actorId,
        reversesEventId,
      ],
    );
    return (eventId, false);
  }

  /// Looks up an event by key without inserting (read-only checks).
  Future<String?> findEventId(String storeId, String idempotencyKey) async {
    final row = await _db.queryOne(
      'SELECT id FROM business_events WHERE store_id = ? AND idempotency_key = ?',
      [storeId, idempotencyKey],
    );
    return row?['id'] as String?;
  }
}

int _nowEpochMicros() => DateTime.now().toUtc().microsecondsSinceEpoch;
