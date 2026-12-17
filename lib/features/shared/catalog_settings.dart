// Catalog/pricing store-setting keys (design §20.3/§20.4, product-pricing.md).
//
// These settings live in the store_settings key-value table. Store-level
// defaults only; the product form carries the approved per-product overrides.
abstract final class CatalogSettingKeys {
  /// Store-wide default sale level: 'sale_1' | 'sale_2' | 'sale_3'.
  static const storeDefaultPriceLevel = 'pricing.store_default_level';

  /// Neutral fallback level labels used until the owner approves the pricing
  /// settings surface (settings §14.5 group is Draft). No fixed system names:
  /// these are fallbacks, not approved names.
  static const level1Name = 'pricing.level_1_name';
  static const level2Name = 'pricing.level_2_name';
  static const level3Name = 'pricing.level_3_name';

  /// Store-level pricing method per level: manual | percent | formula.
  static const methodSale1 = 'pricing.method.sale_1';
  static const methodSale2 = 'pricing.method.sale_2';
  static const methodSale3 = 'pricing.method.sale_3';

  /// Internal product-code generation (product-form §3): prefix + sequence.
  /// The full D-132 pattern-builder UI is gated by settings §14.5 (Draft);
  /// this minimal scheme invents no proposed limits.
  static const productCodePrefix = 'catalog.product_code_prefix';
  static const productCodeSequence = 'catalog.product_code_sequence';

  /// The protected default category (created on first use; never deletable —
  /// migration 0021 guard triggers).
  static const uncategorizedCategoryId = 'catalog.uncategorized_category_id';
}
