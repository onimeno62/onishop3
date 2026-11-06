// Transactional use-case pattern (approved architecture §5.1, §10).
//
// Every state-changing operation goes through a UseCase that commits in ONE
// database transaction; any thrown error rolls back everything (documents,
// stock, ledger, journal, audit move together or not at all).
import '../database/app_database.dart';
import '../database/db_exception.dart';

/// Outcome of a use-case execution.
sealed class UseCaseResult<T> {
  const UseCaseResult();

  T get valueOrThrow => switch (this) {
        UseCaseSuccess(:final value) => value,
        UseCaseFailure(:final failure) => throw failure,
      };

  bool get isSuccess => this is UseCaseSuccess<T>;
}

class UseCaseSuccess<T> extends UseCaseResult<T> {
  const UseCaseSuccess(this.value);
  final T value;
}

class UseCaseFailure<T> extends UseCaseResult<T> {
  const UseCaseFailure(this.failure);
  final OnishopDbException failure;
}

/// Base class for write use cases.
///
/// Subclasses implement [action]; everything inside runs in one transaction.
/// Domain validation happens BEFORE any write where possible; guard triggers
/// remain the second line of defense inside the transaction.
abstract class TransactionalUseCase<T> {
  TransactionalUseCase(this.db);

  /// The database the use case writes to; visible to subclasses only
  /// conceptually — keep writes inside [action].
  final AppDatabase db;

  /// Executes and returns a typed result instead of throwing for expected
  /// domain failures ([OnishopDbException]); unexpected errors propagate.
  Future<UseCaseResult<T>> execute() async {
    try {
      final value = await db.runInTransaction(action);
      return UseCaseSuccess<T>(value);
    } on OnishopDbException catch (error) {
      return UseCaseFailure<T>(error);
    }
  }

  Future<T> action();
}
