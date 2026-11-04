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


def apply_migrations(db: sqlite3.Connection) -> None:
    files = sorted(MIGRATIONS.glob("[0-9][0-9][0-9][0-9]_*.sql"))
    if not files:
        raise AssertionError("No executable SQLite migrations found")
    for path in files:
        script = path.read_text(encoding="utf-8")
        db.executescript("BEGIN IMMEDIATE;\n" + script + f"\nINSERT INTO schema_migrations(version, name, applied_at_utc_us) VALUES ({int(path.name[:4])}, '{path.stem}', 0);\nCOMMIT;")
    for path in sorted(SEEDS.glob("[0-9][0-9][0-9][0-9]_*.sql")):
        db.executescript("BEGIN IMMEDIATE;\n" + path.read_text(encoding="utf-8") + "\nCOMMIT;")


class DatabaseSchemaTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.db = connect()
        apply_migrations(cls.db)

    @classmethod
    def tearDownClass(cls) -> None:
        cls.db.close()

    def setUp(self) -> None:
        self.db = connect()
        apply_migrations(self.db)
        self.store = "store-a"
        self.other_store = "store-b"
        self.warehouse = "warehouse-a"
        self.product = "product-a"
        self.db.execute(
            "INSERT INTO stores(id, name, created_at_utc_us, updated_at_utc_us) VALUES (?, ?, 1, 1)",
            (self.store, "فروشگاه آزمایشی"),
        )
        self.db.execute(
            "INSERT INTO stores(id, name, created_at_utc_us, updated_at_utc_us) VALUES (?, ?, 1, 1)",
            (self.other_store, "فروشگاه دوم"),
        )
        self.db.execute(
            "INSERT INTO warehouses(id, store_id, name, is_default, created_at_utc_us, updated_at_utc_us) VALUES (?, ?, ?, 1, 1, 1)",
            (self.warehouse, self.store, "انبار اصلی"),
        )
        self.db.execute(
            """INSERT INTO warehouses(id, store_id, name, is_default, created_at_utc_us, updated_at_utc_us) VALUES ('warehouse-b', ?, 'انبار دوم', 1, 1, 1)""",
            (self.other_store,),
        )
        self.db.execute(
            """INSERT INTO products
               (id, store_id, name, base_unit_id, quantity_precision, created_at_utc_us, updated_at_utc_us)
               VALUES (?, ?, ?, 'unit-piece', 0, 1, 1)""",
            (self.product, self.store, "کالای آزمایشی"),
        )

    def tearDown(self) -> None:
        self.db.close()

    def test_migrations_are_versioned_and_foreign_keys_are_clean(self) -> None:
        versions = self.db.execute("SELECT version FROM schema_migrations ORDER BY version").fetchall()
        self.assertGreaterEqual(len(versions), 8)
        self.assertEqual(self.db.execute("PRAGMA foreign_key_check").fetchall(), [])
        self.assertEqual(self.db.execute("PRAGMA integrity_check").fetchone()[0], "ok")
        self.assertEqual(self.db.execute("SELECT stage FROM modules WHERE module_key='cheques'").fetchone()[0], 1)
        self.assertEqual(self.db.execute("SELECT stage FROM modules WHERE module_key='full_expenses'").fetchone()[0], 2)

    def test_store_scoped_foreign_key_rejects_cross_store_reference(self) -> None:
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO product_warehouse_settings
                   (id, store_id, product_id, warehouse_id, created_at_utc_us, updated_at_utc_us)
                   VALUES ('bad-link', ?, ?, ?, 1, 1)""",
                (self.store, self.product, "warehouse-b"),
            )

    def test_money_columns_reject_fractional_values(self) -> None:
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO product_prices
                   (id, store_id, product_id, price_kind, amount_rial, effective_jy, effective_jm, effective_jd, created_at_utc_us)
                   VALUES ('price-fraction', ?, ?, 'sale_1', 10.5, 1405, 8, 13, 1)""",
                (self.store, self.product),
            )

    def test_document_cannot_be_finalized_without_business_event(self) -> None:
        self.db.execute(
            """INSERT INTO documents
               (id, store_id, document_type, status, document_jy, document_jm, document_jd, created_at_utc_us, updated_at_utc_us)
               VALUES ('doc-draft', ?, 'sale', 'draft', 1405, 8, 13, 1, 1)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE documents SET status='finalized', final_number='S-1' WHERE id='doc-draft'")

    def test_finalized_document_is_immutable(self) -> None:
        self._insert_finalized_document("doc-final", "event-final", "S-1")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE documents SET notes='tampered' WHERE id='doc-final'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM documents WHERE id='doc-final'")

    def test_stock_movement_cannot_make_on_hand_negative(self) -> None:
        self._insert_finalized_document("doc-stock", "event-stock", "S-2")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_movements
                   (id, store_id, business_event_id, product_id, warehouse_id, movement_type, quantity_delta, effective_jy, effective_jm, effective_jd, created_at_utc_us)
                   VALUES ('negative-stock', ?, 'event-stock', ?, ?, 'sale_out', -1, 1405, 8, 13, 2)""",
                (self.store, self.product, self.warehouse),
            )

    def test_stock_movements_are_append_only(self) -> None:
        self._insert_finalized_document("doc-in", "event-in", "P-1")
        self.db.execute(
            """INSERT INTO stock_movements
               (id, store_id, business_event_id, product_id, warehouse_id, movement_type, quantity_delta, effective_jy, effective_jm, effective_jd, created_at_utc_us)
               VALUES ('stock-in', ?, 'event-in', ?, ?, 'purchase_in', 10, 1405, 8, 13, 2)""",
            (self.store, self.product, self.warehouse),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE stock_movements SET quantity_delta=9 WHERE id='stock-in'")

    def test_opening_origin_is_not_supplier_returnable(self) -> None:
        self.db.execute(
            """INSERT INTO business_events
               (id, store_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us)
               VALUES ('event-opening', ?, 'system_adjustment', 'opening-key', 'opening-hash', 1405, 8, 13, 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id, store_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us)
               VALUES ('event-supplier-return', ?, 'system_adjustment', 'return-key', 'return-hash', 1405, 8, 13, 2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id, store_id, business_event_id, product_id, warehouse_id, movement_type, quantity_delta, effective_jy, effective_jm, effective_jd, created_at_utc_us)
               VALUES ('receipt', ?, 'event-opening', ?, ?, 'opening_in', 5, 1405, 8, 13, 2)""",
            (self.store, self.product, self.warehouse),
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id, store_id, business_event_id, product_id, warehouse_id, movement_type, quantity_delta, effective_jy, effective_jm, effective_jd, created_at_utc_us)
               VALUES ('supplier-return-out', ?, 'event-supplier-return', ?, ?, 'supplier_return_out', -1, 1405, 8, 13, 3)""",
            (self.store, self.product, self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_layers
               (id, store_id, product_id, initial_warehouse_id, purchase_document_line_id, origin_kind, received_quantity, created_by_event_id, created_at_utc_us)
               VALUES ('layer-a', ?, ?, ?, NULL, 'opening', 5, 'event-opening', 2)""",
            (self.store, self.product, self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_layer_receipts
               (id, store_id, origin_layer_id, stock_movement_id, created_at_utc_us)
               VALUES ('receipt-link', ?, 'layer-a', 'receipt', 3)""",
            (self.store,),
        )
        # An opening layer is not supplier-returnable.
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO inventory_origin_allocations
                   (id, store_id, origin_layer_id, stock_movement_id, allocation_type, quantity, created_at_utc_us)
                   VALUES ('supplier-return', ?, 'layer-a', 'supplier-return-out', 'supplier_return', 1, 4)""",
                (self.store,),
            )

    def test_posted_journal_must_balance_and_be_immutable(self) -> None:
        self._insert_finalized_document("doc-journal", "event-journal", "S-3")
        self.db.execute(
            """INSERT INTO financial_periods
               (id, store_id, name, start_jy, start_jm, start_jd, end_jy, end_jm, end_jd, status, created_at_utc_us)
               VALUES ('period-a', ?, '1405-08', 1405, 8, 1, 1405, 8, 30, 'open', 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO ledger_accounts
               (id, store_id, account_code, name, account_type, normal_balance, created_at_utc_us, updated_at_utc_us)
               VALUES ('cash-account', ?, '101', 'Cash', 'asset', 'debit', 1, 1),
                      ('sales-account', ?, '401', 'Sales', 'revenue', 'credit', 1, 1)""",
            (self.store, self.store),
        )
        self.db.execute(
            """INSERT INTO account_mapping_versions
               (id, store_id, version_no, effective_jy, effective_jm, effective_jd, created_at_utc_us)
               VALUES ('mapping-version', ?, 1, 1405, 1, 1, 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id, store_id, mapping_version_id, event_type, line_role, ledger_account_id, debit_credit, created_at_utc_us)
               VALUES ('mapping-cash', ?, 'mapping-version', 'document_finalized', 'cash', 'cash-account', 'debit', 1),
                      ('mapping-sales', ?, 'mapping-version', 'document_finalized', 'sales', 'sales-account', 'credit', 1)""",
            (self.store, self.store),
        )
        self.db.execute(
            """INSERT INTO journal_entries
               (id, store_id, business_event_id, financial_period_id, mapping_version_id, status, created_at_utc_us)
               VALUES ('journal-a', ?, 'event-journal', 'period-a', 'mapping-version', 'draft', 2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO journal_lines
               (id, store_id, journal_entry_id, ledger_account_id, debit_rial, credit_rial, line_no, created_at_utc_us, mapping_role)
               VALUES ('jl-1', ?, 'journal-a', 'cash-account', 100, 0, 1, 2, 'cash'),
                      ('jl-2', ?, 'journal-a', 'sales-account', 0, 99, 2, 2, 'sales')""",
            (self.store, self.store),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE journal_entries SET status='posted' WHERE id='journal-a'")
        self.db.execute("UPDATE account_mapping_versions SET status='active' WHERE id='mapping-version'")
        self.db.execute("UPDATE journal_lines SET credit_rial=100 WHERE id='jl-2'")
        self.db.execute("UPDATE journal_entries SET status='posted', posted_at_utc_us=3 WHERE id='journal-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE journal_entries SET status='reversed' WHERE id='journal-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE journal_lines SET debit_rial=99 WHERE id='jl-1'")


    def test_draft_document_cannot_create_stock_movement(self) -> None:
        self.db.execute(
            """INSERT INTO documents
               (id, store_id, document_type, status, document_jy, document_jm, document_jd, created_at_utc_us, updated_at_utc_us)
               VALUES ('doc-draft-stock', ?, 'sale', 'draft', 1405, 8, 13, 1, 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id, store_id, document_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us)
               VALUES ('event-draft-stock', ?, 'doc-draft-stock', 'document_finalized', 'draft-stock-key', 'hash', 1405, 8, 13, 2)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_movements
                   (id, store_id, business_event_id, product_id, warehouse_id, movement_type, quantity_delta, effective_jy, effective_jm, effective_jd, created_at_utc_us)
                   VALUES ('draft-stock', ?, 'event-draft-stock', ?, ?, 'sale_out', -1, 1405, 8, 13, 3)""",
                (self.store, self.product, self.warehouse),
            )

    def test_schema_has_no_unenforceable_polymorphic_reference_columns(self) -> None:
        tables = self.db.execute("SELECT name FROM sqlite_master WHERE type='table'").fetchall()
        forbidden = {"source_type", "source_id", "entity_type", "entity_id"}
        found = set()
        for row in tables:
            columns = self.db.execute(f"PRAGMA table_info('{row['name']}')").fetchall()
            found.update(column["name"] for column in columns if column["name"] in forbidden)
        self.assertEqual(found, set())

    def test_wac_events_are_exact_append_only_and_nonnegative(self) -> None:
        self.db.execute(
            """INSERT INTO stock_cost_pools(id, store_id, pool_key, created_at_utc_us)
               VALUES ('pool-a', ?, 'store-wide', 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id, store_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us)
               VALUES ('event-cost-a', ?, 'system_adjustment', 'cost-a', 'hash-a', 1405, 8, 13, 2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_cost_events
               (id, store_id, cost_pool_id, product_id, business_event_id, event_type, quantity_delta, value_delta_rial, effective_jy, effective_jm, effective_jd, stable_posting_sequence, algorithm_version, created_at_utc_us)
               VALUES ('cost-a', ?, 'pool-a', ?, 'event-cost-a', 'opening_value', 2, 100, 1405, 8, 13, 1, 'wac-schema-v1', 3)""",
            (self.store, self.product),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE stock_cost_events SET value_delta_rial=99 WHERE id='cost-a'")
        self.db.execute(
            """INSERT INTO business_events
               (id, store_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us)
               VALUES ('event-cost-b', ?, 'system_adjustment', 'cost-b', 'hash-b', 1405, 8, 13, 4)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id, store_id, cost_pool_id, product_id, business_event_id, event_type, quantity_delta, value_delta_rial, effective_jy, effective_jm, effective_jd, stable_posting_sequence, algorithm_version, created_at_utc_us)
                   VALUES ('cost-b', ?, 'pool-a', ?, 'event-cost-b', 'negative_adjustment', -3, -150, 1405, 8, 13, 2, 'wac-schema-v1', 5)""",
                (self.store, self.product),
            )

    def test_cash_customer_cannot_have_person_ledger(self) -> None:
        self.db.execute(
            """INSERT INTO persons(id, store_id, person_kind, display_name, created_at_utc_us, updated_at_utc_us)
               VALUES ('cash-person', ?, 'cash_customer', 'مشتری نقدی', 1, 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id, store_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us)
               VALUES ('event-person', ?, 'system_adjustment', 'person-key', 'person-hash', 1405, 8, 13, 2)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO person_ledger_entries
                   (id, store_id, person_id, business_event_id, debit_rial, credit_rial, effective_jy, effective_jm, effective_jd, created_at_utc_us)
                   VALUES ('cash-person-ledger', ?, 'cash-person', 'event-person', 100, 0, 1405, 8, 13, 3)""",
                (self.store,),
            )

    def test_financial_periods_cannot_overlap(self) -> None:
        self.db.execute(
            """INSERT INTO financial_periods
               (id, store_id, name, start_jy, start_jm, start_jd, end_jy, end_jm, end_jd, status, created_at_utc_us)
               VALUES ('period-one', ?, 'فروردین', 1405, 1, 1, 1405, 1, 31, 'open', 1)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO financial_periods
                   (id, store_id, name, start_jy, start_jm, start_jd, end_jy, end_jm, end_jd, status, created_at_utc_us)
                   VALUES ('period-two', ?, 'بازه متداخل', 1405, 1, 20, 1405, 2, 10, 'open', 2)""",
                (self.store,),
            )

    def _insert_finalized_document(self, document_id: str, event_id: str, number: str) -> None:
        self.db.execute(
            """INSERT INTO documents
               (id, store_id, document_type, status, document_jy, document_jm, document_jd, final_number, created_at_utc_us, updated_at_utc_us)
               VALUES (?, ?, 'other', 'draft', 1405, 8, 13, NULL, 1, 1)""",
            (document_id, self.store),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id, store_id, document_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us)
               VALUES (?, ?, ?, 'document_finalized', ?, 'hash', 1405, 8, 13, 2)""",
            (event_id, self.store, document_id, "key-" + event_id),
        )
        self.db.execute(
            """INSERT INTO document_finalization_links
               (id, store_id, document_id, business_event_id, created_at_utc_us)
               VALUES (?, ?, ?, ?, 3)""",
            ("final-link-" + event_id, self.store, document_id, event_id),
        )
        self.db.execute(
            "UPDATE documents SET status='finalized', final_number=?, finalized_event_id=? WHERE id=?",
            (number, event_id, document_id),
        )


if __name__ == "__main__":
    unittest.main(verbosity=2)
