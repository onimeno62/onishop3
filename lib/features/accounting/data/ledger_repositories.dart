// Accounting and payments read repositories over derived views.
import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';

class FinancialAccountBalanceRow {
  const FinancialAccountBalanceRow({
    required this.financialAccountId,
    required this.balanceRial,
  });

  final String financialAccountId;
  final int balanceRial;
}

/// Derived custody-account balances (v_financial_account_balances).
///
/// Financial custody accounts are distinct from general-ledger accounts.
class FinancialAccountBalancesRepository {
  FinancialAccountBalancesRepository(this._db);

  final AppDatabase _db;

  Future<List<FinancialAccountBalanceRow>> forStore(String storeId) async {
    final rows = await _db.query(
      'SELECT financial_account_id, balance_rial'
      ' FROM v_financial_account_balances WHERE store_id = ?',
      [storeId],
    );
    return [
      for (final row in rows)
        FinancialAccountBalanceRow(
          financialAccountId: row['financial_account_id'] as String,
          balanceRial: row['balance_rial'] as int,
        ),
    ];
  }
}

class ObligationBalanceRow {
  const ObligationBalanceRow({
    required this.obligationId,
    required this.personId,
    required this.originalAmountRial,
    required this.allocatedRial,
    required this.remainingRial,
  });

  final String obligationId;
  final String personId;
  final int originalAmountRial;
  final int allocatedRial;
  final int remainingRial;
}

/// Derived obligation balances: only confirmed payments allocate
/// (v_obligation_balances).
class ObligationBalancesRepository {
  ObligationBalancesRepository(this._db);

  final AppDatabase _db;

  Future<List<ObligationBalanceRow>> forStore(String storeId) async {
    final rows = await _db.query(
      'SELECT obligation_id, person_id, original_amount_rial,'
      ' allocated_rial, remaining_rial'
      ' FROM v_obligation_balances WHERE store_id = ?'
      ' ORDER BY obligation_id',
      [storeId],
    );
    return [
      for (final row in rows)
        ObligationBalanceRow(
          obligationId: row['obligation_id'] as String,
          personId: row['person_id'] as String,
          originalAmountRial: row['original_amount_rial'] as int,
          allocatedRial: row['allocated_rial'] as int,
          remainingRial: row['remaining_rial'] as int,
        ),
    ];
  }
}

class CardSettlementStatusRow {
  const CardSettlementStatusRow({
    required this.settlementEventId,
    required this.grossAmountRial,
    required this.feeAmountRial,
    required this.netAmountRial,
    required this.postingStatus,
    this.confirmedAtUtcUs,
  });

  final String settlementEventId;
  final int grossAmountRial;
  final int feeAmountRial;
  final int netAmountRial;

  /// 'pending' until the final immutable posting confirmation row exists
  /// (migration 0020 / D-124).
  final String postingStatus;
  final int? confirmedAtUtcUs;
}

/// Card settlement posting status (v_card_settlement_posting_status).
class CardSettlementStatusRepository {
  CardSettlementStatusRepository(this._db);

  final AppDatabase _db;

  Future<List<CardSettlementStatusRow>> forStore(String storeId) async {
    final rows = await _db.query(
      'SELECT settlement_event_id, gross_amount_rial, fee_amount_rial,'
      ' net_amount_rial, posting_status, confirmed_at_utc_us'
      ' FROM v_card_settlement_posting_status WHERE store_id = ?',
      [storeId],
    );
    return [
      for (final row in rows)
        CardSettlementStatusRow(
          settlementEventId: row['settlement_event_id'] as String,
          grossAmountRial: row['gross_amount_rial'] as int,
          feeAmountRial: row['fee_amount_rial'] as int,
          netAmountRial: row['net_amount_rial'] as int,
          postingStatus: row['posting_status'] as String,
          confirmedAtUtcUs: row['confirmed_at_utc_us'] as int?,
        ),
    ];
  }
}
