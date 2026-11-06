/// Database-level error taxonomy (fail-closed).
///
/// Every failure maps to one of these types so the application layer can
/// distinguish validation problems (user-retryable) from corruption or
/// version conflicts (must stop the app).
sealed class OnishopDbException implements Exception {
  const OnishopDbException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// A migration failed midway; the database is rolled back and must not open.
class MigrationFailedException extends OnishopDbException {
  const MigrationFailedException(super.message, {this.version, this.cause});
  final int? version;
  final Object? cause;
}

/// The database file was written by a newer schema than this app supports.
class DatabaseTooNewException extends OnishopDbException {
  const DatabaseTooNewException(this.databaseVersion, this.supportedVersion)
      : super('database schema v$databaseVersion is newer than supported '
            'v$supportedVersion; refusing to open (fail-closed)');
  final int databaseVersion;
  final int supportedVersion;
}

/// PRAGMA foreign_keys could not be enabled on a connection.
class ForeignKeyPragmaException extends OnishopDbException {
  const ForeignKeyPragmaException()
      : super('PRAGMA foreign_keys=ON failed; refusing to use connection');
}

/// A required connection pragma (WAL, busy_timeout, ...) was not honored.
class ConnectionSetupException extends OnishopDbException {
  const ConnectionSetupException(super.message);
}

/// A constraint or trigger rejected the operation (validation failure).
class ConstraintViolationException extends OnishopDbException {
  const ConstraintViolationException(super.message, {this.sqliteMessage});
  final String? sqliteMessage;
}

/// Same idempotency key was retried with a different payload.
class IdempotencyConflictException extends OnishopDbException {
  const IdempotencyConflictException(this.idempotencyKey)
      : super('idempotency key "$idempotencyKey" was already used with a '
            'different payload');
  final String idempotencyKey;
}

/// A write transaction was rolled back (see [cause]); nothing persisted.
class TransactionRolledBackException extends OnishopDbException {
  const TransactionRolledBackException(super.message, {this.cause});
  final Object? cause;
}

/// Backup file failed validation (integrity/FK/schema version).
class BackupValidationException extends OnishopDbException {
  const BackupValidationException(super.message);
}

/// Restore destination already exists; restore only ever creates new files.
class RestoreDestinationExistsException extends OnishopDbException {
  const RestoreDestinationExistsException(this.path)
      : super('restore destination already exists: $path; live restore '
            'requires a user-confirmed flow and is not implemented yet');
  final String path;
}

/// Bootstrap invariant violated (e.g. store already bootstrapped).
class BootstrapException extends OnishopDbException {
  const BootstrapException(super.message);
}

/// A use case rejected the operation for a domain reason (input validation,
/// policy, preconditions). Nothing was written.
class OperationRejectedException extends OnishopDbException {
  const OperationRejectedException(super.message);
}

/// Post-write verification (foreign_key_check / integrity_check) failed.
class IntegrityCheckFailure extends OnishopDbException {
  const IntegrityCheckFailure(this.issues) : super('integrity check failed');

  final List<String> issues;

  @override
  String toString() =>
      '$runtimeType: ${issues.join('; ')}';
}
