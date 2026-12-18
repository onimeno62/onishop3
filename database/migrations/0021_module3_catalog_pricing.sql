-- Migration 0021: Module 3 — products, categories, attributes, variants and pricing.
--
-- Adds the approved Stage 1 Module 3 catalog/pricing schema on top of 0001–0020:
--   customer groups (D-156), tags, category attribute definitions/options/values
--   with typed validation support (D-164) and legacy retention (D-163),
--   optional sellable variants (axes/values/options/prices/barcodes),
--   per-product pricing-method overrides, quantity/customer-group pricing rules
--   with same-condition duplicate rejection (D-157), temporary prices with
--   snapshot restoration (D-158/D-159), an append-only product price history,
--   product default-price-level override and minimum-sale-price threshold.
--
-- Conventions unchanged: UUID text ids, store_id ownership with composite
-- foreign keys, integer Rial money, integer-scaled quantities, Jalali date
-- triples, UTC epoch-microsecond timestamps, append-only price/attribute history,
-- nothing with history is hard-deleted.

-- 1. Customer groups (D-156): store-defined; a person holds exactly one
--    effective group at a time (single nullable column on persons below).
CREATE TABLE customer_groups (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  name TEXT NOT NULL CHECK(length(trim(name)) > 0),
  is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
  UNIQUE(store_id, id),
  UNIQUE(store_id, name),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);

-- One effective customer group per person (D-156). Nullable: unassigned is
-- valid. A single-column FK is possible here only via ALTER TABLE; store
-- ownership is enforced by trg_customer_group_store below.
ALTER TABLE persons ADD COLUMN customer_group_id TEXT REFERENCES customer_groups(id);
CREATE TRIGGER trg_customer_group_store
BEFORE INSERT ON persons WHEN NEW.customer_group_id IS NOT NULL BEGIN
  SELECT RAISE(ABORT, 'customer group belongs to another store')
  WHERE NOT EXISTS (
    SELECT 1 FROM customer_groups g
    WHERE g.id = NEW.customer_group_id AND g.store_id = NEW.store_id
  );
END;
CREATE TRIGGER trg_customer_group_store_update
BEFORE UPDATE OF customer_group_id ON persons WHEN NEW.customer_group_id IS NOT NULL BEGIN
  SELECT RAISE(ABORT, 'customer group belongs to another store')
  WHERE NOT EXISTS (
    SELECT 1 FROM customer_groups g
    WHERE g.id = NEW.customer_group_id AND g.store_id = NEW.store_id
  );
END;

-- 2. Tags: cross-cutting groupings, independent from the category tree.
CREATE TABLE tags (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  name TEXT NOT NULL CHECK(length(trim(name)) > 0),
  is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
  UNIQUE(store_id, id),
  UNIQUE(store_id, name),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);

CREATE TABLE product_tag_links (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  tag_id TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id, id),
  UNIQUE(store_id, product_id, tag_id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, product_id) REFERENCES products(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, tag_id) REFERENCES tags(store_id, id) ON DELETE RESTRICT
);
CREATE INDEX ix_product_tag_links_tag ON product_tag_links(store_id, tag_id);

-- 3. Category attributes (D-163/D-164). Definitions are owned by the category
--    that declares them; subcategories inherit through ancestor traversal and
--    may hide an inherited definition via category_attribute_overrides.
CREATE TABLE attribute_definitions (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  category_id TEXT NOT NULL,
  key TEXT NOT NULL CHECK(length(trim(key)) > 0),
  label TEXT NOT NULL CHECK(length(trim(label)) > 0),
  value_type TEXT NOT NULL CHECK(value_type IN ('text','number','select','date')),
  selection_mode TEXT NOT NULL DEFAULT 'single' CHECK(selection_mode IN ('single','multi')),
  is_required INTEGER NOT NULL DEFAULT 0 CHECK(is_required IN (0,1)),
  number_min INTEGER CHECK(number_min IS NULL OR (typeof(number_min)='integer' AND number_min <= number_max)),
  number_max INTEGER CHECK(number_max IS NULL OR typeof(number_max)='integer'),
  sort_order INTEGER NOT NULL DEFAULT 0 CHECK(typeof(sort_order)='integer'),
  is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
  UNIQUE(store_id, id),
  UNIQUE(store_id, category_id, key),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, category_id) REFERENCES categories(store_id, id) ON DELETE RESTRICT
);
CREATE INDEX ix_attribute_definitions_category ON attribute_definitions(store_id, category_id, is_archived);

CREATE TABLE category_attribute_overrides (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  category_id TEXT NOT NULL,
  definition_id TEXT NOT NULL,
  is_hidden INTEGER NOT NULL DEFAULT 1 CHECK(is_hidden IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  UNIQUE(store_id, id),
  UNIQUE(store_id, category_id, definition_id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, category_id) REFERENCES categories(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, definition_id) REFERENCES attribute_definitions(store_id, id) ON DELETE RESTRICT
);

CREATE TABLE attribute_options (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  definition_id TEXT NOT NULL,
  value TEXT NOT NULL CHECK(length(trim(value)) > 0),
  sort_order INTEGER NOT NULL DEFAULT 0 CHECK(typeof(sort_order)='integer'),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  UNIQUE(store_id, id),
  UNIQUE(store_id, definition_id, value),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, definition_id) REFERENCES attribute_definitions(store_id, id) ON DELETE RESTRICT
);

-- Current attribute values. Exactly one typed value column participates,
-- matching the definition's value_type (enforced by trg_attribute_value_type).
-- is_legacy marks a value kept as legacy data after an incompatible category
-- move (D-163): it stays queryable and auditable but is no longer part of the
-- product's active specification.
CREATE TABLE product_attribute_values (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  definition_id TEXT NOT NULL,
  option_id TEXT,
  value_text TEXT,
  value_integer INTEGER CHECK(value_integer IS NULL OR typeof(value_integer)='integer'),
  value_jy INTEGER CHECK(value_jy IS NULL OR value_jy > 0),
  value_jm INTEGER CHECK(value_jm IS NULL OR value_jm BETWEEN 1 AND 12),
  value_jd INTEGER CHECK(value_jd IS NULL OR value_jd BETWEEN 1 AND 31),
  is_legacy INTEGER NOT NULL DEFAULT 0 CHECK(is_legacy IN (0,1)),
  recorded_at_utc_us INTEGER NOT NULL CHECK(typeof(recorded_at_utc_us)='integer'),
  recorded_by TEXT,
  UNIQUE(store_id, id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, product_id) REFERENCES products(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, definition_id) REFERENCES attribute_definitions(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, option_id) REFERENCES attribute_options(store_id, id) ON DELETE RESTRICT
);
CREATE INDEX ix_product_attribute_values_product ON product_attribute_values(store_id, product_id, is_legacy);

-- Typed-value guard: text -> value_text only; number -> value_integer only;
-- select -> option_id only; date -> the full Jalali triple only. Legacy rows
-- keep their stored shape (they are frozen data, not active specification).
CREATE TRIGGER trg_attribute_value_type_insert
BEFORE INSERT ON product_attribute_values WHEN NEW.is_legacy = 0 BEGIN
  SELECT RAISE(ABORT, 'attribute value does not match the definition value type')
  WHERE (
    SELECT d.value_type FROM attribute_definitions d WHERE d.id = NEW.definition_id
  ) IS NOT NULL AND EXISTS (
    SELECT 1 FROM attribute_definitions d
    WHERE d.id = NEW.definition_id
      AND (
        (d.value_type = 'text'  AND (NEW.value_text IS NULL OR NEW.option_id IS NOT NULL OR NEW.value_integer IS NOT NULL OR NEW.value_jy IS NOT NULL)) OR
        (d.value_type = 'number' AND (NEW.value_integer IS NULL OR NEW.option_id IS NOT NULL OR NEW.value_text IS NOT NULL OR NEW.value_jy IS NOT NULL)) OR
        (d.value_type = 'select' AND (NEW.option_id IS NULL OR NEW.value_text IS NOT NULL OR NEW.value_integer IS NOT NULL OR NEW.value_jy IS NOT NULL)) OR
        (d.value_type = 'date'  AND (NEW.value_jy IS NULL OR NEW.value_jm IS NULL OR NEW.value_jd IS NULL OR NEW.option_id IS NOT NULL OR NEW.value_text IS NOT NULL OR NEW.value_integer IS NOT NULL))
      )
  );
END;
CREATE TRIGGER trg_attribute_value_type_update
BEFORE UPDATE OF option_id, value_text, value_integer, value_jy, value_jm, value_jd ON product_attribute_values
WHEN NEW.is_legacy = 0 BEGIN
  SELECT RAISE(ABORT, 'attribute value does not match the definition value type')
  WHERE EXISTS (
    SELECT 1 FROM attribute_definitions d
    WHERE d.id = NEW.definition_id
      AND (
        (d.value_type = 'text'  AND (NEW.value_text IS NULL OR NEW.option_id IS NOT NULL OR NEW.value_integer IS NOT NULL OR NEW.value_jy IS NOT NULL)) OR
        (d.value_type = 'number' AND (NEW.value_integer IS NULL OR NEW.option_id IS NOT NULL OR NEW.value_text IS NOT NULL OR NEW.value_jy IS NOT NULL)) OR
        (d.value_type = 'select' AND (NEW.option_id IS NULL OR NEW.value_text IS NOT NULL OR NEW.value_integer IS NOT NULL OR NEW.value_jy IS NOT NULL)) OR
        (d.value_type = 'date'  AND (NEW.value_jy IS NULL OR NEW.value_jm IS NULL OR NEW.value_jd IS NULL OR NEW.option_id IS NOT NULL OR NEW.value_text IS NOT NULL OR NEW.value_integer IS NOT NULL))
      )
  );
END;
-- A select value must reference an option of the same definition.
CREATE TRIGGER trg_attribute_value_option_insert
BEFORE INSERT ON product_attribute_values WHEN NEW.option_id IS NOT NULL BEGIN
  SELECT RAISE(ABORT, 'attribute option does not belong to the value definition')
  WHERE NOT EXISTS (
    SELECT 1 FROM attribute_options o
    WHERE o.id = NEW.option_id AND o.definition_id = NEW.definition_id AND o.store_id = NEW.store_id
  );
END;

-- Append-only attribute value history (D-163: legacy values and migration
-- decisions stay traceable; D-141: product attribute change history with
-- before/after, time and actor).
CREATE TABLE product_attribute_value_events (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  definition_id TEXT NOT NULL,
  event_kind TEXT NOT NULL CHECK(event_kind IN ('set','changed','removed','mapped','kept_legacy','removed_from_active','definition_disabled')),
  old_value_json TEXT CHECK(old_value_json IS NULL OR typeof(old_value_json)='text'),
  new_value_json TEXT CHECK(new_value_json IS NULL OR typeof(new_value_json)='text'),
  reason TEXT,
  occurred_at_utc_us INTEGER NOT NULL CHECK(typeof(occurred_at_utc_us)='integer'),
  occurred_by TEXT,
  UNIQUE(store_id, id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, product_id) REFERENCES products(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, definition_id) REFERENCES attribute_definitions(store_id, id) ON DELETE RESTRICT
);
CREATE INDEX ix_attribute_value_events_product ON product_attribute_value_events(store_id, product_id, occurred_at_utc_us);
CREATE TRIGGER trg_attribute_value_events_append_only_update
BEFORE UPDATE ON product_attribute_value_events BEGIN
  SELECT RAISE(ABORT, 'attribute value history is append-only');
END;
CREATE TRIGGER trg_attribute_value_events_append_only_delete
BEFORE DELETE ON product_attribute_value_events BEGIN
  SELECT RAISE(ABORT, 'attribute value history cannot be deleted');
END;

-- 4. Optional sellable variants (categories doc §4): explicit combinations only,
--    independent identity, independent stock tracking, optional barcode,
--    shared (default) or independent pricing with the same three-level model.
CREATE TABLE product_variant_axes (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  name TEXT NOT NULL CHECK(length(trim(name)) > 0),
  sort_order INTEGER NOT NULL DEFAULT 0 CHECK(typeof(sort_order)='integer'),
  is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
  UNIQUE(store_id, id),
  UNIQUE(store_id, product_id, name),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, product_id) REFERENCES products(store_id, id) ON DELETE RESTRICT
);

CREATE TABLE product_variant_axis_values (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  axis_id TEXT NOT NULL,
  value TEXT NOT NULL CHECK(length(trim(value)) > 0),
  sort_order INTEGER NOT NULL DEFAULT 0 CHECK(typeof(sort_order)='integer'),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  UNIQUE(store_id, id),
  UNIQUE(store_id, axis_id, value),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, axis_id) REFERENCES product_variant_axes(store_id, id) ON DELETE RESTRICT
);

CREATE TABLE product_variants (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  variant_code TEXT CHECK(variant_code IS NULL OR length(trim(variant_code)) > 0),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
  UNIQUE(store_id, id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, product_id) REFERENCES products(store_id, id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX ux_product_variants_code ON product_variants(store_id, variant_code) WHERE variant_code IS NOT NULL;
CREATE INDEX ix_product_variants_product ON product_variants(store_id, product_id);

CREATE TABLE product_variant_options (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  variant_id TEXT NOT NULL,
  axis_id TEXT NOT NULL,
  value_id TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id, id),
  UNIQUE(store_id, variant_id, axis_id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, variant_id) REFERENCES product_variants(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, axis_id) REFERENCES product_variant_axes(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, value_id) REFERENCES product_variant_axis_values(store_id, id) ON DELETE RESTRICT
);
-- Guard: the axis and the chosen value must belong to the variant's product
-- (axis) and to that axis (value).
CREATE TRIGGER trg_variant_option_consistency_insert
BEFORE INSERT ON product_variant_options BEGIN
  SELECT RAISE(ABORT, 'variant option axis does not belong to the variant product')
  WHERE (SELECT p.product_id FROM product_variant_axes p WHERE p.id = NEW.axis_id)
        IS NOT (SELECT v.product_id FROM product_variants v WHERE v.id = NEW.variant_id);
END;
CREATE TRIGGER trg_variant_option_consistency_insert_value
BEFORE INSERT ON product_variant_options BEGIN
  SELECT RAISE(ABORT, 'variant option value does not belong to the option axis')
  WHERE (SELECT a.axis_id FROM product_variant_axis_values a WHERE a.id = NEW.value_id)
        IS NOT NEW.axis_id;
END;
CREATE TRIGGER trg_variant_option_consistency_update
BEFORE UPDATE OF variant_id, axis_id, value_id ON product_variant_options BEGIN
  SELECT RAISE(ABORT, 'variant option axis does not belong to the variant product')
  WHERE (SELECT p.product_id FROM product_variant_axes p WHERE p.id = NEW.axis_id)
        IS NOT (SELECT v.product_id FROM product_variants v WHERE v.id = NEW.variant_id);
END;

-- Variant prices: append-only like product_prices; independent prices follow
-- the same sale_1/2/3 model (D-139).
CREATE TABLE product_variant_prices (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  variant_id TEXT NOT NULL,
  price_kind TEXT NOT NULL CHECK(price_kind IN ('sale_1','sale_2','sale_3')),
  amount_rial INTEGER NOT NULL CHECK(typeof(amount_rial)='integer' AND amount_rial >= 0),
  effective_jy INTEGER NOT NULL CHECK(effective_jy > 0),
  effective_jm INTEGER NOT NULL CHECK(effective_jm BETWEEN 1 AND 12),
  effective_jd INTEGER NOT NULL CHECK(effective_jd BETWEEN 1 AND 31),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  created_by TEXT,
  UNIQUE(store_id, id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, variant_id) REFERENCES product_variants(store_id, id) ON DELETE RESTRICT
);
CREATE INDEX ix_product_variant_prices_effective ON product_variant_prices(store_id, variant_id, price_kind, effective_jy, effective_jm, effective_jd);
CREATE TRIGGER trg_product_variant_prices_append_only_update
BEFORE UPDATE ON product_variant_prices BEGIN
  SELECT RAISE(ABORT, 'variant price history is append-only; insert a new effective price');
END;
CREATE TRIGGER trg_product_variant_prices_append_only_delete
BEFORE DELETE ON product_variant_prices BEGIN
  SELECT RAISE(ABORT, 'variant price history cannot be deleted');
END;

-- Variant barcodes share the single store-wide barcode namespace of
-- product_barcodes (a barcode is unique across products, units and variants).
ALTER TABLE product_barcodes ADD COLUMN variant_id TEXT REFERENCES product_variants(id);
CREATE TRIGGER trg_product_barcode_variant_insert
BEFORE INSERT ON product_barcodes WHEN NEW.variant_id IS NOT NULL BEGIN
  SELECT RAISE(ABORT, 'variant barcode must reference a variant of the same product')
  WHERE (SELECT v.product_id FROM product_variants v WHERE v.id = NEW.variant_id)
        IS NOT NEW.product_id;
END;
CREATE TRIGGER trg_product_barcode_variant_update
BEFORE UPDATE OF variant_id ON product_barcodes WHEN NEW.variant_id IS NOT NULL BEGIN
  SELECT RAISE(ABORT, 'variant barcode must reference a variant of the same product')
  WHERE (SELECT v.product_id FROM product_variants v WHERE v.id = NEW.variant_id)
        IS NOT NEW.product_id;
END;

-- Variant-level stock tracking: movements keep the owning product and may
-- additionally point at the sold/tracked variant. Product-level balances are
-- unchanged (variant movements also carry product_id).
ALTER TABLE stock_movements ADD COLUMN variant_id TEXT REFERENCES product_variants(id);
CREATE TRIGGER trg_stock_movement_variant_insert
BEFORE INSERT ON stock_movements WHEN NEW.variant_id IS NOT NULL BEGIN
  SELECT RAISE(ABORT, 'stock movement variant does not belong to the movement product')
  WHERE (SELECT v.product_id FROM product_variants v WHERE v.id = NEW.variant_id)
        IS NOT NEW.product_id;
END;
CREATE VIEW v_stock_on_hand_variant AS
SELECT store_id, product_id, variant_id, warehouse_id, SUM(quantity_delta) AS quantity_on_hand_scaled
FROM stock_movements
WHERE variant_id IS NOT NULL
GROUP BY store_id, product_id, variant_id, warehouse_id;

-- 5. Pricing rules (product-pricing.md precedence: combined > customer group >
--    quantity tier > default; D-156 groups; D-157 deterministic conflicts;
--    D-162 positive ascending unique thresholds).
CREATE TABLE pricing_rules (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  price_kind TEXT NOT NULL CHECK(price_kind IN ('sale_1','sale_2','sale_3')),
  rule_type TEXT NOT NULL CHECK(rule_type IN ('combined','customer_group','quantity_tier')),
  customer_group_id TEXT,
  min_base_qty_scaled INTEGER CHECK(min_base_qty_scaled IS NULL OR (typeof(min_base_qty_scaled)='integer' AND min_base_qty_scaled > 0)),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
  UNIQUE(store_id, id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, product_id) REFERENCES products(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, customer_group_id) REFERENCES customer_groups(store_id, id) ON DELETE RESTRICT
);
CREATE INDEX ix_pricing_rules_product ON pricing_rules(store_id, product_id, is_active);

-- Rule-shape guards: rule_type matches which conditions are present, and a
-- rule carries at least one condition.
CREATE TRIGGER trg_pricing_rules_shape_insert
BEFORE INSERT ON pricing_rules BEGIN
  SELECT RAISE(ABORT, 'pricing rule shape does not match its rule_type')
  WHERE (
    (NEW.rule_type = 'combined' AND (NEW.customer_group_id IS NULL OR NEW.min_base_qty_scaled IS NULL)) OR
    (NEW.rule_type = 'customer_group' AND (NEW.customer_group_id IS NULL OR NEW.min_base_qty_scaled IS NOT NULL)) OR
    (NEW.rule_type = 'quantity_tier' AND (NEW.customer_group_id IS NOT NULL OR NEW.min_base_qty_scaled IS NULL))
  );
END;
CREATE TRIGGER trg_pricing_rules_shape_update
BEFORE UPDATE OF rule_type, customer_group_id, min_base_qty_scaled ON pricing_rules BEGIN
  SELECT RAISE(ABORT, 'pricing rule shape does not match its rule_type')
  WHERE (
    (NEW.rule_type = 'combined' AND (NEW.customer_group_id IS NULL OR NEW.min_base_qty_scaled IS NULL)) OR
    (NEW.rule_type = 'customer_group' AND (NEW.customer_group_id IS NULL OR NEW.min_base_qty_scaled IS NOT NULL)) OR
    (NEW.rule_type = 'quantity_tier' AND (NEW.customer_group_id IS NOT NULL OR NEW.min_base_qty_scaled IS NULL))
  );
END;

-- D-157: duplicate same-condition rules are rejected at write time regardless
-- of their target level, so an ambiguous tie can never be stored silently.
CREATE UNIQUE INDEX ux_pricing_rules_group ON pricing_rules(store_id, product_id, customer_group_id)
WHERE is_active = 1 AND rule_type = 'customer_group';
CREATE UNIQUE INDEX ux_pricing_rules_qty ON pricing_rules(store_id, product_id, min_base_qty_scaled)
WHERE is_active = 1 AND rule_type = 'quantity_tier';
CREATE UNIQUE INDEX ux_pricing_rules_combined ON pricing_rules(store_id, product_id, customer_group_id, min_base_qty_scaled)
WHERE is_active = 1 AND rule_type = 'combined';

-- 6. Per-product pricing-method overrides (design §20.3: each product may
--    carry its own method). Store-level defaults live in store_settings keys.
CREATE TABLE product_pricing_methods (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  price_kind TEXT NOT NULL CHECK(price_kind IN ('sale_1','sale_2','sale_3')),
  method TEXT NOT NULL CHECK(method IN ('manual','percent','formula')),
  percent_base TEXT CHECK(percent_base IS NULL OR percent_base IN ('wac','last_purchase','manual_cost')),
  percent_numerator INTEGER CHECK(percent_numerator IS NULL OR (typeof(percent_numerator)='integer' AND percent_numerator >= 0)),
  percent_denominator INTEGER CHECK(percent_denominator IS NULL OR (typeof(percent_denominator)='integer' AND percent_denominator > 0)),
  formula_spec_json TEXT CHECK(formula_spec_json IS NULL OR typeof(formula_spec_json)='text'),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
  UNIQUE(store_id, id),
  UNIQUE(store_id, product_id, price_kind),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, product_id) REFERENCES products(store_id, id) ON DELETE RESTRICT
);
CREATE TRIGGER trg_product_pricing_method_shape_insert
BEFORE INSERT ON product_pricing_methods BEGIN
  SELECT RAISE(ABORT, 'pricing method fields do not match the selected method')
  WHERE (
    (NEW.method = 'percent' AND (NEW.percent_base IS NULL OR NEW.percent_numerator IS NULL OR NEW.percent_denominator IS NULL OR NEW.formula_spec_json IS NOT NULL)) OR
    (NEW.method = 'formula' AND (NEW.formula_spec_json IS NULL OR NEW.percent_base IS NOT NULL OR NEW.percent_numerator IS NOT NULL OR NEW.percent_denominator IS NOT NULL)) OR
    (NEW.method = 'manual' AND (NEW.percent_base IS NOT NULL OR NEW.percent_numerator IS NOT NULL OR NEW.percent_denominator IS NOT NULL OR NEW.formula_spec_json IS NOT NULL))
  );
END;
CREATE TRIGGER trg_product_pricing_method_shape_update
BEFORE UPDATE OF method, percent_base, percent_numerator, percent_denominator, formula_spec_json ON product_pricing_methods BEGIN
  SELECT RAISE(ABORT, 'pricing method fields do not match the selected method')
  WHERE (
    (NEW.method = 'percent' AND (NEW.percent_base IS NULL OR NEW.percent_numerator IS NULL OR NEW.percent_denominator IS NULL OR NEW.formula_spec_json IS NOT NULL)) OR
    (NEW.method = 'formula' AND (NEW.formula_spec_json IS NULL OR NEW.percent_base IS NOT NULL OR NEW.percent_numerator IS NOT NULL OR NEW.percent_denominator IS NOT NULL)) OR
    (NEW.method = 'manual' AND (NEW.percent_base IS NOT NULL OR NEW.percent_numerator IS NOT NULL OR NEW.percent_denominator IS NOT NULL OR NEW.formula_spec_json IS NOT NULL))
  );
END;

-- 7. Temporary prices (product-pricing.md; D-158 formula-linked recalculation;
--    D-159 fixed amount keeps its amount and flags review; restoration from
--    snapshot at period end).
CREATE TABLE product_price_temporaries (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  variant_id TEXT,
  target TEXT NOT NULL CHECK(target IN ('level_amount','default_level')),
  price_kind TEXT CHECK(price_kind IS NULL OR price_kind IN ('sale_1','sale_2','sale_3')),
  temp_default_price_kind TEXT CHECK(temp_default_price_kind IS NULL OR temp_default_price_kind IN ('sale_1','sale_2','sale_3')),
  mode TEXT CHECK(mode IS NULL OR mode IN ('formula','fixed')),
  percent_numerator INTEGER CHECK(percent_numerator IS NULL OR (typeof(percent_numerator)='integer' AND percent_numerator >= 0)),
  percent_denominator INTEGER CHECK(percent_denominator IS NULL OR (typeof(percent_denominator)='integer' AND percent_denominator > 0)),
  formula_spec_json TEXT CHECK(formula_spec_json IS NULL OR typeof(formula_spec_json)='text'),
  amount_rial INTEGER CHECK(amount_rial IS NULL OR (typeof(amount_rial)='integer' AND amount_rial > 0)),
  start_jy INTEGER NOT NULL CHECK(start_jy > 0),
  start_jm INTEGER NOT NULL CHECK(start_jm BETWEEN 1 AND 12),
  start_jd INTEGER NOT NULL CHECK(start_jd BETWEEN 1 AND 31),
  end_jy INTEGER NOT NULL CHECK(end_jy > 0),
  end_jm INTEGER NOT NULL CHECK(end_jm BETWEEN 1 AND 12),
  end_jd INTEGER NOT NULL CHECK(end_jd BETWEEN 1 AND 31),
  restore_amount_rial INTEGER CHECK(restore_amount_rial IS NULL OR (typeof(restore_amount_rial)='integer' AND restore_amount_rial >= 0)),
  restore_default_price_kind TEXT CHECK(restore_default_price_kind IS NULL OR restore_default_price_kind IN ('sale_1','sale_2','sale_3')),
  restore_default_source TEXT CHECK(restore_default_source IS NULL OR restore_default_source IN ('product','store')),
  status TEXT NOT NULL CHECK(status IN ('active','ended','cancelled')),
  reason TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version > 0),
  UNIQUE(store_id, id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, product_id) REFERENCES products(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, variant_id) REFERENCES product_variants(store_id, id) ON DELETE RESTRICT
);
CREATE INDEX ix_product_price_temporaries_product ON product_price_temporaries(store_id, product_id, status);

CREATE TRIGGER trg_price_temporary_shape_insert
BEFORE INSERT ON product_price_temporaries BEGIN
  SELECT RAISE(ABORT, 'temporary price shape does not match its target')
  WHERE (
    (NEW.target = 'level_amount' AND (NEW.price_kind IS NULL OR NEW.temp_default_price_kind IS NOT NULL)) OR
    (NEW.target = 'default_level' AND (NEW.temp_default_price_kind IS NULL OR NEW.price_kind IS NOT NULL OR NEW.mode IS NOT NULL OR NEW.amount_rial IS NOT NULL OR NEW.percent_numerator IS NOT NULL OR NEW.percent_denominator IS NOT NULL OR NEW.formula_spec_json IS NOT NULL)) OR
    (NEW.target = 'level_amount' AND NEW.mode = 'fixed' AND (NEW.amount_rial IS NULL OR NEW.percent_numerator IS NOT NULL OR NEW.percent_denominator IS NOT NULL OR NEW.formula_spec_json IS NOT NULL)) OR
    (NEW.target = 'level_amount' AND NEW.mode = 'formula' AND (NEW.percent_numerator IS NULL OR NEW.percent_denominator IS NULL OR NEW.amount_rial IS NOT NULL OR NEW.formula_spec_json IS NOT NULL))
  );
END;
CREATE TRIGGER trg_price_temporary_shape_update
BEFORE UPDATE OF target, price_kind, temp_default_price_kind, mode, percent_numerator, percent_denominator, formula_spec_json, amount_rial ON product_price_temporaries BEGIN
  SELECT RAISE(ABORT, 'temporary price shape does not match its target')
  WHERE (
    (NEW.target = 'level_amount' AND (NEW.price_kind IS NULL OR NEW.temp_default_price_kind IS NOT NULL)) OR
    (NEW.target = 'default_level' AND (NEW.temp_default_price_kind IS NULL OR NEW.price_kind IS NOT NULL OR NEW.mode IS NOT NULL OR NEW.amount_rial IS NOT NULL OR NEW.percent_numerator IS NOT NULL OR NEW.percent_denominator IS NOT NULL OR NEW.formula_spec_json IS NOT NULL)) OR
    (NEW.target = 'level_amount' AND NEW.mode = 'fixed' AND (NEW.amount_rial IS NULL OR NEW.percent_numerator IS NOT NULL OR NEW.percent_denominator IS NOT NULL OR NEW.formula_spec_json IS NOT NULL)) OR
    (NEW.target = 'level_amount' AND NEW.mode = 'formula' AND (NEW.percent_numerator IS NULL OR NEW.percent_denominator IS NULL OR NEW.amount_rial IS NOT NULL OR NEW.formula_spec_json IS NOT NULL))
  );
END;
CREATE TRIGGER trg_price_temporary_period_insert
BEFORE INSERT ON product_price_temporaries BEGIN
  SELECT RAISE(ABORT, 'temporary price period end precedes its start')
  WHERE (NEW.start_jy, NEW.start_jm, NEW.start_jd) > (NEW.end_jy, NEW.end_jm, NEW.end_jd);
END;
CREATE TRIGGER trg_price_temporary_period_update
BEFORE UPDATE OF start_jy, start_jm, start_jd, end_jy, end_jm, end_jd ON product_price_temporaries BEGIN
  SELECT RAISE(ABORT, 'temporary price period end precedes its start')
  WHERE (NEW.start_jy, NEW.start_jm, NEW.start_jd) > (NEW.end_jy, NEW.end_jm, NEW.end_jd);
END;
-- One open temporary per scope: two overlapping active temporaries on the same
-- level (or default selection) of the same product/variant would make the
-- applied price ambiguous; D-157 forbids silent ambiguity.
CREATE TRIGGER trg_price_temporary_no_overlap_insert
BEFORE INSERT ON product_price_temporaries WHEN NEW.status = 'active' BEGIN
  SELECT RAISE(ABORT, 'an active temporary price already covers this level or default')
  WHERE EXISTS (
    SELECT 1 FROM product_price_temporaries t
    WHERE t.store_id = NEW.store_id
      AND t.product_id = NEW.product_id
      AND ((t.variant_id IS NULL AND NEW.variant_id IS NULL) OR t.variant_id IS NEW.variant_id)
      AND t.target = NEW.target
      AND ((t.price_kind IS NULL AND NEW.price_kind IS NULL) OR t.price_kind IS NEW.price_kind)
      AND t.status = 'active'
      AND (t.end_jy, t.end_jm, t.end_jd) >= (NEW.start_jy, NEW.start_jm, NEW.start_jd)
  );
END;
-- Temporary prices are lifecycle-managed records: amount/period/status edits
-- after creation go through the application's snapshot/restore events; the
-- snapshot columns and status are guarded so a restoration snapshot can never
-- be silently rewritten.
CREATE TRIGGER trg_price_temporary_snapshot_immutable_update
BEFORE UPDATE ON product_price_temporaries BEGIN
  SELECT RAISE(ABORT, 'temporary price restore snapshot is immutable')
  WHERE NEW.restore_amount_rial IS NOT OLD.restore_amount_rial
     OR NEW.restore_default_price_kind IS NOT OLD.restore_default_price_kind
     OR NEW.restore_default_source IS NOT OLD.restore_default_source
     OR NEW.product_id IS NOT OLD.product_id
     OR NEW.variant_id IS NOT OLD.variant_id
     OR NEW.target IS NOT OLD.target
     OR NEW.price_kind IS NOT OLD.price_kind;
END;
CREATE TRIGGER trg_price_temporary_no_delete
BEFORE DELETE ON product_price_temporaries BEGIN
  SELECT RAISE(ABORT, 'temporary prices are lifecycle records; end or cancel them instead');
END;

-- 8. Append-only product price history (pricing doc data-integrity section).
CREATE TABLE product_price_history (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  variant_id TEXT,
  price_kind TEXT NOT NULL CHECK(price_kind IN ('purchase_reference','sale_1','sale_2','sale_3')),
  old_amount_rial INTEGER CHECK(old_amount_rial IS NULL OR (typeof(old_amount_rial)='integer' AND old_amount_rial >= 0)),
  new_amount_rial INTEGER NOT NULL CHECK(typeof(new_amount_rial)='integer' AND new_amount_rial >= 0),
  change_kind TEXT NOT NULL CHECK(change_kind IN ('initial','manual','calculated_confirmed','temporary_start','temporary_recalc','temporary_end_restore','group_change','import')),
  reason TEXT,
  effective_jy INTEGER NOT NULL CHECK(effective_jy > 0),
  effective_jm INTEGER NOT NULL CHECK(effective_jm BETWEEN 1 AND 12),
  effective_jd INTEGER NOT NULL CHECK(effective_jd BETWEEN 1 AND 31),
  changed_at_utc_us INTEGER NOT NULL CHECK(typeof(changed_at_utc_us)='integer'),
  changed_by TEXT,
  UNIQUE(store_id, id),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, product_id) REFERENCES products(store_id, id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id, variant_id) REFERENCES product_variants(store_id, id) ON DELETE RESTRICT
);
CREATE INDEX ix_product_price_history_product ON product_price_history(store_id, product_id, price_kind, changed_at_utc_us);
CREATE TRIGGER trg_product_price_history_append_only_update
BEFORE UPDATE ON product_price_history BEGIN
  SELECT RAISE(ABORT, 'product price history is append-only');
END;
CREATE TRIGGER trg_product_price_history_append_only_delete
BEFORE DELETE ON product_price_history BEGIN
  SELECT RAISE(ABORT, 'product price history cannot be deleted');
END;
CREATE TRIGGER trg_product_price_history_variant_product
BEFORE INSERT ON product_price_history WHEN NEW.variant_id IS NOT NULL BEGIN
  SELECT RAISE(ABORT, 'price history variant does not belong to the history product')
  WHERE (SELECT v.product_id FROM product_variants v WHERE v.id = NEW.variant_id)
        IS NOT NEW.product_id;
END;

-- 9. Product-level default price level override and minimum sale price.
--    Default selection precedence (product-pricing.md): product temporary
--    default > product permanent default > store temporary default > store
--    permanent default. Minimum sale price is an optional warning threshold.
ALTER TABLE products ADD COLUMN default_price_kind TEXT CHECK(default_price_kind IS NULL OR default_price_kind IN ('sale_1','sale_2','sale_3'));
ALTER TABLE products ADD COLUMN minimum_sale_price_rial INTEGER CHECK(minimum_sale_price_rial IS NULL OR (typeof(minimum_sale_price_rial)='integer' AND minimum_sale_price_rial > 0));

-- 10. Category tree guard: the built-in default category may not be archived
--     or deleted while it is the fallback for quick product registration.
--     Identification is by the app-managed store_settings key
--     catalog.uncategorized_category_id; the guard resolves it per store.
CREATE TRIGGER trg_categories_uncategorized_protect_delete
BEFORE DELETE ON categories BEGIN
  SELECT RAISE(ABORT, 'the default uncategorized category cannot be deleted')
  WHERE EXISTS (
    SELECT 1 FROM store_settings s
    WHERE s.store_id = OLD.store_id
      AND s.setting_key = 'catalog.uncategorized_category_id'
      AND s.value_text = OLD.id
  );
END;
CREATE TRIGGER trg_categories_uncategorized_protect_update
BEFORE UPDATE OF is_archived, parent_id ON categories BEGIN
  SELECT RAISE(ABORT, 'the default uncategorized category cannot be archived or moved')
  WHERE EXISTS (
    SELECT 1 FROM store_settings s
    WHERE s.store_id = NEW.store_id
      AND s.setting_key = 'catalog.uncategorized_category_id'
      AND s.value_text = NEW.id
  )
  AND (NEW.is_archived = 1 OR NEW.parent_id IS NOT OLD.parent_id);
END;
