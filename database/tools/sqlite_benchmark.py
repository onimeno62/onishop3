"""Deterministic, schema-backed SQLite smoke data and query-plan reporting."""
from __future__ import annotations

import argparse
import json
import sqlite3
import sys
import tempfile
import time
from pathlib import Path
from typing import Any


def create_synthetic_inventory(
    connection: sqlite3.Connection,
    *,
    products: int = 100,
    movements_per_product: int = 10,
    store_id: str = "benchmark-store",
) -> dict[str, Any]:
    """Populate a fresh migrated database with valid, deterministic inventory rows."""
    if products < 1 or movements_per_product < 1:
        raise ValueError("products and movements_per_product must be positive")
    if connection.execute("PRAGMA foreign_keys").fetchone()[0] != 1:
        raise ValueError("foreign_keys must be enabled on the fixture connection")

    warehouse_id = f"{store_id}-warehouse"
    product_ids = [f"{store_id}-product-{index:06d}" for index in range(products)]
    now = 1_800_000_000_000_000

    with connection:
        connection.execute(
            "INSERT INTO stores(id,name,created_at_utc_us,updated_at_utc_us) VALUES (?,?,?,?)",
            (store_id, "Deterministic benchmark store", now, now),
        )
        connection.execute(
            """INSERT INTO warehouses
               (id,store_id,name,is_default,created_at_utc_us,updated_at_utc_us)
               VALUES (?,?,?,1,?,?)""",
            (warehouse_id, store_id, "Benchmark warehouse", now, now),
        )
        connection.executemany(
            """INSERT INTO products
               (id,store_id,name,base_unit_id,quantity_precision,created_at_utc_us,updated_at_utc_us)
               VALUES (?,?,?,'unit-piece',0,?,?)""",
            [
                (product_id, store_id, f"Benchmark product {index}", now, now)
                for index, product_id in enumerate(product_ids)
            ],
        )

        events: list[tuple[Any, ...]] = []
        movements: list[tuple[Any, ...]] = []
        for product_index, product_id in enumerate(product_ids):
            for movement_index in range(movements_per_product):
                event_id = f"{store_id}-event-{product_index:06d}-{movement_index:04d}"
                movement_id = f"{store_id}-movement-{product_index:06d}-{movement_index:04d}"
                events.append(
                    (
                        event_id,
                        store_id,
                        "system_adjustment",
                        f"{store_id}-idempotency-{product_index:06d}-{movement_index:04d}",
                        f"sha256-fixture-{product_index:06d}-{movement_index:04d}",
                        1405,
                        8,
                        1 + movement_index % 31,
                        now + product_index * movements_per_product + movement_index,
                    )
                )
                movements.append(
                    (
                        movement_id,
                        store_id,
                        event_id,
                        product_id,
                        warehouse_id,
                        "opening_in",
                        1 + (product_index + movement_index) % 5,
                        1405,
                        8,
                        1 + movement_index % 31,
                        now + product_index * movements_per_product + movement_index,
                    )
                )
        connection.executemany(
            """INSERT INTO business_events
               (id,store_id,event_type,idempotency_key,payload_hash,effective_jy,effective_jm,effective_jd,recorded_at_utc_us)
               VALUES (?,?,?,?,?,?,?,?,?)""",
            events,
        )
        connection.executemany(
            """INSERT INTO stock_movements
               (id,store_id,business_event_id,product_id,warehouse_id,movement_type,quantity_delta,
                effective_jy,effective_jm,effective_jd,created_at_utc_us)
               VALUES (?,?,?,?,?,?,?,?,?,?,?)""",
            movements,
        )

    return {
        "store_id": store_id,
        "warehouse_id": warehouse_id,
        "product_ids": product_ids,
        "product_count": products,
        "movement_count": products * movements_per_product,
    }


def query_plan_report(
    connection: sqlite3.Connection,
    store_id: str,
    product_id: str,
    warehouse_id: str,
) -> dict[str, list[str]]:
    """Capture planner detail for representative schema-backed read paths."""
    queries: dict[str, tuple[str, tuple[Any, ...]]] = {
        "stock_on_hand": (
            """SELECT COALESCE(SUM(quantity_delta),0)
               FROM stock_movements
               WHERE store_id=? AND product_id=? AND warehouse_id=?""",
            (store_id, product_id, warehouse_id),
        ),
        "business_event_chronology": (
            """SELECT id FROM business_events
               WHERE store_id=?
               ORDER BY effective_jy,effective_jm,effective_jd,stable_posting_sequence,id
               LIMIT 100""",
            (store_id,),
        ),
        "annual_number_sequence": (
            """SELECT id FROM numbering_sequences
               WHERE store_id=? AND document_type=? AND jalali_year=?""",
            (store_id, "sale", 1405),
        ),
    }

    existing_views = {
        row[0]
        for row in connection.execute(
            "SELECT name FROM sqlite_master WHERE type='view'"
        ).fetchall()
    }
    for view_name in (
        "v_stock_on_hand",
        "v_stock_cost_event_order",
        "v_card_settlement_posting_status",
    ):
        if view_name in existing_views:
            queries[view_name] = (
                f'SELECT * FROM "{view_name}" WHERE store_id=?',
                (store_id,),
            )

    report: dict[str, list[str]] = {}
    for label, (sql, parameters) in queries.items():
        rows = connection.execute("EXPLAIN QUERY PLAN " + sql, parameters).fetchall()
        report[label] = [str(row[3]) for row in rows]
    return report


def run_smoke_benchmark(
    connection: sqlite3.Connection,
    fixture: dict[str, Any],
    *,
    repetitions: int = 5,
) -> dict[str, Any]:
    if repetitions < 1:
        raise ValueError("repetitions must be positive")
    store_id = fixture["store_id"]
    product_id = fixture["product_ids"][0]
    warehouse_id = fixture["warehouse_id"]
    query = """SELECT COALESCE(SUM(quantity_delta),0)
               FROM stock_movements
               WHERE store_id=? AND product_id=? AND warehouse_id=?"""
    samples: list[int] = []
    for _ in range(repetitions):
        started = time.perf_counter_ns()
        connection.execute(query, (store_id, product_id, warehouse_id)).fetchone()
        samples.append(time.perf_counter_ns() - started)
    return {
        "sqlite_version": sqlite3.sqlite_version,
        "python_version": sys.version.split()[0],
        "dataset": {
            "products": fixture["product_count"],
            "stock_movements": fixture["movement_count"],
        },
        "query_repetitions": repetitions,
        "elapsed_ns": samples,
        "median_elapsed_ns": sorted(samples)[len(samples) // 2],
        "query_plans": query_plan_report(connection, store_id, product_id, warehouse_id),
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--products", type=int, default=1000)
    parser.add_argument("--movements-per-product", type=int, default=10)
    parser.add_argument("--repetitions", type=int, default=5)
    args = parser.parse_args()

    repository_root = Path(__file__).resolve().parents[2]
    sys.path.insert(0, str(repository_root))
    from database.tests.test_sqlite_schema import apply_migrations

    with tempfile.TemporaryDirectory(prefix="sqlite-benchmark-") as directory:
        path = Path(directory) / "benchmark.sqlite"
        connection = sqlite3.connect(path)
        connection.execute("PRAGMA foreign_keys=ON")
        apply_migrations(connection)
        fixture = create_synthetic_inventory(
            connection,
            products=args.products,
            movements_per_product=args.movements_per_product,
        )
        report = run_smoke_benchmark(connection, fixture, repetitions=args.repetitions)
        print(json.dumps(report, indent=2, sort_keys=True))
        connection.close()


if __name__ == "__main__":
    main()
