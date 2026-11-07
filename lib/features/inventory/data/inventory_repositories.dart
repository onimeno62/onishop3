// Read-only repositories over the derived views (single source of truth for
// balances: never a cached balance column — database/README.md data
// contracts; integration contract item 6).
import '../../../core/database/app_database.dart';
import '../../../core/database/db_access.dart';

class StockOnHandRow {
  const StockOnHandRow({
    required this.storeId,
    required this.productId,
    required this.warehouseId,
    required this.quantityOnHandScaled,
  });

  final String storeId;
  final String productId;
  final String warehouseId;
  final int quantityOnHandScaled;
}

/// Derived quantity on hand per product/warehouse (v_stock_on_hand).
class StockOnHandRepository {
  StockOnHandRepository(this._db);

  final AppDatabase _db;

  Future<List<StockOnHandRow>> forStore(String storeId) async {
    final rows = await _db.query(
      'SELECT store_id, product_id, warehouse_id, quantity_on_hand_scaled'
      ' FROM v_stock_on_hand WHERE store_id = ?'
      ' ORDER BY product_id, warehouse_id',
      [storeId],
    );
    return [
      for (final row in rows)
        StockOnHandRow(
          storeId: row['store_id'] as String,
          productId: row['product_id'] as String,
          warehouseId: row['warehouse_id'] as String,
          quantityOnHandScaled: row['quantity_on_hand_scaled'] as int,
        ),
    ];
  }

  Future<StockOnHandRow?> one(
    String storeId,
    String productId,
    String warehouseId,
  ) async {
    final rows = await _db.query(
      'SELECT quantity_on_hand_scaled FROM v_stock_on_hand'
      ' WHERE store_id = ? AND product_id = ? AND warehouse_id = ?',
      [storeId, productId, warehouseId],
    );
    if (rows.isEmpty) return null;
    return StockOnHandRow(
      storeId: storeId,
      productId: productId,
      warehouseId: warehouseId,
      quantityOnHandScaled: rows.first['quantity_on_hand_scaled'] as int,
    );
  }
}

class ProductCostRow {
  const ProductCostRow({
    required this.storeId,
    required this.productId,
    required this.quantityOnHand,
    required this.inventoryValueRial,
    required this.averageCostNumerator,
    required this.averageCostDenominator,
    required this.algorithmVersion,
  });

  final String storeId;
  final String productId;
  final int quantityOnHand;
  final int inventoryValueRial;
  final int averageCostNumerator;
  final int averageCostDenominator;
  final String algorithmVersion;

  /// Exact average cost as a rational; no floating point.
  int get averageCostRoundedDownRial =>
      denominator == 0 ? 0 : numerator ~/ denominator;

  int get numerator => averageCostNumerator;
  int get denominator => averageCostDenominator;
}

/// Latest WAC snapshot per product (v_product_cost_latest).
class ProductCostRepository {
  ProductCostRepository(this._db);

  final AppDatabase _db;

  Future<ProductCostRow?> latest(String storeId, String productId) async {
    final rows = await _db.query(
      'SELECT * FROM v_product_cost_latest'
      ' WHERE store_id = ? AND product_id = ?',
      [storeId, productId],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return ProductCostRow(
      storeId: storeId,
      productId: productId,
      quantityOnHand: row['quantity_on_hand'] as int,
      inventoryValueRial: row['inventory_value_rial'] as int,
      averageCostNumerator: row['average_cost_numerator'] as int,
      averageCostDenominator: row['average_cost_denominator'] as int,
      algorithmVersion: row['algorithm_version'] as String,
    );
  }
}
