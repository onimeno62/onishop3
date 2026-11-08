/// Database-level error taxonomy (fail-closed).
///
/// Every failure maps to one of these types so the application layer can
/// distinguish validation problems (user-retryable) from corruption or
/// version conflicts (must stop the app).
sealed class OniShopDbException implements Exception {
  const OniShopDbException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// A migration failed midway; the database is rolled back and must not open.
class MigrationFailedException extends OniShopDbException {
  const MigrationFailedException(super.message, {this.version, this.cause});
  final int? version;
  final Object? cause;
}

/// The `schema_migrations` history contradicts the bundled migration chain
/// (duplicate, missing, renamed or out-of-sequence version rows). The
/// database is treated as tampered or foreign and must not open.
class HistoryInconsistencyException extends MigrationFailedException {
  const HistoryInconsistencyException(this.issues)
      : super('schema_migrations history is inconsistent with the bundled '
            'migration chain; refusing to continue (fail-closed)');

  final List<String> issues;

  @override
  String toString() => '$runtimeType: ${issues.join('; ')}';
}

/// The database file was written by a newer schema than this app supports.
class DatabaseTooNewException extends OniShopDbException {
  const DatabaseTooNewException(this.databaseVersion, this.supportedVersion)
      : super('database schema v$databaseVersion is newer than supported '
            'v$supportedVersion; refusing to open (fail-closed)');
  final int databaseVersion;
  final int supportedVersion;
}

/// PRAGMA foreign_keys could not be enabled on a connection.
class ForeignKeyPragmaException extends OniShopDbException {
  const ForeignKeyPragmaException()
      : super('PRAGMA foreign_keys=ON failed; refusing to use connection');
}

/// A required connection pragma (WAL, busy_timeout, ...) was not honored.
class ConnectionSetupException extends OniShopDbException {
  const ConnectionSetupException(super.message);
}

/// A constraint or trigger rejected the operation (validation failure).
class ConstraintViolationException extends OniShopDbException {
  const ConstraintViolationException(super.message, {this.sqliteMessage});
  final String? sqliteMessage;
}

/// Same idempotency key was retried with a different payload.
class IdempotencyConflictException extends OniShopDbException {
  const IdempotencyConflictException(this.idempotencyKey)
      : super('idempotency key "$idempotencyKey" was already used with a '
            'different payload');
  final String idempotencyKey;
}

/// A write transaction was rolled back (see [cause]); nothing persisted.
class TransactionRolledBackException extends OniShopDbException {
  const TransactionRolledBackException(super.message, {this.cause});
  final Object? cause;
}

/// Backup file failed validation (integrity/FK/schema version).
class BackupValidationException extends OniShopDbException {
  const BackupValidationException(super.message);
}

/// Restore destination already exists; restore only ever creates new files.
class RestoreDestinationExistsException extends OniShopDbException {
  const RestoreDestinationExistsException(this.path)
      : super('restore destination already exists: $path; live restore '
            'requires a user-confirmed flow and is not implemented yet');
  final String path;
}

/// Bootstrap invariant violated (e.g. store already bootstrapped).
class BootstrapException extends OniShopDbException {
  const BootstrapException(super.message);
}

/// A use case rejected the operation for a domain reason (input validation,
/// policy, preconditions). Nothing was written.
class OperationRejectedException extends OniShopDbException {
  const OperationRejectedException(super.message);
}

/// Post-write verification (foreign_key_check / integrity_check) failed.
class IntegrityCheckFailure extends OniShopDbException {
  const IntegrityCheckFailure(this.issues) : super('integrity check failed');

  final List<String> issues;

  @override
  String toString() => '$runtimeType: ${issues.join('; ')}';
}
