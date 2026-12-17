// Home financial overview data provider (read-only).
//
// Reads the approved DERIVED balance view (v_financial_account_balances,
// migration 0003) through the existing repository pattern — the UI never
// computes balances itself (handoff §4 invariant 5). Cash and bank cards
// read the store's custody accounts of kind cashbox/bank; the two cheque
// cards have no owning read service in this build (cheques module ships
// later) and are reported as no-source, never as zero.
import '../../core/database/app_database.dart';
import '../../core/database/db_access.dart';

enum HomeFinancialSourceKind { cash, bank, receivedCheques, issuedCheques }

class HomeFinancialCardData {
  const HomeFinancialCardData({
    required this.kind,
    required this.hasSource,
    this.balanceRial,
  });

  final HomeFinancialSourceKind kind;

  /// False when no owning account/source exists yet (→ noSource state,
  /// never zero).
  final bool hasSource;
  final int? balanceRial;
}

class HomeFinancialRepository {
  HomeFinancialRepository(this._db, this.storeId);

  final AppDatabase _db;
  final String storeId;

  Future<HomeFinancialCardData> card(HomeFinancialSourceKind kind) async {
    switch (kind) {
      case HomeFinancialSourceKind.cash:
      case HomeFinancialSourceKind.bank:
        final accountKind =
            kind == HomeFinancialSourceKind.cash ? 'cashbox' : 'bank';
        final rows = await _db.query(
          'SELECT COALESCE(SUM(v.balance_rial), 0) AS total'
          ' FROM v_financial_account_balances v'
          ' JOIN financial_accounts a'
          '   ON a.store_id = v.store_id AND a.id = v.financial_account_id'
          ' WHERE a.store_id = ? AND a.account_kind = ? AND a.is_active = 1',
          [storeId, accountKind],
        );
        final accountCount = await _db.scalar(
          'SELECT COUNT(*) FROM financial_accounts'
          ' WHERE store_id = ? AND account_kind = ? AND is_active = 1',
          [storeId, accountKind],
        ) as int;
        // No account configured → no-source state; a configured account
        // with no movements is a VALID zero (distinct presentations).
        if (accountCount == 0) {
          return HomeFinancialCardData(kind: kind, hasSource: false);
        }
        return HomeFinancialCardData(
          kind: kind,
          hasSource: true,
          balanceRial: rows.first['total'] as int,
        );
      case HomeFinancialSourceKind.receivedCheques:
      case HomeFinancialSourceKind.issuedCheques:
        // No cheque read service exists in this build: no source, and no
        // fabricated balance (handoff §4.5; home §5).
        return HomeFinancialCardData(kind: kind, hasSource: false);
    }
  }
}
