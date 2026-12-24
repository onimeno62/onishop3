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
        self.assertGreaterEqual(len(versions), 11)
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
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM document_finalization_links WHERE document_id='doc-final'")
        self.db.execute(
            """INSERT INTO numbering_sequences
               (id,store_id,document_type,scope_key,next_number,updated_at_utc_us,jalali_year)
               VALUES ('sale-sequence',?,'sale','jalali:1405',1,1,1405)""",
            (self.store,),
        )
        self.db.execute("UPDATE numbering_sequences SET next_number=2 WHERE id='sale-sequence'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE numbering_sequences SET next_number=1 WHERE id='sale-sequence'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM numbering_sequences WHERE id='sale-sequence'")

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
        self.db.execute("UPDATE account_mapping_versions SET status='active',approved_at_utc_us=2 WHERE id='mapping-version'")
        self.db.execute("UPDATE journal_lines SET credit_rial=100 WHERE id='jl-2'")
        self.db.execute("UPDATE journal_entries SET status='posted', posted_at_utc_us=3 WHERE id='journal-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE journal_entries SET status='reversed' WHERE id='journal-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE journal_lines SET debit_rial=99 WHERE id='jl-1'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE ledger_accounts SET name='Changed' WHERE id='cash-account'")


    def test_mapping_activation_requires_approval_single_active_version_and_effective_date(self) -> None:
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('mapping-effective-event',?,'system_adjustment','mapping-effective-key','hash',1405,8,13,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO financial_periods
               (id,store_id,name,start_jy,start_jm,start_jd,end_jy,end_jm,end_jd,status,created_at_utc_us)
               VALUES ('mapping-effective-period',?,'مرداد ۱۴۰۵',1405,8,1,1405,8,30,'open',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO ledger_accounts
               (id,store_id,account_code,name,account_type,normal_balance,created_at_utc_us,updated_at_utc_us)
               VALUES ('mapping-effective-debit',?,'MAP-D','حساب بدهکار','asset','debit',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO ledger_accounts
               (id,store_id,account_code,name,account_type,normal_balance,created_at_utc_us,updated_at_utc_us)
               VALUES ('mapping-effective-credit',?,'MAP-C','حساب بستانکار','revenue','credit',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mapping_versions
               (id,store_id,version_no,effective_jy,effective_jm,effective_jd,status,created_at_utc_us)
               VALUES ('mapping-effective-v1',?,1,1405,9,1,'draft',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id,store_id,mapping_version_id,event_type,line_role,ledger_account_id,debit_credit,created_at_utc_us)
               VALUES ('mapping-effective-v1-debit',?,'mapping-effective-v1','system_adjustment',
                       'adjustment_debit','mapping-effective-debit','debit',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id,store_id,mapping_version_id,event_type,line_role,ledger_account_id,debit_credit,created_at_utc_us)
               VALUES ('mapping-effective-v1-credit',?,'mapping-effective-v1','system_adjustment',
                       'adjustment_credit','mapping-effective-credit','credit',1)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE account_mapping_versions SET status='active' WHERE id='mapping-effective-v1'")
        self.db.execute(
            "UPDATE account_mapping_versions SET status='active',approved_at_utc_us=2 WHERE id='mapping-effective-v1'"
        )
        self.db.execute(
            """INSERT INTO journal_entries
               (id,store_id,business_event_id,financial_period_id,mapping_version_id,status,created_at_utc_us)
               VALUES ('mapping-effective-journal',?,'mapping-effective-event','mapping-effective-period',
                       'mapping-effective-v1','draft',2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO journal_lines
               (id,store_id,journal_entry_id,line_no,ledger_account_id,debit_rial,credit_rial,mapping_role,created_at_utc_us)
               VALUES ('mapping-effective-journal-debit',?,'mapping-effective-journal',1,
                       'mapping-effective-debit',50,0,'adjustment_debit',2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO journal_lines
               (id,store_id,journal_entry_id,line_no,ledger_account_id,debit_rial,credit_rial,mapping_role,created_at_utc_us)
               VALUES ('mapping-effective-journal-credit',?,'mapping-effective-journal',2,
                       'mapping-effective-credit',0,50,'adjustment_credit',2)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "UPDATE journal_entries SET status='posted',posted_at_utc_us=3 WHERE id='mapping-effective-journal'"
            )
        self.db.execute(
            """INSERT INTO account_mapping_versions
               (id,store_id,version_no,effective_jy,effective_jm,effective_jd,status,created_at_utc_us)
               VALUES ('mapping-effective-v2',?,2,1405,8,1,'draft',3)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id,store_id,mapping_version_id,event_type,line_role,ledger_account_id,debit_credit,created_at_utc_us)
               VALUES ('mapping-effective-v2-debit',?,'mapping-effective-v2','system_adjustment',
                       'adjustment_debit','mapping-effective-debit','debit',3)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id,store_id,mapping_version_id,event_type,line_role,ledger_account_id,debit_credit,created_at_utc_us)
               VALUES ('mapping-effective-v2-credit',?,'mapping-effective-v2','system_adjustment',
                       'adjustment_credit','mapping-effective-credit','credit',3)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE account_mapping_versions SET status='active',approved_at_utc_us=4 WHERE id='mapping-effective-v2'")
        self.db.execute(
            "UPDATE account_mapping_versions SET status='retired' WHERE id='mapping-effective-v1'"
        )
        self.db.execute("UPDATE account_mapping_versions SET status='active',approved_at_utc_us=4 WHERE id='mapping-effective-v2'")
        self.db.execute(
            "UPDATE journal_entries SET mapping_version_id='mapping-effective-v2' WHERE id='mapping-effective-journal'"
        )
        self.db.execute(
            "UPDATE journal_entries SET status='posted',posted_at_utc_us=5 WHERE id='mapping-effective-journal'"
        )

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
               (id, store_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, stable_posting_sequence, recorded_at_utc_us)
               VALUES ('event-cost-a', ?, 'system_adjustment', 'cost-a', 'hash-a', 1405, 8, 13, 1, 2)""",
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
               (id, store_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, stable_posting_sequence, recorded_at_utc_us)
               VALUES ('event-cost-b', ?, 'system_adjustment', 'cost-b', 'hash-b', 1405, 8, 13, 2, 4)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id, store_id, cost_pool_id, product_id, business_event_id, event_type, quantity_delta, value_delta_rial, effective_jy, effective_jm, effective_jd, stable_posting_sequence, algorithm_version, created_at_utc_us)
                   VALUES ('cost-b', ?, 'pool-a', ?, 'event-cost-b', 'negative_adjustment', -3, -150, 1405, 8, 13, 2, 'wac-schema-v1', 5)""",
                (self.store, self.product),
            )

    def test_wac_event_order_uses_immutable_store_finalization_sequence(self) -> None:
        self.db.execute(
            """INSERT INTO stock_cost_pools(id,store_id,pool_key,created_at_utc_us)
               VALUES ('ordered-pool',?,'store-wide',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('unordered-event',?,'system_adjustment','unordered-key','hash',1405,8,13,2)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                    effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,created_at_utc_us)
                   VALUES ('unordered-cost',?,'ordered-pool',?,'unordered-event','opening_value',1,100,
                           1405,8,13,1,'wac-v1',2)""",
                (self.store,self.product),
            )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,stable_posting_sequence,recorded_at_utc_us)
               VALUES ('ordered-event-one',?,'system_adjustment','ordered-key-one','hash',1405,8,13,1,2)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                    effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,created_at_utc_us)
                   VALUES ('wrong-sequence-cost',?,'ordered-pool',?,'ordered-event-one','opening_value',1,100,
                           1405,8,13,2,'wac-v1',3)""",
                (self.store,self.product),
            )
        self.db.execute(
            """INSERT INTO stock_cost_events
               (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,created_at_utc_us)
               VALUES ('ordered-cost-one',?,'ordered-pool',?,'ordered-event-one','opening_value',1,100,
                       1405,8,13,1,'wac-v1',3)""",
            (self.store,self.product),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO business_events
                   (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,stable_posting_sequence,recorded_at_utc_us)
                   VALUES ('duplicate-sequence-event',?,'system_adjustment','duplicate-sequence-key','hash',1405,8,13,1,4)""",
                (self.store,),
            )

    def test_backdated_purchase_cost_event_requires_approved_recalculation_preview(self) -> None:
        self.db.execute(
            """INSERT INTO stock_cost_pools(id,store_id,pool_key,created_at_utc_us)
               VALUES ('replay-pool',?,'store-wide',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,stable_posting_sequence,recorded_at_utc_us)
               VALUES ('later-cost-event',?,'system_adjustment','later-cost-key','hash',1405,8,20,1,2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_cost_events
               (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,created_at_utc_us)
               VALUES ('later-cost',?,'replay-pool',?,'later-cost-event','opening_value',2,200,
                       1405,8,20,1,'wac-v1',3)""",
            (self.store,self.product),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,stable_posting_sequence,recorded_at_utc_us)
               VALUES ('backdated-purchase-event',?,'system_adjustment','backdated-purchase-key','hash',1405,8,10,2,4)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                    effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,created_at_utc_us)
                   VALUES ('backdated-cost-no-preview',?,'replay-pool',?,'backdated-purchase-event','purchase_receipt',1,150,
                           1405,8,10,2,'wac-v1',5)""",
                (self.store,self.product),
            )
        self.db.execute(
            """INSERT INTO cost_recalculation_runs
               (id,store_id,cost_pool_id,product_id,status,from_effective_jy,from_effective_jm,from_effective_jd,
                input_checksum,algorithm_version,created_at_utc_us)
               VALUES ('replay-approved',?,'replay-pool',?,'staging',1405,8,10,'checksum-v1','wac-v1',5)""",
            (self.store,self.product),
        )
        self.db.execute(
            "UPDATE cost_recalculation_runs SET status='previewed',preview_json='{\"impact\":\"reviewed\"}' WHERE id='replay-approved'"
        )
        self.db.execute(
            "UPDATE cost_recalculation_runs SET status='approved' WHERE id='replay-approved'"
        )
        self.db.execute(
            """INSERT INTO stock_cost_events
               (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,recalculation_run_id,created_at_utc_us)
               VALUES ('backdated-cost-approved',?,'replay-pool',?,'backdated-purchase-event','purchase_receipt',1,150,
                       1405,8,10,2,'wac-v1','replay-approved',6)""",
            (self.store,self.product),
        )

    def test_supplier_return_wac_event_fails_closed_without_fifo_origin_and_snapshot(self) -> None:
        self.db.execute(
            """INSERT INTO stock_cost_pools(id,store_id,pool_key,created_at_utc_us)
               VALUES ('return-pool',?,'store-wide',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,stable_posting_sequence,recorded_at_utc_us)
               VALUES ('return-cost-event',?,'system_adjustment','return-cost-key','hash',1405,8,13,1,2)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                    effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,created_at_utc_us)
                   VALUES ('return-cost-no-origin',?,'return-pool',?,'return-cost-event','supplier_return',-1,-100,
                           1405,8,13,1,'wac-v1',3)""",
                (self.store,self.product),
            )

    def test_supplier_return_accepts_matching_purchase_origin_and_rejects_future_same_day_snapshot(self) -> None:
        unit_id = self.db.execute("SELECT id FROM units ORDER BY id LIMIT 1").fetchone()["id"]
        self.db.execute(
            """INSERT INTO numbering_sequences
               (id,store_id,document_type,scope_key,next_number,updated_at_utc_us,jalali_year)
               VALUES ('purchase-seq',?,'purchase','jalali:1405',2,1,1405)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO documents
               (id,store_id,document_type,status,document_jy,document_jm,document_jd,
                final_number,warehouse_id,created_at_utc_us,updated_at_utc_us)
               VALUES ('purchase-origin-doc',?,'purchase','draft',1405,8,13,NULL,?,1,1)""",
            (self.store,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO document_number_allocations
               (id,store_id,document_id,numbering_sequence_id,document_type,jalali_year,
                sequence_number,final_number,allocated_at_utc_us)
               VALUES ('purchase-origin-number',?,'purchase-origin-doc','purchase-seq',
                       'purchase',1405,1,'PUR-1405-1',2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO document_lines
               (id,store_id,document_id,line_no,line_type,product_id,description,quantity_scaled,
                quantity_precision_snapshot,unit_id,conversion_numerator,conversion_denominator,
                unit_price_rial,line_total_rial,created_at_utc_us)
               VALUES ('purchase-origin-line',?,'purchase-origin-doc',1,'product',?,'کالای خریداری‌شده',
                       5,0,?,1,1,100,500,2)""",
            (self.store,self.product,unit_id),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,document_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,
                effective_jd,stable_posting_sequence,recorded_at_utc_us)
               VALUES ('purchase-origin-event',?,'purchase-origin-doc','document_finalized',
                       'purchase-origin-key','hash',1405,8,13,1,3)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO document_finalization_links
               (id,store_id,document_id,business_event_id,created_at_utc_us)
               VALUES ('purchase-origin-final-link',?,'purchase-origin-doc','purchase-origin-event',4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO financial_periods
               (id,store_id,name,start_jy,start_jm,start_jd,end_jy,end_jm,end_jd,status,created_at_utc_us)
               VALUES ('purchase-origin-period',?,'سال ۱۴۰۵',1405,1,1,1405,12,29,'open',4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO ledger_accounts
               (id,store_id,account_code,name,account_type,normal_balance,created_at_utc_us,updated_at_utc_us)
               VALUES ('purchase-inventory-account',?,'INV','موجودی کالا','asset','debit',4,4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO ledger_accounts
               (id,store_id,account_code,name,account_type,normal_balance,created_at_utc_us,updated_at_utc_us)
               VALUES ('purchase-payable-account',?,'AP','حساب پرداختنی','liability','credit',4,4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mapping_versions
               (id,store_id,version_no,effective_jy,effective_jm,effective_jd,status,created_at_utc_us)
               VALUES ('purchase-origin-mapping-version',?,1,1405,1,1,'draft',4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id,store_id,mapping_version_id,event_type,line_role,ledger_account_id,debit_credit,created_at_utc_us)
               VALUES ('purchase-origin-map-debit',?,'purchase-origin-mapping-version','document_finalized',
                       'inventory_purchase_debit','purchase-inventory-account','debit',4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id,store_id,mapping_version_id,event_type,line_role,ledger_account_id,debit_credit,created_at_utc_us)
               VALUES ('purchase-origin-map-credit',?,'purchase-origin-mapping-version','document_finalized',
                       'supplier_payable_credit','purchase-payable-account','credit',4)""",
            (self.store,),
        )
        self.db.execute(
            "UPDATE account_mapping_versions SET status='active',approved_at_utc_us=5 WHERE id='purchase-origin-mapping-version'"
        )
        self.db.execute(
            """INSERT INTO journal_entries
               (id,store_id,business_event_id,financial_period_id,mapping_version_id,status,created_at_utc_us)
               VALUES ('purchase-origin-journal',?,'purchase-origin-event','purchase-origin-period',
                       'purchase-origin-mapping-version','draft',5)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO journal_lines
               (id,store_id,journal_entry_id,line_no,ledger_account_id,debit_rial,credit_rial,mapping_role,created_at_utc_us)
               VALUES ('purchase-origin-journal-debit',?,'purchase-origin-journal',1,
                       'purchase-inventory-account',500,0,'inventory_purchase_debit',5)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO journal_lines
               (id,store_id,journal_entry_id,line_no,ledger_account_id,debit_rial,credit_rial,mapping_role,created_at_utc_us)
               VALUES ('purchase-origin-journal-credit',?,'purchase-origin-journal',2,
                       'purchase-payable-account',0,500,'supplier_payable_credit',5)""",
            (self.store,),
        )
        self.db.execute("UPDATE journal_entries SET status='posted',posted_at_utc_us=6 WHERE id='purchase-origin-journal'")
        self.db.execute(
            "UPDATE documents SET status='finalized',final_number='PUR-1405-1',finalized_event_id='purchase-origin-event' WHERE id='purchase-origin-doc'"
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,document_line_id,product_id,warehouse_id,movement_type,
                quantity_delta,effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('purchase-origin-movement',?,'purchase-origin-event','purchase-origin-line',?,
                       ?,'purchase_in',5,1405,8,13,5)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_layers
               (id,store_id,product_id,initial_warehouse_id,purchase_document_line_id,origin_kind,
                received_quantity,created_by_event_id,created_at_utc_us)
               VALUES ('purchase-origin-layer',?,?,?,'purchase-origin-line','purchase',5,
                       'purchase-origin-event',6)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_layer_receipts
               (id,store_id,origin_layer_id,stock_movement_id,created_at_utc_us)
               VALUES ('purchase-origin-receipt',?,'purchase-origin-layer','purchase-origin-movement',7)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_cost_pools(id,store_id,pool_key,created_at_utc_us)
               VALUES ('supplier-return-pool',?,'store-wide',8)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_cost_events
               (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,created_at_utc_us)
               VALUES ('purchase-origin-cost',?,'supplier-return-pool',?,'purchase-origin-event',
                       'purchase_receipt',5,500,1405,8,13,1,'wac-v1',9)""",
            (self.store,self.product),
        )
        self.db.execute(
            """INSERT INTO stock_cost_snapshots
               (id,store_id,cost_pool_id,product_id,through_cost_event_id,quantity_on_hand,
                inventory_value_rial,average_cost_numerator,average_cost_denominator,algorithm_version,created_at_utc_us)
               VALUES ('purchase-origin-snapshot',?,'supplier-return-pool',?,'purchase-origin-cost',
                       5,500,500,5,'wac-v1',10)""",
            (self.store,self.product),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,
                stable_posting_sequence,recorded_at_utc_us)
               VALUES ('supplier-return-event-1',?,'system_adjustment','supplier-return-key-1',
                       'hash',1405,8,13,2,11)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,product_id,warehouse_id,movement_type,quantity_delta,
                effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('supplier-return-movement-1',?,'supplier-return-event-1',?,
                       ?,'supplier_return_out',-1,1405,8,13,12)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_allocations
               (id,store_id,origin_layer_id,stock_movement_id,allocation_type,quantity,created_at_utc_us)
               VALUES ('supplier-return-allocation-1',?,'purchase-origin-layer',
                       'supplier-return-movement-1','supplier_return',1,13)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_cost_events
               (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,
                valuation_snapshot_id,origin_allocation_id,recoverable_tax_reversal_rial,
                allocated_discount_rial,allocated_landed_cost_rial,created_at_utc_us)
               VALUES ('supplier-return-cost-1',?,'supplier-return-pool',?,'supplier-return-event-1',
                       'supplier_return',-1,-100,1405,8,13,2,'wac-v1','purchase-origin-snapshot',
                       'supplier-return-allocation-1',10,5,3,14)""",
            (self.store,self.product),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,
                stable_posting_sequence,recorded_at_utc_us)
               VALUES ('supplier-return-event-2',?,'system_adjustment','supplier-return-key-2',
                       'hash',1405,8,13,3,15)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,product_id,warehouse_id,movement_type,quantity_delta,
                effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('supplier-return-movement-2',?,'supplier-return-event-2',?,
                       ?,'supplier_return_out',-1,1405,8,13,16)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_allocations
               (id,store_id,origin_layer_id,stock_movement_id,allocation_type,quantity,created_at_utc_us)
               VALUES ('supplier-return-allocation-2',?,'purchase-origin-layer',
                       'supplier-return-movement-2','supplier_return',1,17)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO inventory_origin_allocations
                   (id,store_id,origin_layer_id,stock_movement_id,allocation_type,quantity,created_at_utc_us)
                   VALUES ('supplier-return-allocation-overflow',?,'purchase-origin-layer',
                           'supplier-return-movement-2','supplier_return',1,18)""",
                (self.store,),
            )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,
                stable_posting_sequence,recorded_at_utc_us)
               VALUES ('same-day-later-event',?,'system_adjustment','same-day-later-key',
                       'hash',1405,8,13,4,19)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_cost_events
               (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,created_at_utc_us)
               VALUES ('same-day-later-cost',?,'supplier-return-pool',?,'same-day-later-event',
                       'controlled_adjustment',0,0,1405,8,13,4,'wac-v1',20)""",
            (self.store,self.product),
        )
        self.db.execute(
            """INSERT INTO stock_cost_snapshots
               (id,store_id,cost_pool_id,product_id,through_cost_event_id,quantity_on_hand,
                inventory_value_rial,average_cost_numerator,average_cost_denominator,algorithm_version,created_at_utc_us)
               VALUES ('future-same-day-snapshot',?,'supplier-return-pool',?,'same-day-later-cost',
                       4,400,400,4,'wac-v1',21)""",
            (self.store,self.product),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                    effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,
                    valuation_snapshot_id,origin_allocation_id,created_at_utc_us)
                   VALUES ('supplier-return-cost-future',?,'supplier-return-pool',?,'supplier-return-event-2',
                           'supplier_return',-1,-100,1405,8,13,3,'wac-v1','future-same-day-snapshot',
                           'supplier-return-allocation-2',22)""",
                (self.store,self.product),
            )

        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,
                stable_posting_sequence,recorded_at_utc_us)
               VALUES ('supplier-return-mismatch-event',?,'system_adjustment','supplier-return-mismatch-key',
                       'hash',1405,8,13,5,23)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                    effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,
                    valuation_snapshot_id,origin_allocation_id,created_at_utc_us)
                   VALUES ('supplier-return-cost-wrong-event',?,'supplier-return-pool',?,
                           'supplier-return-mismatch-event','supplier_return',-1,-100,1405,8,13,5,
                           'wac-v1','purchase-origin-snapshot','supplier-return-allocation-2',24)""",
                (self.store,self.product),
            )

    def test_positive_adjustment_with_empty_pool_requires_manual_unit_cost_and_reason(self) -> None:
        self.db.execute(
            """INSERT INTO stock_cost_pools(id,store_id,pool_key,created_at_utc_us)
               VALUES ('adjustment-pool',?,'store-wide',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,stable_posting_sequence,recorded_at_utc_us)
               VALUES ('adjustment-cost-event',?,'system_adjustment','adjustment-cost-key','hash',1405,8,13,1,2)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                    effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,created_at_utc_us)
                   VALUES ('adjustment-no-cost',?,'adjustment-pool',?,'adjustment-cost-event','positive_adjustment',2,200,
                           1405,8,13,1,'wac-v1',3)""",
                (self.store,self.product),
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_cost_events
                   (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                    effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,
                    manual_unit_cost_rial,adjustment_reason,created_at_utc_us)
                   VALUES ('adjustment-manual-cost',?,'adjustment-pool',?,'adjustment-cost-event','positive_adjustment',2,200,
                           1405,8,13,1,'wac-v1',100,'شمارش موجودی',4)""",
                (self.store,self.product),
            )
        self.db.execute(
            """INSERT INTO financial_periods
               (id,store_id,name,start_jy,start_jm,start_jd,end_jy,end_jm,end_jd,status,created_at_utc_us)
               VALUES ('adjustment-period',?,'سال ۱۴۰۵',1405,1,1,1405,12,29,'open',4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO ledger_accounts
               (id,store_id,account_code,name,account_type,normal_balance,created_at_utc_us,updated_at_utc_us)
               VALUES ('adjustment-inventory-account',?,'ADJ-INV','موجودی کالا','asset','debit',4,4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO ledger_accounts
               (id,store_id,account_code,name,account_type,normal_balance,created_at_utc_us,updated_at_utc_us)
               VALUES ('adjustment-gain-account',?,'ADJ-GAIN','سود تعدیل موجودی','revenue','credit',4,4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mapping_versions
               (id,store_id,version_no,effective_jy,effective_jm,effective_jd,status,created_at_utc_us)
               VALUES ('adjustment-mapping-version',?,1,1405,1,1,'draft',4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id,store_id,mapping_version_id,event_type,line_role,ledger_account_id,debit_credit,created_at_utc_us)
               VALUES ('adjustment-map-debit',?,'adjustment-mapping-version','system_adjustment',
                       'inventory_adjustment_debit','adjustment-inventory-account','debit',4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id,store_id,mapping_version_id,event_type,line_role,ledger_account_id,debit_credit,created_at_utc_us)
               VALUES ('adjustment-map-credit',?,'adjustment-mapping-version','system_adjustment',
                       'adjustment_gain_credit','adjustment-gain-account','credit',4)""",
            (self.store,),
        )
        self.db.execute(
            "UPDATE account_mapping_versions SET status='active',approved_at_utc_us=5 WHERE id='adjustment-mapping-version'"
        )
        self.db.execute(
            """INSERT INTO journal_entries
               (id,store_id,business_event_id,financial_period_id,mapping_version_id,status,created_at_utc_us)
               VALUES ('adjustment-journal',?,'adjustment-cost-event','adjustment-period',
                       'adjustment-mapping-version','draft',5)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO journal_lines
               (id,store_id,journal_entry_id,line_no,ledger_account_id,debit_rial,credit_rial,mapping_role,created_at_utc_us)
               VALUES ('adjustment-journal-debit',?,'adjustment-journal',1,
                       'adjustment-inventory-account',200,0,'inventory_adjustment_debit',5)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO journal_lines
               (id,store_id,journal_entry_id,line_no,ledger_account_id,debit_rial,credit_rial,mapping_role,created_at_utc_us)
               VALUES ('adjustment-journal-credit',?,'adjustment-journal',2,
                       'adjustment-gain-account',0,200,'adjustment_gain_credit',5)""",
            (self.store,),
        )
        self.db.execute("UPDATE journal_entries SET status='posted',posted_at_utc_us=6 WHERE id='adjustment-journal'")
        self.db.execute(
            """INSERT INTO stock_cost_events
               (id,store_id,cost_pool_id,product_id,business_event_id,event_type,quantity_delta,value_delta_rial,
                effective_jy,effective_jm,effective_jd,stable_posting_sequence,algorithm_version,
                manual_unit_cost_rial,adjustment_reason,created_at_utc_us)
               VALUES ('adjustment-manual-cost',?,'adjustment-pool',?,'adjustment-cost-event','positive_adjustment',2,200,
                       1405,8,13,1,'wac-v1',100,'شمارش موجودی',7)""",
            (self.store,self.product),
        )

    def test_wac_recalculation_must_start_staging_and_approved_preview_is_immutable(self) -> None:
        self.db.execute(
            """INSERT INTO stock_cost_pools(id,store_id,pool_key,created_at_utc_us)
               VALUES ('run-pool',?,'store-wide',1)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO cost_recalculation_runs
                   (id,store_id,cost_pool_id,product_id,status,from_effective_jy,from_effective_jm,from_effective_jd,
                    input_checksum,algorithm_version,preview_json,created_at_utc_us)
                   VALUES ('run-direct-approved',?,'run-pool',?,'approved',1405,8,1,'checksum','wac-v1',
                           '{"impact":"not reviewed"}',2)""",
                (self.store,self.product),
            )
        self.db.execute(
            """INSERT INTO cost_recalculation_runs
               (id,store_id,cost_pool_id,product_id,status,from_effective_jy,from_effective_jm,from_effective_jd,
                input_checksum,algorithm_version,created_at_utc_us)
               VALUES ('run-staged',?,'run-pool',?,'staging',1405,8,1,'checksum','wac-v1',2)""",
            (self.store,self.product),
        )
        self.db.execute(
            "UPDATE cost_recalculation_runs SET status='previewed',preview_json='{\"impact\":\"reviewed\"}' WHERE id='run-staged'"
        )
        self.db.execute("UPDATE cost_recalculation_runs SET status='approved' WHERE id='run-staged'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "UPDATE cost_recalculation_runs SET preview_json='{\"impact\":\"changed\"}' WHERE id='run-staged'"
            )

    def test_document_number_uniqueness_is_scoped_by_type_and_jalali_year(self) -> None:
        self.db.execute(
            """INSERT INTO documents
               (id,store_id,document_type,status,document_jy,document_jm,document_jd,created_at_utc_us,updated_at_utc_us)
               VALUES ('scope-sale',?,'sale','draft',1405,8,13,1,1),
                      ('scope-purchase',?,'purchase','draft',1405,8,13,1,1)""",
            (self.store,self.store),
        )
        self.db.execute(
            """INSERT INTO numbering_sequences
               (id,store_id,document_type,scope_key,next_number,updated_at_utc_us,jalali_year)
               VALUES ('scope-sale-seq',?,'sale','jalali:1405',1,1,1405),
                      ('scope-purchase-seq',?,'purchase','jalali:1405',1,1,1405)""",
            (self.store,self.store),
        )
        self.db.execute("UPDATE numbering_sequences SET next_number=2 WHERE id='scope-sale-seq'")
        self.db.execute("UPDATE numbering_sequences SET next_number=2 WHERE id='scope-purchase-seq'")
        self.db.execute(
            """INSERT INTO document_number_allocations
               (id,store_id,document_id,numbering_sequence_id,document_type,jalali_year,sequence_number,final_number,allocated_at_utc_us)
               VALUES ('scope-sale-allocation',?,'scope-sale','scope-sale-seq','sale',1405,1,'1',2),
                      ('scope-purchase-allocation',?,'scope-purchase','scope-purchase-seq','purchase',1405,1,'1',2)""",
            (self.store,self.store),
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


    def test_split_payment_settlement_and_obligation_views(self) -> None:
        self.db.execute(
            """INSERT INTO persons(id, store_id, display_name, created_at_utc_us, updated_at_utc_us)
               VALUES ('person-a', ?, 'مشتری', 1, 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO financial_accounts
               (id, store_id, account_code, display_name, account_kind, created_at_utc_us, updated_at_utc_us)
               VALUES ('cash-fa', ?, 'CASH', 'صندوق', 'cashbox', 1, 1),
                      ('clearing-fa', ?, 'CARD-CLEAR', 'وجوه کارت‌خوان', 'card_clearing', 1, 1)""",
            (self.store, self.store),
        )
        self.db.execute(
            """INSERT INTO cashboxes(id, store_id, financial_account_id, name, is_default, created_at_utc_us)
               VALUES ('cashbox-a', ?, 'cash-fa', 'صندوق اصلی', 1, 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO card_terminals
               (id, store_id, clearing_financial_account_id, terminal_name, is_active, created_at_utc_us)
               VALUES ('terminal-a', ?, 'clearing-fa', 'پایانه ۱', 1, 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payments
               (id, store_id, person_id, direction, payment_jy, payment_jm, payment_jd, amount_rial, status, idempotency_key, payload_hash, created_at_utc_us)
               VALUES ('payment-a', ?, 'person-a', 'in', 1405, 8, 13, 100, 'draft', 'payment-key', 'payment-hash', 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO obligations
               (id, store_id, person_id, obligation_kind, direction, original_amount_rial, status, created_at_utc_us)
               VALUES ('obligation-a', ?, 'person-a', 'receivable', 'person_owes_store', 100, 'open', 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_components
               (id, store_id, payment_id, line_no, instrument_type, financial_account_id, amount_rial, status, created_at_utc_us)
               VALUES ('component-cash', ?, 'payment-a', 1, 'cash', 'cash-fa', 60, 'confirmed', 2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_components
               (id, store_id, payment_id, line_no, instrument_type, financial_account_id, card_terminal_id, amount_rial, status, created_at_utc_us)
               VALUES ('component-card', ?, 'payment-a', 2, 'card_terminal', 'clearing-fa', 'terminal-a', 40, 'confirmed', 2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_allocations
               (id, store_id, payment_component_id, obligation_id, amount_rial, allocation_order, created_at_utc_us)
               VALUES ('allocation-cash', ?, 'component-cash', 'obligation-a', 60, 1, 3),
                      ('allocation-card', ?, 'component-card', 'obligation-a', 40, 2, 3)""",
            (self.store, self.store),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id, store_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us)
               VALUES ('payment-event', ?, 'payment_confirmed', 'payment-event-key', 'payment-event-hash', 1405, 8, 13, 4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_confirmation_links
               (id, store_id, payment_id, business_event_id, created_at_utc_us)
               VALUES ('payment-confirm-link', ?, 'payment-a', 'payment-event', 4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO financial_periods
               (id, store_id, name, start_jy, start_jm, start_jd, end_jy, end_jm, end_jd, status, created_at_utc_us)
               VALUES ('payment-period', ?, '1405-08', 1405, 8, 1, 1405, 8, 30, 'open', 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO ledger_accounts
               (id, store_id, account_code, name, account_type, normal_balance, created_at_utc_us, updated_at_utc_us)
               VALUES ('payment-cash-account', ?, '101', 'Cash', 'asset', 'debit', 1, 1),
                      ('payment-receivable-account', ?, '110', 'Receivable', 'asset', 'debit', 1, 1)""",
            (self.store, self.store),
        )
        self.db.execute(
            """INSERT INTO account_mapping_versions
               (id, store_id, version_no, effective_jy, effective_jm, effective_jd, status, created_at_utc_us)
               VALUES ('payment-mapping-version', ?, 1, 1405, 1, 1, 'draft', 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id, store_id, mapping_version_id, event_type, line_role, ledger_account_id, debit_credit, created_at_utc_us)
               VALUES ('payment-map-cash', ?, 'payment-mapping-version', 'payment_confirmed', 'cash', 'payment-cash-account', 'debit', 1),
                      ('payment-map-ar', ?, 'payment-mapping-version', 'payment_confirmed', 'receivable', 'payment-receivable-account', 'credit', 1)""",
            (self.store, self.store),
        )
        self.db.execute("UPDATE account_mapping_versions SET status='active',approved_at_utc_us=2 WHERE id='payment-mapping-version'")
        self.db.execute(
            """INSERT INTO journal_entries
               (id, store_id, business_event_id, financial_period_id, mapping_version_id, status, created_at_utc_us)
               VALUES ('payment-journal', ?, 'payment-event', 'payment-period', 'payment-mapping-version', 'draft', 5)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO journal_lines
               (id, store_id, journal_entry_id, line_no, ledger_account_id, debit_rial, credit_rial, created_at_utc_us, mapping_role)
               VALUES ('payment-jl-cash', ?, 'payment-journal', 1, 'payment-cash-account', 100, 0, 5, 'cash'),
                      ('payment-jl-ar', ?, 'payment-journal', 2, 'payment-receivable-account', 0, 100, 5, 'receivable')""",
            (self.store, self.store),
        )
        self.db.execute("UPDATE journal_entries SET status='posted', posted_at_utc_us=6 WHERE id='payment-journal'")
        self.db.execute(
            """INSERT INTO financial_account_movements
               (id, store_id, business_event_id, financial_account_id, payment_component_id, amount_delta_rial, created_at_utc_us)
               VALUES ('cash-movement', ?, 'payment-event', 'cash-fa', 'component-cash', 60, 6),
                      ('card-movement', ?, 'payment-event', 'clearing-fa', 'component-card', 40, 6)""",
            (self.store, self.store),
        )
        self.db.execute(
            """INSERT INTO person_ledger_entries
               (id, store_id, person_id, business_event_id, obligation_id, debit_rial, credit_rial, effective_jy, effective_jm, effective_jd, created_at_utc_us)
               VALUES ('person-payment-entry', ?, 'person-a', 'payment-event', 'obligation-a', 0, 100, 1405, 8, 13, 6)""",
            (self.store,),
        )
        self.db.execute(
            "UPDATE payments SET status='confirmed', confirmed_event_id='payment-event' WHERE id='payment-a'"
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM payment_confirmation_links WHERE payment_id='payment-a'")
        balances = self.db.execute(
            "SELECT financial_account_id,balance_rial FROM v_financial_account_balances ORDER BY financial_account_id"
        ).fetchall()
        self.assertEqual([(r[0], r[1]) for r in balances], [('cash-fa', 60), ('clearing-fa', 40)])
        obligation = self.db.execute(
            "SELECT allocated_rial,remaining_rial FROM v_obligation_balances WHERE obligation_id='obligation-a'"
        ).fetchone()
        self.assertEqual((obligation[0], obligation[1]), (100, 0))

    def test_cashbox_rejects_negative_balance(self) -> None:
        self.db.execute(
            """INSERT INTO financial_accounts
               (id, store_id, account_code, display_name, account_kind, created_at_utc_us, updated_at_utc_us)
               VALUES ('cash-negative-fa', ?, 'CASH-NEG', 'صندوق', 'cashbox', 1, 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO cashboxes(id, store_id, financial_account_id, name, created_at_utc_us)
               VALUES ('cash-negative', ?, 'cash-negative-fa', 'صندوق آزمایش', 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id, store_id, event_type, idempotency_key, payload_hash, effective_jy, effective_jm, effective_jd, recorded_at_utc_us)
               VALUES ('cash-out-event', ?, 'system_adjustment', 'cash-out-key', 'cash-out-hash', 1405, 8, 13, 2)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO financial_account_movements
                   (id, store_id, business_event_id, financial_account_id, amount_delta_rial, created_at_utc_us)
                   VALUES ('cash-out', ?, 'cash-out-event', 'cash-negative-fa', -1, 3)""",
                (self.store,),
            )


    def test_fifo_origin_return_cap_is_independent_from_other_stock(self) -> None:
        self.db.execute(
            """INSERT INTO documents
               (id, store_id, document_type, status, document_jy, document_jm, document_jd, total_rial, created_at_utc_us, updated_at_utc_us)
               VALUES ('purchase-doc', ?, 'purchase', 'draft', 1405, 8, 13, 500, 1, 1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO purchase_document_details(document_id,store_id)
               VALUES ('purchase-doc', ?)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO document_lines
               (id,store_id,document_id,line_no,line_type,product_id,description,quantity_scaled,quantity_precision_snapshot,unit_id,conversion_numerator,conversion_denominator,unit_price_rial,line_total_rial,created_at_utc_us)
               VALUES ('purchase-line',?,'purchase-doc',1,'product',?,'کالای خریداری‌شده',5,0,'unit-piece',1,1,100,500,1)""",
            (self.store, self.product),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,document_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('purchase-event',?,'purchase-doc','document_finalized','purchase-key','purchase-hash',1405,8,13,2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO document_finalization_links
               (id,store_id,document_id,business_event_id,created_at_utc_us)
               VALUES ('purchase-final-link',?,'purchase-doc','purchase-event',3)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO financial_periods
               (id,store_id,name,start_jy,start_jm,start_jd,end_jy,end_jm,end_jd,status,created_at_utc_us)
               VALUES ('purchase-period',?,'1405-08',1405,8,1,1405,8,30,'open',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO ledger_accounts
               (id,store_id,account_code,name,account_type,normal_balance,created_at_utc_us,updated_at_utc_us)
               VALUES ('inventory-ledger',?,'130','Inventory','asset','debit',1,1),
                      ('payable-ledger',?,'210','Payables','liability','credit',1,1)""",
            (self.store,self.store),
        )
        self.db.execute(
            """INSERT INTO account_mapping_versions
               (id,store_id,version_no,effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('purchase-mapping',?,1,1405,1,1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO account_mappings
               (id,store_id,mapping_version_id,event_type,line_role,ledger_account_id,debit_credit,created_at_utc_us)
               VALUES ('purchase-map-inventory',?,'purchase-mapping','document_finalized','inventory','inventory-ledger','debit',1),
                      ('purchase-map-payable',?,'purchase-mapping','document_finalized','payable','payable-ledger','credit',1)""",
            (self.store,self.store),
        )
        self.db.execute("UPDATE account_mapping_versions SET status='active',approved_at_utc_us=2 WHERE id='purchase-mapping'")
        self.db.execute(
            """INSERT INTO journal_entries
               (id,store_id,business_event_id,financial_period_id,mapping_version_id,status,created_at_utc_us)
               VALUES ('purchase-journal',?,'purchase-event','purchase-period','purchase-mapping','draft',3)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO journal_lines
               (id,store_id,journal_entry_id,line_no,ledger_account_id,debit_rial,credit_rial,created_at_utc_us,mapping_role)
               VALUES ('purchase-jl-inventory',?,'purchase-journal',1,'inventory-ledger',500,0,3,'inventory'),
                      ('purchase-jl-payable',?,'purchase-journal',2,'payable-ledger',0,500,3,'payable')""",
            (self.store,self.store),
        )
        self.db.execute("UPDATE journal_entries SET status='posted',posted_at_utc_us=4 WHERE id='purchase-journal'")
        self.db.execute(
            """INSERT INTO numbering_sequences
               (id,store_id,document_type,scope_key,next_number,updated_at_utc_us,jalali_year)
               VALUES ('purchase-sequence',?,'purchase','jalali:1405',1,3,1405)""",
            (self.store,),
        )
        self.db.execute("UPDATE numbering_sequences SET next_number=2 WHERE id='purchase-sequence'")
        self.db.execute(
            """INSERT INTO document_number_allocations
               (id,store_id,document_id,numbering_sequence_id,document_type,jalali_year,sequence_number,final_number,allocated_at_utc_us)
               VALUES ('purchase-number-allocation',?,'purchase-doc','purchase-sequence','purchase',1405,1,'P-1',4)""",
            (self.store,),
        )
        self.db.execute(
            "UPDATE documents SET status='finalized',final_number='P-1',finalized_event_id='purchase-event' WHERE id='purchase-doc'"
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,document_line_id,product_id,warehouse_id,movement_type,quantity_delta,effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('purchase-receipt',?,'purchase-event','purchase-line',?,?,'purchase_in',5,1405,8,13,5)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_layers
               (id,store_id,product_id,initial_warehouse_id,purchase_document_line_id,origin_kind,received_quantity,created_by_event_id,created_at_utc_us)
               VALUES ('purchase-layer',?,?,?,'purchase-line','purchase',5,'purchase-event',5)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_layer_receipts
               (id,store_id,origin_layer_id,stock_movement_id,created_at_utc_us)
               VALUES ('purchase-layer-receipt',?,'purchase-layer','purchase-receipt',6)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('opening-event',?,'system_adjustment','opening-stock-key','hash',1405,8,13,7)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,product_id,warehouse_id,movement_type,quantity_delta,effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('opening-receipt',?,'opening-event',?,?,'opening_in',5,1405,8,13,8)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_layers
               (id,store_id,product_id,initial_warehouse_id,purchase_document_line_id,origin_kind,received_quantity,created_by_event_id,created_at_utc_us)
               VALUES ('opening-layer',?,?,?,NULL,'opening',5,'opening-event',8)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_layer_receipts
               (id,store_id,origin_layer_id,stock_movement_id,created_at_utc_us)
               VALUES ('opening-layer-receipt',?,'opening-layer','opening-receipt',9)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('sale-event',?,'system_adjustment','sale-origin-key','hash',1405,8,13,10)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,product_id,warehouse_id,movement_type,quantity_delta,effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('sale-out',?,'sale-event',?,?,'sale_out',-3,1405,8,13,11)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_allocations
               (id,store_id,origin_layer_id,stock_movement_id,allocation_type,quantity,created_at_utc_us)
               VALUES ('sale-consumption',?,'purchase-layer','sale-out','consumption',3,12)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('supplier-return-event',?,'system_adjustment','supplier-return-key','hash',1405,8,13,13)""",
            (self.store,),
        )
        self.db.execute("SAVEPOINT supplier_return_attempt")
        self.db.execute(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,product_id,warehouse_id,movement_type,quantity_delta,effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('supplier-return-too-large',?,'supplier-return-event',?,?,'supplier_return_out',-3,1405,8,13,14)""",
            (self.store,self.product,self.warehouse),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO inventory_origin_allocations
                   (id,store_id,origin_layer_id,stock_movement_id,allocation_type,quantity,created_at_utc_us)
                   VALUES ('supplier-return-too-large-allocation',?,'purchase-layer','supplier-return-too-large','supplier_return',3,15)""",
                (self.store,),
            )
        self.db.execute("ROLLBACK TO supplier_return_attempt")
        self.db.execute("RELEASE supplier_return_attempt")
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('sales-return-event',?,'system_adjustment','sales-return-key','hash',1405,8,13,16)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,product_id,warehouse_id,movement_type,quantity_delta,effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('sales-return-in',?,'sales-return-event',?,?,'sales_return_in',2,1405,8,13,17)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_allocations
               (id,store_id,origin_layer_id,stock_movement_id,allocation_type,related_allocation_id,quantity,created_at_utc_us)
               VALUES ('sales-return-restore',?,'purchase-layer','sales-return-in','sales_return_restore','sale-consumption',2,18)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,product_id,warehouse_id,movement_type,quantity_delta,effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES ('supplier-return-allowed',?,'supplier-return-event',?,?,'supplier_return_out',-3,1405,8,13,19)""",
            (self.store,self.product,self.warehouse),
        )
        self.db.execute(
            """INSERT INTO inventory_origin_allocations
               (id,store_id,origin_layer_id,stock_movement_id,allocation_type,quantity,created_at_utc_us)
               VALUES ('supplier-return-allowed-allocation',?,'purchase-layer','supplier-return-allowed','supplier_return',3,20)""",
            (self.store,),
        )
        remaining = self.db.execute(
            "SELECT remaining_origin_quantity FROM v_inventory_origin_remaining WHERE origin_layer_id='purchase-layer'"
        ).fetchone()[0]
        self.assertEqual(remaining, 1)


    def test_financial_document_requires_posted_journal(self) -> None:
        self.db.execute(
            """INSERT INTO documents
               (id,store_id,document_type,status,document_jy,document_jm,document_jd,created_at_utc_us,updated_at_utc_us)
               VALUES ('sale-no-journal',?,'sale','draft',1405,8,13,1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,document_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('sale-no-journal-event',?,'sale-no-journal','document_finalized','sale-no-journal-key','hash',1405,8,13,2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO document_finalization_links
               (id,store_id,document_id,business_event_id,created_at_utc_us)
               VALUES ('sale-no-journal-link',?,'sale-no-journal','sale-no-journal-event',3)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """UPDATE documents SET status='finalized',final_number='S-99',finalized_event_id='sale-no-journal-event'
                   WHERE id='sale-no-journal'"""
            )

    def test_cheque_component_requires_explicit_link_and_lifecycle_event(self) -> None:
        self.db.execute(
            """INSERT INTO persons(id,store_id,display_name,created_at_utc_us,updated_at_utc_us)
               VALUES ('cheque-person',?,'تأمین‌کننده',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO financial_accounts
               (id,store_id,account_code,display_name,account_kind,created_at_utc_us,updated_at_utc_us)
               VALUES ('cheques-fa',?,'CHQ-REC','چک‌های دریافتنی','cheques_receivable',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payments
               (id,store_id,person_id,direction,payment_jy,payment_jm,payment_jd,amount_rial,status,idempotency_key,payload_hash,created_at_utc_us)
               VALUES ('cheque-payment',?,'cheque-person','in',1405,8,13,500,'draft','cheque-payment-key','hash',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_components
               (id,store_id,payment_id,line_no,instrument_type,financial_account_id,amount_rial,status,created_at_utc_us)
               VALUES ('cheque-component',?,'cheque-payment',1,'cheque','cheques-fa',500,'pending',2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO cheques
               (id,store_id,direction,person_id,source_payment_component_id,cheque_number,bank_name,amount_rial,due_jy,due_jm,due_jd,status,created_at_utc_us)
               VALUES ('cheque-a',?,'received','cheque-person','cheque-component','123456','بانک آزمایشی',500,1405,9,1,'pending',3)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_component_cheque_links
               (id,store_id,payment_component_id,cheque_id,created_at_utc_us)
               VALUES ('cheque-link',?,'cheque-component','cheque-a',4)""",
            (self.store,),
        )
        self.db.execute("UPDATE payment_components SET cheque_id='cheque-a' WHERE id='cheque-component'")
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('cheque-collected-event',?,'cheque_status_changed','cheque-collected-key','hash',1405,9,1,5)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO cheque_events
               (id,store_id,cheque_id,business_event_id,event_type,event_jy,event_jm,event_jd,created_at_utc_us)
               VALUES ('cheque-collected-history',?,'cheque-a','cheque-collected-event','collected',1405,9,1,6)""",
            (self.store,),
        )
        self.db.execute("UPDATE cheques SET status='collected' WHERE id='cheque-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM payment_component_cheque_links WHERE cheque_id='cheque-a'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE cheque_events SET reason='edited' WHERE id='cheque-collected-history'")

    def test_cross_platform_safe_integer_bounds_reject_unsafe_quantity_and_money(self) -> None:
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('range-event',?,'system_adjustment','range-event-key','hash',1405,8,13,1)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO stock_movements
                   (id,store_id,business_event_id,product_id,warehouse_id,movement_type,quantity_delta,effective_jy,effective_jm,effective_jd,created_at_utc_us)
                   VALUES ('unsafe-quantity',?,'range-event',?,?,'adjustment_in',9007199254740992,1405,8,13,2)""",
                (self.store,self.product,self.warehouse),
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO payments
                   (id,store_id,direction,payment_jy,payment_jm,payment_jd,amount_rial,status,idempotency_key,payload_hash,created_at_utc_us)
                   VALUES ('unsafe-money',?,'in',1405,8,13,9007199254740992,'draft','unsafe-money-key','hash',1)""",
                (self.store,),
            )

    def test_payment_allocation_rejects_wrong_direction_and_non_oldest_due_first(self) -> None:
        self.db.execute(
            """INSERT INTO persons(id,store_id,display_name,created_at_utc_us,updated_at_utc_us)
               VALUES ('allocation-person',?,'مشتری',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO financial_accounts
               (id,store_id,account_code,display_name,account_kind,created_at_utc_us,updated_at_utc_us)
               VALUES ('allocation-cash',?,'CASH-ALLOC','صندوق','cashbox',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO cashboxes(id,store_id,financial_account_id,name,is_default,created_at_utc_us)
               VALUES ('allocation-cashbox',?,'allocation-cash','صندوق',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payments
               (id,store_id,person_id,direction,payment_jy,payment_jm,payment_jd,amount_rial,status,idempotency_key,payload_hash,created_at_utc_us)
               VALUES ('allocation-payment',?,'allocation-person','in',1405,8,13,300,'draft','allocation-payment-key','hash',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_components
               (id,store_id,payment_id,line_no,instrument_type,financial_account_id,amount_rial,status,created_at_utc_us)
               VALUES ('allocation-component',?,'allocation-payment',1,'cash','allocation-cash',300,'pending',2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO obligations
               (id,store_id,person_id,obligation_kind,direction,original_amount_rial,due_jy,due_jm,due_jd,status,created_at_utc_us)
               VALUES ('oldest-obligation',?,'allocation-person','receivable','person_owes_store',100,1405,7,1,'open',10),
                      ('newer-obligation',?,'allocation-person','receivable','person_owes_store',100,1405,8,1,'open',11),
                      ('wrong-direction-obligation',?,'allocation-person','payable','store_owes_person',100,1405,6,1,'open',9)""",
            (self.store,self.store,self.store),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO payment_allocations
                   (id,store_id,payment_component_id,obligation_id,amount_rial,allocation_order,created_at_utc_us)
                   VALUES ('wrong-direction-allocation',?,'allocation-component','wrong-direction-obligation',50,1,3)""",
                (self.store,),
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO payment_allocations
                   (id,store_id,payment_component_id,obligation_id,amount_rial,allocation_order,created_at_utc_us)
                   VALUES ('newer-first-allocation',?,'allocation-component','newer-obligation',50,1,3)""",
                (self.store,),
            )
        self.db.execute(
            """INSERT INTO payment_allocations
               (id,store_id,payment_component_id,obligation_id,amount_rial,allocation_order,created_at_utc_us)
               VALUES ('oldest-first-allocation',?,'allocation-component','oldest-obligation',100,1,4)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_allocations
               (id,store_id,payment_component_id,obligation_id,amount_rial,allocation_order,created_at_utc_us)
               VALUES ('newer-second-allocation',?,'allocation-component','newer-obligation',100,2,5)""",
            (self.store,),
        )

    def test_payment_allocations_and_confirmed_components_are_immutable(self) -> None:
        self.db.execute(
            """INSERT INTO persons(id,store_id,display_name,created_at_utc_us,updated_at_utc_us)
               VALUES ('immutable-payment-person',?,'مشتری',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO financial_accounts
               (id,store_id,account_code,display_name,account_kind,created_at_utc_us,updated_at_utc_us)
               VALUES ('immutable-payment-cash',?,'CASH-IMM','صندوق','cashbox',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO cashboxes(id,store_id,financial_account_id,name,is_default,created_at_utc_us)
               VALUES ('immutable-payment-cashbox',?,'immutable-payment-cash','صندوق',1,1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payments
               (id,store_id,person_id,direction,payment_jy,payment_jm,payment_jd,amount_rial,status,
                idempotency_key,payload_hash,created_at_utc_us)
               VALUES ('immutable-payment',?,'immutable-payment-person','in',1405,8,13,300,'draft',
                       'immutable-payment-key','hash',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_components
               (id,store_id,payment_id,line_no,instrument_type,financial_account_id,amount_rial,status,created_at_utc_us)
               VALUES ('immutable-component',?,'immutable-payment',1,'cash','immutable-payment-cash',300,'pending',2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO obligations
               (id,store_id,person_id,obligation_kind,direction,original_amount_rial,due_jy,due_jm,due_jd,status,created_at_utc_us)
               VALUES ('immutable-obligation',?,'immutable-payment-person','receivable','person_owes_store',
                       300,1405,8,1,'open',3)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_allocations
               (id,store_id,payment_component_id,obligation_id,amount_rial,allocation_order,created_at_utc_us)
               VALUES ('immutable-allocation',?,'immutable-component','immutable-obligation',100,1,4)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "UPDATE payment_allocations SET amount_rial=90 WHERE id='immutable-allocation'"
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM payment_allocations WHERE id='immutable-allocation'")

        # Seed a persisted confirmed row to isolate the component immutability guards.
        self.db.execute(
            """INSERT INTO payments
               (id,store_id,person_id,direction,payment_jy,payment_jm,payment_jd,amount_rial,status,
                idempotency_key,payload_hash,created_at_utc_us)
               VALUES ('confirmed-parent',?,'immutable-payment-person','in',1405,8,13,10,'confirmed',
                       'confirmed-parent-key','hash',5)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_components
               (id,store_id,payment_id,line_no,instrument_type,financial_account_id,amount_rial,status,created_at_utc_us)
               VALUES ('confirmed-component',?,'confirmed-parent',1,'cash','immutable-payment-cash',10,'confirmed',6)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "UPDATE payment_components SET instrument_reference='tampered' WHERE id='confirmed-component'"
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM payment_components WHERE id='confirmed-component'")

    def test_generic_chart_templates_are_seeded_without_assumed_tax_behavior(self) -> None:
        accounts = self.db.execute(
            "SELECT account_code,account_type,normal_balance FROM chart_account_templates"
        ).fetchall()
        self.assertGreaterEqual(len(accounts), 15)
        codes = {row["account_code"] for row in accounts}
        self.assertTrue({"1000","1050","1100","2000","4000","5000"}.issubset(codes))
        mappings = self.db.execute("SELECT event_type,line_role,account_code FROM chart_mapping_templates").fetchall()
        self.assertGreaterEqual(len(mappings), 10)
        self.assertFalse(any("tax" in row["line_role"].lower() for row in mappings))

    def test_generic_chart_template_v2_covers_approved_cheque_policies_and_transfer(self) -> None:
        accounts = {
            row["account_code"]: (row["account_type"], row["normal_balance"], row["parent_account_code"])
            for row in self.db.execute(
                "SELECT account_code,account_type,normal_balance,parent_account_code "
                "FROM chart_account_templates WHERE template_version=2"
            ).fetchall()
        }
        self.assertIn("2030", accounts)
        self.assertEqual(accounts["2030"], ("liability", "credit", "2000"))
        self.assertIn("1060", accounts)
        self.assertEqual(accounts["1060"], ("asset", "debit", "1000"))

        mappings = {
            (row["event_type"], row["line_role"]): (row["account_code"], row["debit_credit"])
            for row in self.db.execute(
                "SELECT event_type,line_role,account_code,debit_credit "
                "FROM chart_mapping_templates WHERE template_version=2"
            ).fetchall()
        }
        required = {
            ("cheque_received_policy_a", "cheque_receivable"): ("1040", "debit"),
            ("cheque_received_policy_a", "customer_receivable"): ("1100", "credit"),
            ("cheque_received_policy_b", "cheque_receivable"): ("1040", "debit"),
            ("cheque_received_policy_b", "pending_customer_settlement"): ("2030", "credit"),
            ("cheque_collected", "bank"): ("1020", "debit"),
            ("cheque_collected", "cheque_receivable"): ("1040", "credit"),
            ("cheque_collected_policy_b", "pending_customer_settlement"): ("2030", "debit"),
            ("cheque_collected_policy_b", "customer_receivable"): ("1100", "credit"),
            ("cheque_bounced_pre_collection_policy_a", "customer_receivable"): ("1100", "debit"),
            ("cheque_bounced_pre_collection_policy_a", "cheque_receivable"): ("1040", "credit"),
            ("cheque_bounced_pre_collection_policy_b", "pending_customer_settlement"): ("2030", "debit"),
            ("cheque_bounced_pre_collection_policy_b", "cheque_receivable"): ("1040", "credit"),
            ("cheque_transferred_to_supplier", "transferred_cheque_asset"): ("1060", "debit"),
            ("cheque_transferred_to_supplier", "cheque_receivable"): ("1040", "credit"),
            ("transferred_cheque_collected", "supplier_payable"): ("2000", "debit"),
            ("transferred_cheque_collected", "transferred_cheque_asset"): ("1060", "credit"),
            ("transferred_cheque_returned_to_store", "cheque_receivable"): ("1040", "debit"),
            ("transferred_cheque_returned_to_store", "transferred_cheque_asset"): ("1060", "credit"),
        }
        for key, expected in required.items():
            with self.subTest(mapping=key):
                self.assertEqual(mappings.get(key), expected)

        # D-127 intentionally leaves the counter-account for a bounced cheque
        # still held by the supplier unmapped until recourse/legal treatment is approved.
        self.assertFalse(any(event == "transferred_cheque_bounced_held_by_supplier"
                             for event, _role in mappings))
        self.assertFalse(any("tax" in role.lower() for (_event, role) in mappings))

    def test_generic_chart_template_v3_covers_d165_opening_balance(self) -> None:
        """D-165: complete v3 snapshot adds account 3010 and the two
        opening_balance mappings plus their reversal roles; every v2 row is
        preserved so no template version mixes rows."""
        accounts = {
            row["account_code"]: (row["account_type"], row["normal_balance"], row["parent_account_code"])
            for row in self.db.execute(
                "SELECT account_code,account_type,normal_balance,parent_account_code "
                "FROM chart_account_templates WHERE template_version=3"
            ).fetchall()
        }
        # v3 preserves every v2 account and adds 3010 «مانده افتتاحیه».
        self.assertEqual(len(accounts), 21)
        self.assertEqual(accounts["3010"], ("equity", "credit", None))
        self.assertNotIn("3010", {
            row["account_code"] for row in self.db.execute(
                "SELECT account_code FROM chart_account_templates WHERE template_version=2"
            ).fetchall()
        })

        mappings = {
            (row["event_type"], row["line_role"]): (row["account_code"], row["debit_credit"])
            for row in self.db.execute(
                "SELECT event_type,line_role,account_code,debit_credit "
                "FROM chart_mapping_templates WHERE template_version=3"
            ).fetchall()
        }
        required = {
            ("opening_balance", "customer_opening_receivable"): ("1100", "debit"),
            ("opening_balance", "opening_balance_equity_credit"): ("3010", "credit"),
            ("opening_balance", "opening_balance_equity_debit"): ("3010", "debit"),
            ("opening_balance", "supplier_opening_payable"): ("2000", "credit"),
            ("document_reversed", "customer_opening_receivable_reversal"): ("1100", "credit"),
            ("document_reversed", "opening_balance_equity_reversal_debit"): ("3010", "debit"),
            ("document_reversed", "opening_balance_equity_reversal_credit"): ("3010", "credit"),
            ("document_reversed", "supplier_opening_payable_reversal"): ("2000", "debit"),
        }
        for key, expected in required.items():
            with self.subTest(mapping=key):
                self.assertEqual(mappings.get(key), expected)

        # The balanced pairs agree with D-165 clause 6: customer 1100/3010,
        # supplier 3010/2000, and the reversal roles are their exact opposites.
        self.assertEqual(mappings[("opening_balance", "customer_opening_receivable")][0],
                         mappings[("document_reversed", "customer_opening_receivable_reversal")][0])
        self.assertNotEqual(mappings[("opening_balance", "customer_opening_receivable")][1],
                            mappings[("document_reversed", "customer_opening_receivable_reversal")][1])

        # Every v2 mapping survives unchanged in v3 (complete snapshot rule).
        v2 = self.db.execute(
            "SELECT event_type,line_role,account_code,debit_credit "
            "FROM chart_mapping_templates WHERE template_version=2"
        ).fetchall()
        for row in v2:
            key = (row["event_type"], row["line_role"])
            with self.subTest(preserved=key):
                self.assertEqual(mappings.get(key), (row["account_code"], row["debit_credit"]))

        self.assertFalse(any("tax" in role.lower() for (_e, role) in mappings))

    def test_card_terminal_settlement_tracks_gross_fee_net_and_caps_partial_total(self) -> None:
        self.db.execute(
            """INSERT INTO financial_accounts
               (id,store_id,account_code,display_name,account_kind,created_at_utc_us,updated_at_utc_us)
               VALUES ('card-clearing',?,'CARD-CLR','تسویه کارت‌خوان','card_clearing',1,1),
                      ('settlement-bank',?,'BANK-SET','بانک تسویه','bank',1,1)""",
            (self.store,self.store),
        )
        self.db.execute(
            """INSERT INTO bank_accounts(id,store_id,financial_account_id,bank_name,created_at_utc_us)
               VALUES ('settlement-bank-row',?,'settlement-bank','بانک آزمایشی',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO card_terminals
               (id,store_id,clearing_financial_account_id,destination_bank_account_id,terminal_name,created_at_utc_us)
               VALUES ('terminal-a',?,'card-clearing','settlement-bank-row','کارت‌خوان اصلی',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payments
               (id,store_id,direction,payment_jy,payment_jm,payment_jd,amount_rial,status,idempotency_key,payload_hash,created_at_utc_us)
               VALUES ('card-payment',?,'in',1405,8,13,1000,'draft','card-payment-key','hash',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_components
               (id,store_id,payment_id,line_no,instrument_type,financial_account_id,card_terminal_id,amount_rial,status,created_at_utc_us)
               VALUES ('card-component',?,'card-payment',1,'card_terminal','card-clearing','terminal-a',1000,'pending',2)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES ('settlement-event',?,'financial_transfer','settlement-event-key','hash',1405,8,14,3)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO payment_settlement_events
               (id,store_id,business_event_id,payment_component_id,from_financial_account_id,to_financial_account_id,
                amount_rial,gross_amount_rial,fee_amount_rial,net_amount_rial,settlement_jy,settlement_jm,settlement_jd,created_at_utc_us)
               VALUES ('settlement-a',?,'settlement-event','card-component','card-clearing','settlement-bank',
                       1000,1000,20,980,1405,8,14,4)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO payment_settlement_events
                   (id,store_id,business_event_id,payment_component_id,from_financial_account_id,to_financial_account_id,
                    amount_rial,gross_amount_rial,fee_amount_rial,net_amount_rial,settlement_jy,settlement_jm,settlement_jd,created_at_utc_us)
                   VALUES ('settlement-over','settlement-event','settlement-event','card-component','card-clearing','settlement-bank',
                           1,1,0,1,1405,8,14,5)"""
            )

        # The movement pair must be bound to this settlement and payment component.
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO financial_account_movements
                   (id,store_id,business_event_id,financial_account_id,payment_component_id,settlement_event_id,amount_delta_rial,created_at_utc_us)
                   VALUES ('bad-settlement-movement',?,'settlement-event','card-clearing','card-component','settlement-a',-999,5)""",
                (self.store,),
            )
        self.db.execute(
            """INSERT INTO financial_account_movements
               (id,store_id,business_event_id,financial_account_id,payment_component_id,settlement_event_id,amount_delta_rial,created_at_utc_us)
               VALUES ('settlement-clearing-out',?,'settlement-event','card-clearing','card-component','settlement-a',-1000,5),
                      ('settlement-bank-in',?,'settlement-event','settlement-bank','card-component','settlement-a',980,5)""",
            (self.store,self.store),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO financial_account_movements
                   (id,store_id,business_event_id,financial_account_id,payment_component_id,settlement_event_id,amount_delta_rial,created_at_utc_us)
                   VALUES ('duplicate-clearing-movement',?,'settlement-event','card-clearing','card-component','settlement-a',-1000,6)""",
                (self.store,),
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO payment_settlement_postings
                   (id,store_id,settlement_event_id,clearing_movement_id,bank_movement_id,journal_entry_id,confirmed_at_utc_us)
                   VALUES ('premature-settlement-posting',?,'settlement-a','settlement-clearing-out','settlement-bank-in','missing-journal',7)""",
                (self.store,),
            )
        self.assertEqual(
            self.db.execute("SELECT posting_status FROM v_card_settlement_posting_status WHERE settlement_event_id='settlement-a'").fetchone()[0],
            "pending",
        )

    def test_cheque_transfer_chain_is_traceable_and_holder_contiguous(self) -> None:
        self.db.execute(
            """INSERT INTO persons(id,store_id,display_name,created_at_utc_us,updated_at_utc_us)
               VALUES ('cheque-holder-a',?,'دارنده اول',1,1),
                      ('cheque-holder-b',?,'دارنده دوم',1,1),
                      ('cheque-holder-c',?,'دارنده سوم',1,1)""",
            (self.store,self.store,self.store),
        )
        self.db.execute(
            """INSERT INTO cheques
               (id,store_id,direction,person_id,cheque_number,bank_name,amount_rial,due_jy,due_jm,due_jd,status,created_at_utc_us)
               VALUES ('transfer-cheque',?,'received','cheque-holder-a','987654','بانک آزمایشی',500,1405,9,1,'pending',1)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us,actor_id)
               VALUES ('cheque-transfer-one',?,'cheque_status_changed','cheque-transfer-one-key','hash',1405,8,13,2,'actor-a'),
                      ('cheque-transfer-two',?,'cheque_status_changed','cheque-transfer-two-key','hash',1405,8,14,3,'actor-a'),
                      ('cheque-transfer-three',?,'cheque_status_changed','cheque-transfer-three-key','hash',1405,8,15,4,'actor-a')""",
            (self.store,self.store,self.store),
        )
        self.db.execute(
            """INSERT INTO cheque_transfer_events
               (id,store_id,cheque_id,business_event_id,transfer_sequence,transfer_type,from_holder_person_id,to_holder_person_id,
                transfer_jy,transfer_jm,transfer_jd,amount_rial,actor_id,reference,created_at_utc_us)
               VALUES ('transfer-a',?,'transfer-cheque','cheque-transfer-one',1,'endorsement','cheque-holder-a','cheque-holder-b',
                       1405,8,13,500,'actor-a','ENDORSE-1',2)""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO cheque_transfer_events
                   (id,store_id,cheque_id,business_event_id,transfer_sequence,transfer_type,from_holder_person_id,to_holder_person_id,
                    transfer_jy,transfer_jm,transfer_jd,amount_rial,actor_id,reference,created_at_utc_us)
                   VALUES ('transfer-wrong',?,'transfer-cheque','cheque-transfer-two',2,'endorsement','cheque-holder-a','cheque-holder-c',
                           1405,8,14,500,'actor-a','ENDORSE-2',3)""",
                (self.store,),
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO cheque_transfer_events
                   (id,store_id,cheque_id,business_event_id,transfer_sequence,transfer_type,from_holder_person_id,to_holder_person_id,
                    transfer_jy,transfer_jm,transfer_jd,amount_rial,actor_id,reference,created_at_utc_us)
                   VALUES ('transfer-over',?,'transfer-cheque','cheque-transfer-two',2,'endorsement','cheque-holder-b','cheque-holder-c',
                           1405,8,14,501,'actor-a','ENDORSE-3',3)""",
                (self.store,),
            )
        self.db.execute(
            """INSERT INTO cheque_transfer_events
               (id,store_id,cheque_id,business_event_id,transfer_sequence,transfer_type,from_holder_person_id,to_holder_person_id,
                transfer_jy,transfer_jm,transfer_jd,amount_rial,actor_id,reference,created_at_utc_us)
               VALUES ('transfer-b',?,'transfer-cheque','cheque-transfer-two',2,'endorsement','cheque-holder-b','cheque-holder-c',
                       1405,8,14,500,'actor-a','ENDORSE-2',3)""",
            (self.store,),
        )

        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO cheque_transfer_events
                   (id,store_id,cheque_id,business_event_id,transfer_sequence,transfer_type,from_holder_person_id,to_holder_person_id,
                    transfer_jy,transfer_jm,transfer_jd,amount_rial,actor_id,reference,created_at_utc_us)
                   VALUES ('transfer-wrong-event-date',?,'transfer-cheque','cheque-transfer-two',3,'endorsement',
                           'cheque-holder-c','cheque-holder-a',1405,8,15,500,'actor-a','ENDORSE-4',4)""",
                (self.store,),
            )
        self.db.execute(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us,actor_id)
               VALUES ('cheque-collection-event',?,'cheque_status_changed','cheque-collection-key',
                       'hash',1405,8,15,5,'actor-a')""",
            (self.store,),
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO cheque_events
                   (id,store_id,cheque_id,business_event_id,event_type,event_jy,event_jm,event_jd,created_at_utc_us)
                   VALUES ('cheque-collected-unlinked',?,'transfer-cheque','cheque-collection-event',
                           'collected',1405,8,15,6)""",
                (self.store,),
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO cheque_events
                   (id,store_id,cheque_id,business_event_id,event_type,event_jy,event_jm,event_jd,
                    transfer_event_id,created_at_utc_us)
                   VALUES ('cheque-collected-stale-link',?,'transfer-cheque','cheque-collection-event',
                           'collected',1405,8,15,'transfer-a',7)""",
                (self.store,),
            )
        self.db.execute(
            """INSERT INTO cheque_events
               (id,store_id,cheque_id,business_event_id,event_type,event_jy,event_jm,event_jd,
                transfer_event_id,created_at_utc_us)
               VALUES ('cheque-collected-linked',?,'transfer-cheque','cheque-collection-event',
                       'collected',1405,8,15,'transfer-b',7)""",
            (self.store,),
        )
        self.db.execute("UPDATE cheques SET status='collected' WHERE id='transfer-cheque'")

    def test_annual_jalali_numbering_requires_year_scope_and_never_resets(self) -> None:
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO numbering_sequences
                   (id,store_id,document_type,scope_key,next_number,updated_at_utc_us)
                   VALUES ('missing-year',?,'sale','default',1,1)""",
                (self.store,),
            )
        self.db.execute(
            """INSERT INTO numbering_sequences
               (id,store_id,document_type,scope_key,next_number,updated_at_utc_us,jalali_year)
               VALUES ('sale-1405',?,'sale','jalali:1405',1,1,1405)""",
            (self.store,),
        )
        self.db.execute("UPDATE numbering_sequences SET next_number=2 WHERE id='sale-1405'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE numbering_sequences SET next_number=1 WHERE id='sale-1405'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("UPDATE numbering_sequences SET jalali_year=1406 WHERE id='sale-1405'")
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO numbering_sequences
                   (id,store_id,document_type,scope_key,next_number,updated_at_utc_us,jalali_year)
                   VALUES ('duplicate-sale-1405',?,'sale','jalali:1405',1,1,1405)""",
                (self.store,),
            )
        self.db.execute(
            """INSERT INTO numbering_sequences
               (id,store_id,document_type,scope_key,next_number,updated_at_utc_us,jalali_year)
               VALUES ('sale-1406',?,'sale','jalali:1406',1,1,1406)""",
            (self.store,),
        )
        self.db.execute(
            """INSERT INTO numbering_sequences
               (id,store_id,document_type,scope_key,next_number,updated_at_utc_us,jalali_year)
               VALUES ('purchase-1405',?,'purchase','jalali:1405',1,1,1405)""",
            (self.store,),
        )

    def test_finalized_document_requires_immutable_number_allocation(self) -> None:
        self._insert_finalized_document("numbered-doc", "numbered-event", "DOC-1405-1")
        allocation = self.db.execute(
            "SELECT id FROM document_number_allocations WHERE document_id='numbered-doc'"
        ).fetchone()
        self.assertIsNotNone(allocation)
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "UPDATE document_number_allocations SET final_number='DOC-1405-2' WHERE id=?",
                (allocation["id"],),
            )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute("DELETE FROM document_number_allocations WHERE id=?", (allocation["id"],))
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO document_number_allocations
                   (id,store_id,document_id,numbering_sequence_id,document_type,jalali_year,sequence_number,final_number,allocated_at_utc_us)
                   VALUES ('duplicate-allocation',?,'numbered-doc','other-sequence','other',1405,1,'DOC-1405-1',4)""",
                (self.store,),
            )

    def _insert_finalized_document(self, document_id: str, event_id: str, number: str) -> None:
        self.db.execute(
            """INSERT INTO documents
               (id, store_id, document_type, status, document_jy, document_jm, document_jd, final_number, created_at_utc_us, updated_at_utc_us)
               VALUES (?, ?, 'other', 'draft', 1405, 8, 13, NULL, 1, 1)""",
            (document_id, self.store),
        )
        sequence = self.db.execute(
            "SELECT id,next_number FROM numbering_sequences WHERE store_id=? AND document_type='other' AND jalali_year=1405",
            (self.store,),
        ).fetchone()
        if sequence is None:
            self.db.execute(
                """INSERT INTO numbering_sequences
                   (id,store_id,document_type,scope_key,next_number,updated_at_utc_us,jalali_year)
                   VALUES ('other-sequence',?,'other','jalali:1405',1,1,1405)""",
                (self.store,),
            )
            sequence_id, sequence_number = "other-sequence", 1
        else:
            sequence_id, sequence_number = sequence["id"], sequence["next_number"]
        self.db.execute(
            "UPDATE numbering_sequences SET next_number=?,updated_at_utc_us=2 WHERE store_id=? AND id=?",
            (sequence_number + 1, self.store, sequence_id),
        )
        self.db.execute(
            """INSERT INTO document_number_allocations
               (id,store_id,document_id,numbering_sequence_id,document_type,jalali_year,sequence_number,final_number,allocated_at_utc_us)
               VALUES (?,?,?,?, 'other',1405,?,?,3)""",
            ("number-allocation-" + event_id, self.store, document_id, sequence_id, sequence_number, number),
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
