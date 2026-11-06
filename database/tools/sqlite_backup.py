"""Safe SQLite backup validation and staged interchange primitives.

These helpers are verification tooling. They do not implement a production
application restore workflow or a production import API.
"""
from __future__ import annotations

import os
import sqlite3
import tempfile
from collections.abc import Callable, Iterable, Mapping
from pathlib import Path
from typing import Any


_CRITICAL_TABLES = (
    "stores",
    "products",
    "documents",
    "stock_movements",
    "person_ledger_entries",
    "journal_entries",
)


def validate_sqlite_database(path: str | os.PathLike[str]) -> dict[str, Any]:
    """Validate a SQLite file read-only and return a compact integrity report."""
    database_path = Path(path).expanduser().resolve()
    if not database_path.is_file():
        raise FileNotFoundError(database_path)

    uri = database_path.as_uri() + "?mode=ro"
    connection = sqlite3.connect(uri, uri=True, timeout=5.0)
    try:
        integrity_rows = connection.execute("PRAGMA integrity_check").fetchall()
        integrity = integrity_rows[0][0] if len(integrity_rows) == 1 else None
        if integrity != "ok":
            raise ValueError(f"SQLite integrity_check failed: {integrity_rows!r}")

        foreign_key_rows = connection.execute("PRAGMA foreign_key_check").fetchall()
        if foreign_key_rows:
            raise ValueError(f"SQLite foreign_key_check returned violations: {foreign_key_rows!r}")

        migration_table = connection.execute(
            "SELECT 1 FROM sqlite_master WHERE type='table' AND name='schema_migrations'"
        ).fetchone()
        if migration_table is None:
            raise ValueError("Database is missing schema_migrations")

        schema_version = connection.execute(
            "SELECT MAX(version) FROM schema_migrations"
        ).fetchone()[0]
        if schema_version is None:
            raise ValueError("Database has no applied schema migration")

        existing_tables = {
            row[0]
            for row in connection.execute(
                "SELECT name FROM sqlite_master WHERE type='table'"
            ).fetchall()
        }
        row_counts = {
            table: connection.execute(f'SELECT COUNT(*) FROM "{table}"').fetchone()[0]
            for table in _CRITICAL_TABLES
            if table in existing_tables
        }
        return {
            "valid": True,
            "integrity": integrity,
            "foreign_key_violations": 0,
            "schema_version": int(schema_version),
            "row_counts": row_counts,
        }
    finally:
        connection.close()


def backup_database(
    source: str | os.PathLike[str],
    destination: str | os.PathLike[str],
    *,
    overwrite: bool = False,
) -> dict[str, Any]:
    """Create and validate an online backup without implicitly overwriting files.

    The temporary snapshot is validated before it is published. Publication uses
    a same-filesystem hard link, which fails atomically if the destination exists.
    """
    source_path = Path(source).expanduser().resolve()
    destination_path = Path(destination).expanduser().resolve()

    if not source_path.is_file():
        raise FileNotFoundError(source_path)
    if source_path == destination_path:
        raise ValueError("Backup source and destination must be different files")
    if destination_path.exists():
        if not overwrite:
            raise FileExistsError(destination_path)
        raise ValueError("Overwrite is intentionally unsupported by this safe helper")
    if not destination_path.parent.is_dir():
        raise FileNotFoundError(destination_path.parent)

    descriptor, temporary_name = tempfile.mkstemp(
        prefix=f".{destination_path.name}.",
        suffix=".partial",
        dir=destination_path.parent,
    )
    os.close(descriptor)
    temporary_path = Path(temporary_name)

    try:
        source_uri = source_path.as_uri() + "?mode=ro"
        source_db = sqlite3.connect(source_uri, uri=True, timeout=5.0)
        target_db = sqlite3.connect(temporary_path, timeout=5.0)
        try:
            source_db.backup(target_db, pages=256, sleep=0.01)
        finally:
            target_db.close()
            source_db.close()

        with temporary_path.open("rb") as backup_file:
            os.fsync(backup_file.fileno())

        report = validate_sqlite_database(temporary_path)
        # link() provides atomic no-replace publication on the same filesystem.
        os.link(temporary_path, destination_path)
        temporary_path.unlink()
        report["destination"] = str(destination_path)
        report["source"] = str(source_path)
        return report
    finally:
        try:
            temporary_path.unlink()
        except FileNotFoundError:
            pass


def validate_interchange_batch(
    records: Iterable[Mapping[str, Any]],
    *,
    required_references: Iterable[str] = (),
    known_references: Mapping[str, set[str] | frozenset[str]] | None = None,
    existing_idempotency: Mapping[str, str] | None = None,
) -> dict[str, Any]:
    """Validate a generic CSV/JSON staging batch; no SQL is executed here."""
    required = tuple(required_references)
    known = known_references or {}
    existing_keys = existing_idempotency or {}
    seen_ids: set[str] = set()
    seen_idempotency: dict[str, str] = {}
    count = 0

    for index, record in enumerate(records, start=1):
        if not isinstance(record, Mapping):
            raise ValueError(f"Row {index}: record must be an object")

        record_id = record.get("id")
        store_id = record.get("store_id")
        if not isinstance(record_id, str) or not record_id.strip():
            raise ValueError(f"Row {index}: id must be a non-empty string")
        if not isinstance(store_id, str) or not store_id.strip():
            raise ValueError(f"Row {index}: store_id must be a non-empty string")
        if record_id in seen_ids:
            raise ValueError(f"Row {index}: duplicate id {record_id!r}")
        seen_ids.add(record_id)

        if "amount_rial" in record:
            amount = record["amount_rial"]
            if isinstance(amount, bool) or not isinstance(amount, int) or amount < 0:
                raise ValueError(f"Row {index}: amount_rial must be a non-negative integer")

        if "business_date" in record:
            business_date = record["business_date"]
            if not isinstance(business_date, Mapping):
                raise ValueError(f"Row {index}: business_date must be an object")
            if set(business_date) != {"jy", "jm", "jd"}:
                raise ValueError(f"Row {index}: business_date requires jy, jm and jd")
            jy, jm, jd = (business_date[key] for key in ("jy", "jm", "jd"))
            if any(isinstance(value, bool) or not isinstance(value, int) for value in (jy, jm, jd)):
                raise ValueError(f"Row {index}: Jalali date fields must be integers")
            if jy < 1 or not 1 <= jm <= 12 or not 1 <= jd <= 31:
                raise ValueError(f"Row {index}: Jalali date tuple is out of basic range")

        references = record.get("references", {})
        if not isinstance(references, Mapping):
            raise ValueError(f"Row {index}: references must be an object")
        for field in required:
            reference_id = references.get(field)
            if not isinstance(reference_id, str) or not reference_id.strip():
                raise ValueError(f"Row {index}: required reference {field!r} is missing")
        for field, allowed_values in known.items():
            reference_id = references.get(field)
            if reference_id is not None and reference_id not in allowed_values:
                raise ValueError(f"Row {index}: unknown {field} reference {reference_id!r}")

        idempotency_key = record.get("idempotency_key")
        payload_hash = record.get("payload_hash")
        if idempotency_key is not None:
            if not isinstance(idempotency_key, str) or not idempotency_key.strip():
                raise ValueError(f"Row {index}: idempotency_key must be a non-empty string")
            if not isinstance(payload_hash, str) or not payload_hash.strip():
                raise ValueError(f"Row {index}: payload_hash must be a non-empty string")
            previous_hash = existing_keys.get(idempotency_key)
            if previous_hash is not None and previous_hash != payload_hash:
                raise ValueError(f"Row {index}: idempotency key payload conflict")
            batch_hash = seen_idempotency.get(idempotency_key)
            if batch_hash is not None and batch_hash != payload_hash:
                raise ValueError(f"Row {index}: duplicate idempotency key has different payload")
            if batch_hash is not None:
                raise ValueError(f"Row {index}: duplicate idempotency key in batch")
            seen_idempotency[idempotency_key] = payload_hash

        count += 1

    return {"valid_count": count, "idempotency_keys": len(seen_idempotency)}


def atomic_promote(
    connection: sqlite3.Connection,
    records: Iterable[Mapping[str, Any]],
    writer: Callable[[sqlite3.Connection, Mapping[str, Any]], None],
) -> int:
    """Run a caller-supplied staging promotion callback atomically via SAVEPOINT."""
    savepoint = "interchange_batch_promotion"
    connection.execute(f"SAVEPOINT {savepoint}")
    count = 0
    try:
        for record in records:
            writer(connection, record)
            count += 1
        connection.execute(f"RELEASE SAVEPOINT {savepoint}")
        return count
    except BaseException:
        connection.execute(f"ROLLBACK TO SAVEPOINT {savepoint}")
        connection.execute(f"RELEASE SAVEPOINT {savepoint}")
        raise
