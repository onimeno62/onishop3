from __future__ import annotations

import sqlite3
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from database.tools.sqlite_backup import (
    backup_database,
    parse_interchange_csv,
    parse_interchange_json,
    restore_backup_to_new_file,
    validate_and_promote,
    validate_interchange_batch,
    validate_sqlite_database,
)
from database.tools.sqlite_benchmark import (
    create_synthetic_inventory,
    query_plan_report,
    run_smoke_benchmark,
)

try:
    from test_sqlite_schema import apply_migrations
except ImportError:
    from database.tests.test_sqlite_schema import apply_migrations


class SQLiteBackupTests(unittest.TestCase):
    def _database(self, path: Path) -> None:
        db = sqlite3.connect(path)
        db.execute("PRAGMA foreign_keys=ON")
        apply_migrations(db)
        db.execute(
            "INSERT INTO stores(id,name,created_at_utc_us,updated_at_utc_us) VALUES ('backup-store','Backup',1,1)"
        )
        db.commit()
        db.close()

    def test_online_backup_is_valid_and_preserves_schema_and_rows(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "source.sqlite"
            destination = Path(directory) / "backup.sqlite"
            self._database(source)
            report = backup_database(source, destination)
            self.assertTrue(report["valid"])
            self.assertEqual(report["schema_version"], 20)
            self.assertEqual(report["row_counts"]["stores"], 1)
            self.assertTrue(destination.is_file())
            self.assertEqual(validate_sqlite_database(destination)["integrity"], "ok")
            restored = Path(directory) / "restored.sqlite"
            restore_report = restore_backup_to_new_file(destination, restored)
            self.assertEqual(restore_report["row_counts"]["stores"], 1)
            self.assertTrue(restored.is_file())

    def test_online_backup_contains_only_committed_snapshot_during_wal_write(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "source.sqlite"
            destination = Path(directory) / "backup.sqlite"
            self._database(source)
            writer = sqlite3.connect(source, isolation_level=None)
            try:
                writer.execute("PRAGMA journal_mode=WAL")
                writer.execute("BEGIN IMMEDIATE")
                writer.execute(
                    "INSERT INTO stores(id,name,created_at_utc_us,updated_at_utc_us) VALUES ('uncommitted','Pending',2,2)"
                )
                report = backup_database(source, destination)
                self.assertEqual(report["row_counts"]["stores"], 1)
                writer.execute("ROLLBACK")
            finally:
                writer.close()
            restored = sqlite3.connect(destination)
            try:
                self.assertEqual(restored.execute("SELECT COUNT(*) FROM stores").fetchone()[0], 1)
            finally:
                restored.close()

    def test_backup_refuses_source_alias_and_existing_destination(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "source.sqlite"
            destination = Path(directory) / "existing.sqlite"
            self._database(source)
            with self.assertRaises(ValueError):
                backup_database(source, source)
            destination.write_bytes(b"existing")
            with self.assertRaises(FileExistsError):
                backup_database(source, destination)
            self.assertEqual(destination.read_bytes(), b"existing")

    def test_corrupt_candidate_is_rejected_without_touching_source(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "source.sqlite"
            candidate = Path(directory) / "corrupt.sqlite"
            self._database(source)
            before = source.read_bytes()
            candidate.write_bytes(b"not a sqlite database")
            with self.assertRaises((sqlite3.DatabaseError, ValueError)):
                validate_sqlite_database(candidate)
            self.assertEqual(source.read_bytes(), before)


class SQLiteFileConcurrencyTests(unittest.TestCase):
    def _create_file(self, path: Path) -> None:
        db = sqlite3.connect(path)
        db.execute("PRAGMA journal_mode=WAL")
        db.execute("CREATE TABLE records(id INTEGER PRIMARY KEY, value TEXT NOT NULL)")
        db.execute("INSERT INTO records(value) VALUES ('committed')")
        db.commit()
        db.close()

    def test_foreign_keys_are_connection_local_and_must_be_enabled(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "fk.sqlite"
            db = sqlite3.connect(path)
            db.executescript(
                "CREATE TABLE parent(id INTEGER PRIMARY KEY);"
                "CREATE TABLE child(parent_id INTEGER REFERENCES parent(id));"
            )
            db.close()
            first = sqlite3.connect(path)
            second = sqlite3.connect(path)
            try:
                first.execute("PRAGMA foreign_keys=ON")
                self.assertEqual(first.execute("PRAGMA foreign_keys").fetchone()[0], 1)
                self.assertEqual(second.execute("PRAGMA foreign_keys").fetchone()[0], 0)
                with self.assertRaises(sqlite3.IntegrityError):
                    first.execute("INSERT INTO child(parent_id) VALUES (404)")
            finally:
                first.close()
                second.close()

    def test_wal_reader_can_read_while_writer_holds_uncommitted_write(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "wal.sqlite"
            self._create_file(path)
            writer = sqlite3.connect(path, timeout=0.1, isolation_level=None)
            reader = sqlite3.connect(path, timeout=0.1, isolation_level=None)
            try:
                self.assertEqual(writer.execute("PRAGMA journal_mode").fetchone()[0].lower(), "wal")
                writer.execute("BEGIN IMMEDIATE")
                writer.execute("INSERT INTO records(value) VALUES ('pending')")
                self.assertEqual(reader.execute("SELECT COUNT(*) FROM records").fetchone()[0], 1)
                writer.execute("ROLLBACK")
                self.assertEqual(reader.execute("SELECT COUNT(*) FROM records").fetchone()[0], 1)
            finally:
                writer.close()
                reader.close()

    def test_busy_timeout_is_bounded_and_second_writer_can_commit_after_release(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "busy.sqlite"
            self._create_file(path)
            first = sqlite3.connect(path, timeout=0.05, isolation_level=None)
            second = sqlite3.connect(path, timeout=0.05, isolation_level=None)
            try:
                first.execute("BEGIN IMMEDIATE")
                first.execute("INSERT INTO records(value) VALUES ('first')")
                with self.assertRaises(sqlite3.OperationalError):
                    second.execute("INSERT INTO records(value) VALUES ('blocked')")
                first.execute("COMMIT")
                second.execute("INSERT INTO records(value) VALUES ('second')")
                self.assertEqual(second.execute("SELECT COUNT(*) FROM records").fetchone()[0], 3)
            finally:
                first.close()
                second.close()

    def test_transaction_rollback_is_atomic_and_committed_data_survives_reopen(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "atomic.sqlite"
            self._create_file(path)
            db = sqlite3.connect(path)
            with self.assertRaises(RuntimeError):
                with db:
                    db.execute("INSERT INTO records(value) VALUES ('must-rollback')")
                    raise RuntimeError("injected failure")
            db.execute("INSERT INTO records(value) VALUES ('durable')")
            db.commit()
            db.close()
            reopened = sqlite3.connect(path)
            try:
                values = [row[0] for row in reopened.execute("SELECT value FROM records ORDER BY id")]
                self.assertEqual(values, ["committed", "durable"])
            finally:
                reopened.close()

    def test_process_exit_with_open_transaction_recovers_without_partial_rows(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "crash.sqlite"
            self._create_file(path)
            script = (
                "import sqlite3, os, sys; "
                "db=sqlite3.connect(sys.argv[1]); "
                "db.execute('BEGIN IMMEDIATE'); "
                "db.execute(\"INSERT INTO records(value) VALUES ('uncommitted-crash')\"); "
                "os._exit(23)"
            )
            result = subprocess.run([sys.executable, "-c", script, str(path)], check=False, timeout=10)
            self.assertEqual(result.returncode, 23)
            reopened = sqlite3.connect(path)
            try:
                values = [row[0] for row in reopened.execute("SELECT value FROM records ORDER BY id")]
                self.assertEqual(values, ["committed"])
                self.assertEqual(reopened.execute("PRAGMA integrity_check").fetchone()[0], "ok")
            finally:
                reopened.close()


class SQLiteInterchangeTests(unittest.TestCase):
    def test_integer_rial_and_complete_jalali_tuple_are_required(self) -> None:
        valid = {
            "id": "row-1",
            "store_id": "store-1",
            "amount_rial": 1200,
            "business_date": {"jy": 1405, "jm": 8, "jd": 13},
            "references": {"product_id": "product-1"},
        }
        report = validate_interchange_batch(
            [valid],
            required_references=("product_id",),
            known_references={"product_id": {"product-1"}},
            reference_owners={"product_id": {"product-1": "store-1"}},
        )
        self.assertEqual(report["valid_count"], 1)
        for bad_amount in (12.5, "12.5", True, -1):
            with self.assertRaises(ValueError):
                validate_interchange_batch([dict(valid, amount_rial=bad_amount)])
        for bad_date in (
            {"jy": 1405, "jm": 8},
            {"jy": 1405, "jm": 13, "jd": 1},
            {"jy": 1405, "jm": 8, "jd": 31},
        ):
            with self.assertRaises(ValueError):
                validate_interchange_batch([dict(valid, business_date=bad_date)])

    def test_duplicate_ids_and_unknown_or_cross_store_references_are_rejected(self) -> None:
        base = {
            "id": "same",
            "store_id": "store-1",
            "amount_rial": 1,
            "business_date": {"jy": 1405, "jm": 1, "jd": 1},
            "references": {"product_id": "product-1"},
        }
        with self.assertRaises(ValueError):
            validate_interchange_batch([base, dict(base)], required_references=("product_id",))
        with self.assertRaises(ValueError):
            validate_interchange_batch(
                [base],
                required_references=("product_id",),
                known_references={"product_id": {"existing"}},
            )
        with self.assertRaises(ValueError):
            validate_interchange_batch(
                [base],
                reference_owners={"product_id": {"product-1": "another-store"}},
            )

    def test_json_and_csv_parsers_reject_malformed_or_non_integer_values(self) -> None:
        parsed_json = parse_interchange_json('[{"id":"a","store_id":"s","amount_rial":10}]')
        self.assertEqual(parsed_json[0]["amount_rial"], 10)
        with self.assertRaises(ValueError):
            parse_interchange_json('[{"id":"a","id":"b"}]')
        with self.assertRaises(ValueError):
            parse_interchange_json('[{"amount":NaN}]')

        csv_rows = parse_interchange_csv(
            "id,store_id,amount_rial,business_jy,business_jm,business_jd,ref_product_id\n"
            "a,s,100,1405,8,13,p1\n"
        )
        self.assertEqual(csv_rows[0]["amount_rial"], 100)
        self.assertEqual(csv_rows[0]["references"]["product_id"], "p1")
        with self.assertRaises(ValueError):
            parse_interchange_csv("id,store_id,amount_rial\na,s,10.5\n")

    def test_idempotency_payload_conflict_is_rejected(self) -> None:
        row = {"id": "a", "store_id": "s", "idempotency_key": "k", "payload_hash": "new"}
        with self.assertRaises(ValueError):
            validate_interchange_batch([row], existing_idempotency={"k": "old"})

    def test_validation_precedes_atomic_promotion_and_rolls_back_failures(self) -> None:
        db = sqlite3.connect(":memory:")
        db.execute("CREATE TABLE imported(id TEXT PRIMARY KEY, amount_rial INTEGER NOT NULL)")
        rows = [{"id": "a", "store_id": "s", "amount_rial": 10}, {"id": "b", "store_id": "s", "amount_rial": 20}]
        def writer(connection: sqlite3.Connection, row: dict[str, object]) -> None:
            connection.execute(
                "INSERT INTO imported(id,amount_rial) VALUES (?,?)",
                (row["id"], row["amount_rial"]),
            )
            if row["id"] == "b":
                raise RuntimeError("injected promotion failure")
        with self.assertRaises(RuntimeError):
            validate_and_promote(db, rows, writer)
        self.assertEqual(db.execute("SELECT COUNT(*) FROM imported").fetchone()[0], 0)
        with self.assertRaises(ValueError):
            validate_and_promote(db, [dict(rows[0], amount_rial=1.5)], writer)
        self.assertEqual(db.execute("SELECT COUNT(*) FROM imported").fetchone()[0], 0)
        db.close()


class SQLiteSyntheticBenchmarkTests(unittest.TestCase):
    def test_synthetic_fixture_is_deterministic_and_query_plans_are_captured(self) -> None:
        db = sqlite3.connect(":memory:")
        db.execute("PRAGMA foreign_keys=ON")
        apply_migrations(db)
        first = create_synthetic_inventory(db, products=3, movements_per_product=4)
        self.assertEqual(first["movement_count"], 12)
        self.assertEqual(db.execute("SELECT COUNT(*) FROM stock_movements").fetchone()[0], 12)
        self.assertEqual(db.execute("PRAGMA foreign_key_check").fetchall(), [])
        plans = query_plan_report(db, first["store_id"], first["product_ids"][0], first["warehouse_id"])
        self.assertIn("stock_on_hand", plans)
        self.assertTrue(plans["stock_on_hand"])
        report = run_smoke_benchmark(db, first, repetitions=3)
        self.assertEqual(report["dataset"]["stock_movements"], 12)
        self.assertEqual(len(report["elapsed_ns"]), 3)
        db.close()


if __name__ == "__main__":
    unittest.main()
