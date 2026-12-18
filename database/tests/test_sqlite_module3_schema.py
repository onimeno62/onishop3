"""Module 3 schema tests — migration 0021 (catalog/pricing).

Covers the Module 3 additions: customer groups (D-156), tags, category
attributes with typed-value guards (D-164), variants with consistency guards,
pricing rules with same-condition duplicate rejection (D-157), temporary
prices with immutable snapshots (D-158/D-159), append-only price history,
product default-level/minimum-sale-price columns and the protected
uncategorized category. Mirrors the conventions of test_sqlite_schema.py.
"""
from __future__ import annotations

import sqlite3
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MIGRATIONS = ROOT / "migrations"
SEEDS = ROOT / "seeds"


def connect() -> sqlite3.Connection:
    db = sqlite3.connect(":memory:")
    db.row_factory = sqlite3.Row
    db.execute("PRAGMA foreign_keys = ON")
    return db


def migration_files() -> list[Path]:
    return sorted(MIGRATIONS.glob("[0-9][0-9][0-9][0-9]_*.sql"))


def apply_migrations(db: sqlite3.Connection) -> None:
    for path in migration_files():
        script = path.read_text(encoding="utf-8")
        db.executescript(
            "BEGIN IMMEDIATE;\n"
            + script
            + f"\nINSERT INTO schema_migrations(version, name, applied_at_utc_us)"
            f" VALUES ({int(path.name[:4])}, '{path.stem}', 0);\nCOMMIT;"
        )
    for path in sorted(SEEDS.glob("[0-9][0-9][0-9][0-9]_*.sql")):
        db.executescript("BEGIN IMMEDIATE;\n" + path.read_text(encoding="utf-8") + "\nCOMMIT;")


def apply_migrations_through_v20(db: sqlite3.Connection) -> None:
    for path in migration_files():
        if int(path.name[:4]) > 20:
            break
        script = path.read_text(encoding="utf-8")
        db.executescript(
            "BEGIN IMMEDIATE;\n"
            + script
            + f"\nINSERT INTO schema_migrations(version, name, applied_at_utc_us)"
            f" VALUES ({int(path.name[:4])}, '{path.stem}', 0);\nCOMMIT;"
        )
    for path in sorted(SEEDS.glob("[0-9][0-9][0-9][0-9]_*.sql")):
        db.executescript("BEGIN IMMEDIATE;\n" + path.read_text(encoding="utf-8") + "\nCOMMIT;")


def file_migrations(db: sqlite3.Connection) -> None:
    for path in migration_files():
        if int(path.name[:4]) <= 20:
            continue
        script = path.read_text(encoding="utf-8")
        db.executescript(
            "BEGIN IMMEDIATE;\n"
            + script
            + f"\nINSERT INTO schema_migrations(version, name, applied_at_utc_us)"
            f" VALUES ({int(path.name[:4])}, '{path.stem}', 0);\nCOMMIT;"
        )


class Module3SchemaTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.shared = connect()
        apply_migrations(cls.shared)

    @classmethod
    def tearDownClass(cls) -> None:
        cls.shared.close()

    def setUp(self) -> None:
        self.db = connect()
        apply_migrations(self.db)
        self.store = "store-a"
        self.other_store = "store-b"
        self.db.execute(
            "INSERT INTO stores(id, name, created_at_utc_us, updated_at_utc_us) VALUES (?, 'فروشگاه آزمایشی', 1, 1)",
            (self.store,),
        )
        self.db.execute(
            "INSERT INTO stores(id, name, created_at_utc_us, updated_at_utc_us) VALUES (?, 'فروشگاه دوم', 1, 1)",
            (self.other_store,),
        )
        self.db.execute(
            "INSERT INTO warehouses(id, store_id, name, is_default, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('warehouse-a', ?, 'انبار اصلی', 1, 1, 1)",
            (self.store,),
        )
        self.db.execute(
            "INSERT INTO products(id, store_id, name, base_unit_id, quantity_precision, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('product-a', ?, 'کالای آزمایشی', 'unit-piece', 0, 1, 1)",
            (self.store,),
        )
        self.db.execute(
            "INSERT INTO products(id, store_id, name, base_unit_id, quantity_precision, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('product-b', ?, 'کالای دوم', 'unit-piece', 0, 1, 1)",
            (self.store,),
        )
        self.db.execute(
            "INSERT INTO categories(id, store_id, name, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('cat-a', ?, 'دسته آزمایشی', 1, 1)",
            (self.store,),
        )

    def tearDown(self) -> None:
        self.db.close()

    def _group(self, group_id: str = "group-a", store: str | None = None) -> None:
        self.db.execute(
            "INSERT INTO customer_groups(id, store_id, name, created_at_utc_us, updated_at_utc_us)"
            " VALUES (?, ?, 'گروه عمده', 1, 1)",
            (group_id, store or self.store),
        )

    def _definition(
        self,
        definition_id: str,
        value_type: str,
        category_id: str = "cat-a",
        key: str = "attr",
    ) -> None:
        self.db.execute(
            "INSERT INTO attribute_definitions(id, store_id, category_id, key, label, value_type,"
            " created_at_utc_us, updated_at_utc_us) VALUES (?, ?, ?, ?, 'ویژگی آزمایشی', ?, 1, 1)",
            (definition_id, self.store, category_id, key, value_type),
        )

    def _variant(self, variant_id: str = "variant-a", product: str = "product-a") -> str:
        self.db.execute(
            "INSERT INTO product_variants(id, store_id, product_id, created_at_utc_us, updated_at_utc_us)"
            " VALUES (?, ?, ?, 1, 1)",
            (variant_id, self.store, product),
        )
        return variant_id

    # ---- migration shape -------------------------------------------------

    def test_migration_0021_applies_with_clean_integrity(self) -> None:
        versions = [row["version"] for row in self.db.execute(
            "SELECT version FROM schema_migrations ORDER BY version")]
        self.assertIn(21, versions)
        self.assertEqual(self.db.execute("PRAGMA foreign_key_check").fetchall(), [])
        self.assertEqual(self.db.execute("PRAGMA integrity_check").fetchone()[0], "ok")

    def test_upgrade_from_v20_baseline_preserves_rows(self) -> None:
        db = connect()
        try:
            apply_migrations_through_v20(db)
            db.execute(
                "INSERT INTO stores(id, name, created_at_utc_us, updated_at_utc_us) VALUES ('store-up', 'موجود', 1, 1)")
            db.execute(
                "INSERT INTO products(id, store_id, name, base_unit_id, quantity_precision,"
                " created_at_utc_us, updated_at_utc_us) VALUES ('p-up', 'store-up', 'کالای قدیمی', 'unit-piece', 0, 1, 1)")
            db.commit()
            file_migrations(db)
            self.assertEqual(
                db.execute("SELECT MAX(version) AS v FROM schema_migrations").fetchone()["v"], 21)
            row = db.execute(
                "SELECT name, default_price_kind FROM products WHERE id = 'p-up'").fetchone()
            self.assertEqual(row["name"], "کالای قدیمی")
            self.assertIsNone(row["default_price_kind"])
            self.assertEqual(db.execute("PRAGMA foreign_key_check").fetchall(), [])
        finally:
            db.close()

    # ---- customer groups (D-156) ------------------------------------------

    def test_customer_group_names_unique_per_store(self) -> None:
        self._group()
        with self.assertRaises(sqlite3.IntegrityError):
            self._group("group-b")

    def test_person_effective_group_is_single_column(self) -> None:
        self._group()
        self.db.execute(
            "INSERT INTO persons(id, store_id, display_name, customer_group_id, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('person-a', ?, 'مشتری آزمایشی', 'group-a', 1, 1)", (self.store,))
        self.assertEqual(
            self.db.execute(
                "SELECT customer_group_id FROM persons WHERE id='person-a'").fetchone()["customer_group_id"],
            "group-a",
        )

    def test_person_group_from_other_store_is_rejected(self) -> None:
        self._group("group-other", store=self.other_store)
        with self.assertRaisesRegex(sqlite3.IntegrityError, "another store"):
            self.db.execute(
                "INSERT INTO persons(id, store_id, display_name, customer_group_id, created_at_utc_us, updated_at_utc_us)"
                " VALUES ('person-x', ?, 'مشتری', 'group-other', 1, 1)", (self.store,))

    # ---- tags --------------------------------------------------------------

    def test_tag_names_unique_per_store_and_link_pair_unique(self) -> None:
        self.db.execute(
            "INSERT INTO tags(id, store_id, name, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('tag-a', ?, 'پرفروش', 1, 1)", (self.store,))
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO tags(id, store_id, name, created_at_utc_us, updated_at_utc_us)"
                " VALUES ('tag-b', ?, 'پرفروش', 1, 1)", (self.store,))
        self.db.execute(
            "INSERT INTO product_tag_links(id, store_id, product_id, tag_id, created_at_utc_us)"
            " VALUES ('link-a', ?, 'product-a', 'tag-a', 1)", (self.store,))
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO product_tag_links(id, store_id, product_id, tag_id, created_at_utc_us)"
                " VALUES ('link-b', ?, 'product-a', 'tag-a', 1)", (self.store,))

    def test_tag_cross_store_link_rejected(self) -> None:
        self.db.execute(
            "INSERT INTO tags(id, store_id, name, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('tag-x', ?, 'برچسب دوم', 1, 1)", (self.other_store,))
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO product_tag_links(id, store_id, product_id, tag_id, created_at_utc_us)"
                " VALUES ('link-x', ?, 'product-a', 'tag-x', 1)", (self.store,))

    # ---- attribute definitions and typed values (D-164) --------------------

    def test_definition_key_unique_per_category(self) -> None:
        self._definition("def-a", "text")
        with self.assertRaises(sqlite3.IntegrityError):
            self._definition("def-b", "text")

    def test_attribute_value_type_guard_accepts_correct_values(self) -> None:
        self._definition("def-text", "text", key="brand")
        self._definition("def-num", "number", key="weight")
        self._definition("def-select", "select", key="color")
        self._definition("def-date", "date", key="expire")
        self.db.execute(
            "INSERT INTO attribute_options(id, store_id, definition_id, value, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('opt-red', ?, 'def-select', 'قرمز', 1, 1)", (self.store,))
        for sql, params in [
            ("INSERT INTO product_attribute_values(id, store_id, product_id, definition_id, value_text,"
             " recorded_at_utc_us) VALUES ('v1', ?, 'product-a', 'def-text', 'فلزی', 1)", (self.store,)),
            ("INSERT INTO product_attribute_values(id, store_id, product_id, definition_id, value_integer,"
             " recorded_at_utc_us) VALUES ('v2', ?, 'product-a', 'def-num', 500, 1)", (self.store,)),
            ("INSERT INTO product_attribute_values(id, store_id, product_id, definition_id, option_id,"
             " recorded_at_utc_us) VALUES ('v3', ?, 'product-a', 'def-select', 'opt-red', 1)", (self.store,)),
            ("INSERT INTO product_attribute_values(id, store_id, product_id, definition_id, value_jy,"
             " value_jm, value_jd, recorded_at_utc_us) VALUES ('v4', ?, 'product-a', 'def-date', 1404, 1, 1, 1)",
             (self.store,)),
        ]:
            self.db.execute(sql, params)

    def test_attribute_value_type_guard_rejects_mismatched_shapes(self) -> None:
        self._definition("def-text", "text", key="t1")
        self._definition("def-num", "number", key="n1")
        self._definition("def-select", "select", key="s1")
        self._definition("def-date", "date", key="d1")
        cases = [
            # text definition receiving an integer
            ("INSERT INTO product_attribute_values(id, store_id, product_id, definition_id, value_integer,"
             " recorded_at_utc_us) VALUES ('bad1', ?, 'product-a', 'def-text', 7, 1)",),
            # number definition receiving text
            ("INSERT INTO product_attribute_values(id, store_id, product_id, definition_id, value_text,"
             " recorded_at_utc_us) VALUES ('bad2', ?, 'product-a', 'def-num', 'x', 1)",),
            # select definition receiving text
            ("INSERT INTO product_attribute_values(id, store_id, product_id, definition_id, value_text,"
             " recorded_at_utc_us) VALUES ('bad3', ?, 'product-a', 'def-select', 'x', 1)",),
            # date definition missing the triple
            ("INSERT INTO product_attribute_values(id, store_id, product_id, definition_id, value_jy,"
             " recorded_at_utc_us) VALUES ('bad4', ?, 'product-a', 'def-date', 1404, 1)",),
        ]
        for (sql,) in cases:
            with self.assertRaisesRegex(sqlite3.IntegrityError, "value type"):
                self.db.execute(sql, (self.store,))

    def test_select_value_must_reference_option_of_same_definition(self) -> None:
        self._definition("def-s", "select")
        self._definition("def-t", "select", key="other")
        self.db.execute(
            "INSERT INTO attribute_options(id, store_id, definition_id, value, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('opt-t', ?, 'def-t', 'آبی', 1, 1)", (self.store,))
        with self.assertRaisesRegex(sqlite3.IntegrityError, "option does not belong"):
            self.db.execute(
                "INSERT INTO product_attribute_values(id, store_id, product_id, definition_id, option_id,"
                " recorded_at_utc_us) VALUES ('v-bad', ?, 'product-a', 'def-s', 'opt-t', 1)", (self.store,))

    def test_attribute_value_events_are_append_only(self) -> None:
        self._definition("def-ev", "text")
        self.db.execute(
            "INSERT INTO product_attribute_value_events(id, store_id, product_id, definition_id, event_kind,"
            " occurred_at_utc_us) VALUES ('ev-a', ?, 'product-a', 'def-ev', 'set', 1)", (self.store,))
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE product_attribute_value_events SET reason='x' WHERE id='ev-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM product_attribute_value_events WHERE id='ev-a'")

    # ---- variants -----------------------------------------------------------

    def test_variant_option_axis_must_belong_to_variant_product(self) -> None:
        self._variant()
        self.db.execute(
            "INSERT INTO product_variant_axes(id, store_id, product_id, name, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('axis-b', ?, 'product-b', 'رنگ', 1, 1)", (self.store,))
        self.db.execute(
            "INSERT INTO product_variant_axis_values(id, store_id, axis_id, value, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('val-under-b', ?, 'axis-b', 'سبز', 1, 1)", (self.store,))
        with self.assertRaisesRegex(sqlite3.IntegrityError, "axis does not belong"):
            self.db.execute(
                "INSERT INTO product_variant_options(id, store_id, variant_id, axis_id, value_id, created_at_utc_us)"
                " VALUES ('vo-bad', ?, 'variant-a', 'axis-b', 'val-under-b', 1)", (self.store,))

    def test_variant_option_value_must_belong_to_axis(self) -> None:
        self._variant()
        self.db.execute(
            "INSERT INTO product_variant_axes(id, store_id, product_id, name, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('axis-a', ?, 'product-a', 'سایز', 1, 1)", (self.store,))
        self.db.execute(
            "INSERT INTO product_variant_axes(id, store_id, product_id, name, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('axis-b', ?, 'product-a', 'رنگ', 1, 1)", (self.store,))
        self.db.execute(
            "INSERT INTO product_variant_axis_values(id, store_id, axis_id, value, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('val-red', ?, 'axis-b', 'قرمز', 1, 1)", (self.store,))
        with self.assertRaisesRegex(sqlite3.IntegrityError, "value does not belong"):
            self.db.execute(
                "INSERT INTO product_variant_options(id, store_id, variant_id, axis_id, value_id, created_at_utc_us)"
                " VALUES ('vo-bad2', ?, 'variant-a', 'axis-a', 'val-red', 1)", (self.store,))

    def test_variant_prices_are_append_only(self) -> None:
        self._variant()
        self.db.execute(
            "INSERT INTO product_variant_prices(id, store_id, variant_id, price_kind, amount_rial,"
            " effective_jy, effective_jm, effective_jd, created_at_utc_us)"
            " VALUES ('vp-a', ?, 'variant-a', 'sale_1', 100000, 1405, 1, 1, 1)", (self.store,))
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE product_variant_prices SET amount_rial=200000 WHERE id='vp-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM product_variant_prices WHERE id='vp-a'")

    def test_variant_barcode_must_reference_same_product(self) -> None:
        self._variant("variant-b", product="product-b")
        with self.assertRaisesRegex(sqlite3.IntegrityError, "same product"):
            self.db.execute(
                "INSERT INTO product_barcodes(id, store_id, product_id, barcode, variant_id, created_at_utc_us)"
                " VALUES ('bc-bad', ?, 'product-a', '6001234567890', 'variant-b', 1)", (self.store,))
        self._variant()
        self.db.execute(
            "INSERT INTO product_barcodes(id, store_id, product_id, barcode, variant_id, created_at_utc_us)"
            " VALUES ('bc-ok', ?, 'product-a', '6001234567891', 'variant-a', 1)", (self.store,))
        # store-wide barcode uniqueness also covers variants
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO product_barcodes(id, store_id, product_id, barcode, created_at_utc_us)"
                " VALUES ('bc-dup', ?, 'product-b', '6001234567891', 1)", (self.store,))

    def test_variant_stock_view_and_movement_guard(self) -> None:
        self._variant()
        self.db.execute(
            "INSERT INTO business_events(id, store_id, event_type, idempotency_key, payload_hash,"
            " effective_jy, effective_jm, effective_jd, recorded_at_utc_us)"
            " VALUES ('ev-var-a', ?, 'system_adjustment', 'var-a-key', 'var-a-hash', 1405, 1, 1, 1)",
            (self.store,))
        self.db.execute(
            "INSERT INTO stock_movements(id, store_id, business_event_id, product_id, variant_id, warehouse_id,"
            " movement_type, quantity_delta, effective_jy, effective_jm, effective_jd, created_at_utc_us)"
            " VALUES ('mv-a', ?, 'ev-var-a', 'product-a', 'variant-a', 'warehouse-a', 'opening_in', 10,"
            " 1405, 1, 1, 1)",
            (self.store,))
        self._variant("variant-b", product="product-b")
        with self.assertRaisesRegex(sqlite3.IntegrityError, "variant does not belong"):
            self.db.execute(
                "INSERT INTO stock_movements(id, store_id, business_event_id, product_id, variant_id, warehouse_id,"
                " movement_type, quantity_delta, effective_jy, effective_jm, effective_jd, created_at_utc_us)"
                " VALUES ('mv-b', ?, 'ev-var-a', 'product-a', 'variant-b', 'warehouse-a', 'opening_in', 5,"
                " 1405, 1, 1, 1)",
                (self.store,))
        rows = self.db.execute(
            "SELECT quantity_on_hand_scaled FROM v_stock_on_hand_variant"
            " WHERE store_id=? AND product_id='product-a' AND variant_id='variant-a'",
            (self.store,)).fetchall()
        self.assertEqual(rows[0]["quantity_on_hand_scaled"], 10)

    # ---- pricing rules (D-157/D-162) ---------------------------------------

    def test_pricing_rule_shape_guards(self) -> None:
        self._group()
        base = ("INSERT INTO pricing_rules(id, store_id, product_id, price_kind, rule_type, {cols},"
                " created_at_utc_us, updated_at_utc_us) VALUES ({vals}, 1, 1)")
        with self.assertRaisesRegex(sqlite3.IntegrityError, "shape does not match"):
            # group rule without a group
            self.db.execute(
                base.format(cols="customer_group_id, min_base_qty_scaled",
                            vals="'pr-1', ?, 'product-a', 'sale_1', 'customer_group', NULL, NULL"),
                (self.store,))
        with self.assertRaisesRegex(sqlite3.IntegrityError, "shape does not match"):
            # tier rule with a group set
            self.db.execute(
                base.format(cols="customer_group_id, min_base_qty_scaled",
                            vals="'pr-2', ?, 'product-a', 'sale_1', 'quantity_tier', 'group-a', 5"),
                (self.store,))
        with self.assertRaisesRegex(sqlite3.IntegrityError, "shape does not match"):
            # combined rule missing the threshold
            self.db.execute(
                base.format(cols="customer_group_id, min_base_qty_scaled",
                            vals="'pr-3', ?, 'product-a', 'sale_1', 'combined', 'group-a', NULL"),
                (self.store,))

    def test_zero_or_negative_threshold_rejected(self) -> None:
        with self.assertRaisesRegex(sqlite3.IntegrityError, "min_base_qty_scaled"):
            self.db.execute(
                "INSERT INTO pricing_rules(id, store_id, product_id, price_kind, rule_type, min_base_qty_scaled,"
                " created_at_utc_us, updated_at_utc_us) VALUES ('pr-0', ?, 'product-a', 'sale_1', 'quantity_tier', 0, 1, 1)",
                (self.store,))

    def test_duplicate_same_condition_rules_rejected(self) -> None:
        self._group()
        self.db.execute(
            "INSERT INTO pricing_rules(id, store_id, product_id, price_kind, rule_type, customer_group_id,"
            " created_at_utc_us, updated_at_utc_us) VALUES ('pr-g1', ?, 'product-a', 'sale_1', 'customer_group', 'group-a', 1, 1)",
            (self.store,))
        # same group for the same product at any level is a D-157 duplicate
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO pricing_rules(id, store_id, product_id, price_kind, rule_type, customer_group_id,"
                " created_at_utc_us, updated_at_utc_us) VALUES ('pr-g2', ?, 'product-a', 'sale_2', 'customer_group', 'group-a', 1, 1)",
                (self.store,))
        self.db.execute(
            "INSERT INTO pricing_rules(id, store_id, product_id, price_kind, rule_type, min_base_qty_scaled,"
            " created_at_utc_us, updated_at_utc_us) VALUES ('pr-q1', ?, 'product-a', 'sale_1', 'quantity_tier', 10, 1, 1)",
            (self.store,))
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO pricing_rules(id, store_id, product_id, price_kind, rule_type, min_base_qty_scaled,"
                " created_at_utc_us, updated_at_utc_us) VALUES ('pr-q2', ?, 'product-a', 'sale_2', 'quantity_tier', 10, 1, 1)",
                (self.store,))
        # same conditions on a different product are fine
        self.db.execute(
            "INSERT INTO pricing_rules(id, store_id, product_id, price_kind, rule_type, customer_group_id,"
            " created_at_utc_us, updated_at_utc_us) VALUES ('pr-other', ?, 'product-b', 'sale_1', 'customer_group', 'group-a', 1, 1)",
            (self.store,))

    def test_pricing_rule_group_cross_store_rejected(self) -> None:
        self._group("group-other", store=self.other_store)
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO pricing_rules(id, store_id, product_id, price_kind, rule_type, customer_group_id,"
                " created_at_utc_us, updated_at_utc_us) VALUES ('pr-x', ?, 'product-a', 'sale_1', 'customer_group', 'group-other', 1, 1)",
                (self.store,))

    # ---- pricing method overrides -------------------------------------------

    def test_pricing_method_shape_guard(self) -> None:
        with self.assertRaisesRegex(sqlite3.IntegrityError, "fields do not match"):
            self.db.execute(
                "INSERT INTO product_pricing_methods(id, store_id, product_id, price_kind, method,"
                " percent_numerator, percent_denominator, created_at_utc_us, updated_at_utc_us)"
                " VALUES ('pm-1', ?, 'product-a', 'sale_1', 'manual', 20, 100, 1, 1)", (self.store,))
        self.db.execute(
            "INSERT INTO product_pricing_methods(id, store_id, product_id, price_kind, method, percent_base,"
            " percent_numerator, percent_denominator, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('pm-2', ?, 'product-a', 'sale_1', 'percent', 'wac', 20, 100, 1, 1)", (self.store,))

    # ---- temporary prices (D-158/D-159) -------------------------------------

    def _temporary(self, temp_id: str, **overrides) -> None:
        fields = {
            "id": temp_id,
            "store_id": self.store,
            "product_id": "product-a",
            "target": "level_amount",
            "price_kind": "sale_1",
            "mode": "fixed",
            "amount_rial": 150000,
            "start_jy": 1405,
            "start_jm": 1,
            "start_jd": 1,
            "end_jy": 1405,
            "end_jm": 1,
            "end_jd": 31,
            "restore_amount_rial": 200000,
            "status": "active",
            "created_at_utc_us": 1,
            "updated_at_utc_us": 1,
        }
        fields.update(overrides)
        columns = ", ".join(fields.keys())
        placeholders = ", ".join(["?"] * len(fields))
        self.db.execute(
            f"INSERT INTO product_price_temporaries({columns}) VALUES ({placeholders})",
            list(fields.values()),
        )

    def test_temporary_shape_and_period_guards(self) -> None:
        with self.assertRaisesRegex(sqlite3.IntegrityError, "shape does not match"):
            self._temporary("tmp-bad1", price_kind=None)
        with self.assertRaisesRegex(sqlite3.IntegrityError, "period end"):
            self._temporary("tmp-bad2", end_jy=1404)
        self._temporary("tmp-ok")

    def test_overlapping_active_temporary_on_same_level_rejected(self) -> None:
        self._temporary("tmp-first")
        with self.assertRaisesRegex(sqlite3.IntegrityError, "already covers"):
            self._temporary("tmp-second")
        # after the first ends, a new one is allowed
        self.db.execute("UPDATE product_price_temporaries SET status='ended' WHERE id='tmp-first'")
        self._temporary("tmp-third")

    def test_temporary_snapshot_columns_are_immutable(self) -> None:
        self._temporary("tmp-snap")
        with self.assertRaisesRegex(sqlite3.IntegrityError, "snapshot is immutable"):
            self.db.execute(
                "UPDATE product_price_temporaries SET restore_amount_rial=1 WHERE id='tmp-snap'")
        with self.assertRaisesRegex(sqlite3.IntegrityError, "lifecycle records"):
            self.db.execute("DELETE FROM product_price_temporaries WHERE id='tmp-snap'")
        # status transitions remain allowed
        self.db.execute("UPDATE product_price_temporaries SET status='ended' WHERE id='tmp-snap'")

    # ---- price history -------------------------------------------------------

    def test_price_history_append_only_and_variant_guard(self) -> None:
        self._variant()
        self.db.execute(
            "INSERT INTO product_price_history(id, store_id, product_id, price_kind, old_amount_rial,"
            " new_amount_rial, change_kind, effective_jy, effective_jm, effective_jd, changed_at_utc_us)"
            " VALUES ('ph-a', ?, 'product-a', 'sale_1', 100000, 120000, 'manual', 1405, 1, 1, 1)",
            (self.store,))
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE product_price_history SET new_amount_rial=1 WHERE id='ph-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM product_price_history WHERE id='ph-a'")
        self._variant("variant-b", product="product-b")
        with self.assertRaisesRegex(sqlite3.IntegrityError, "does not belong"):
            self.db.execute(
                "INSERT INTO product_price_history(id, store_id, product_id, variant_id, price_kind,"
                " new_amount_rial, change_kind, effective_jy, effective_jm, effective_jd, changed_at_utc_us)"
                " VALUES ('ph-b', ?, 'product-a', 'variant-b', 'sale_1', 120000, 'manual', 1405, 1, 1, 1)",
                (self.store,))

    # ---- product-level pricing columns ---------------------------------------

    def test_product_default_level_and_minimum_sale_price_columns(self) -> None:
        self.db.execute(
            "UPDATE products SET default_price_kind='sale_2', minimum_sale_price_rial=50000"
            " WHERE id='product-a'")
        row = self.db.execute(
            "SELECT default_price_kind, minimum_sale_price_rial FROM products WHERE id='product-a'").fetchone()
        self.assertEqual(row["default_price_kind"], "sale_2")
        self.assertEqual(row["minimum_sale_price_rial"], 50000)
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "UPDATE products SET default_price_kind='sale_4' WHERE id='product-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "UPDATE products SET minimum_sale_price_rial=0 WHERE id='product-a'")

    # ---- protected uncategorized category ------------------------------------

    def test_uncategorized_category_is_protected(self) -> None:
        self.db.execute(
            "INSERT INTO store_settings(store_id, setting_key, value_type, value_text, updated_at_utc_us)"
            " VALUES (?, 'catalog.uncategorized_category_id', 'text', 'cat-a', 1)", (self.store,))
        with self.assertRaisesRegex(sqlite3.IntegrityError, "uncategorized"):
            self.db.execute("DELETE FROM categories WHERE id='cat-a'")
        with self.assertRaisesRegex(sqlite3.IntegrityError, "uncategorized"):
            self.db.execute("UPDATE categories SET is_archived=1 WHERE id='cat-a'")
        # another category is unaffected
        self.db.execute(
            "INSERT INTO categories(id, store_id, name, created_at_utc_us, updated_at_utc_us)"
            " VALUES ('cat-b', ?, 'دسته دوم', 1, 1)", (self.store,))
        self.db.execute("UPDATE categories SET is_archived=1 WHERE id='cat-b'")

    def test_number_bounds_columns_are_optional_and_consistent(self) -> None:
        # min only, max only, both, none: all valid configurations
        self._definition("def-n1", "number", key="n1")
        self.db.execute("UPDATE attribute_definitions SET number_min=100 WHERE id='def-n1'")
        self._definition("def-n2", "number", key="n2")
        self.db.execute("UPDATE attribute_definitions SET number_max=900 WHERE id='def-n2'")
        self._definition("def-n3", "number", key="n3")
        self.db.execute("UPDATE attribute_definitions SET number_min=100, number_max=900 WHERE id='def-n3'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "UPDATE attribute_definitions SET number_min=900, number_max=100 WHERE id='def-n3'")


if __name__ == "__main__":
    unittest.main()
