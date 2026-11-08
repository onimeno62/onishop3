# SQLite Reliability Verification — Implementation Plan

- Date: 2026-11-06
- Design: `docs/superpowers/specs/2026-11-06-sqlite-reliability-design.md`
- Execution: inline, database-only, test-first.
- Branch: `chore/project-scaffold`; PR #3 stays Draft and unmerged.
- No Flutter/Dart/UI, no production encryption, no schema migration edits.

## Task 1 — Backup snapshot and validation primitives
1. Add tests first for online snapshot consistency, integrity/FK validation, schema migration version, source/destination alias rejection, no implicit overwrite, corrupt backup rejection, and failure isolation.
2. Observe the expected test failure before implementation.
3. Implement standard-library helpers in `database/tools/sqlite_backup.py`: online backup to a new destination, validation report, and disposable restore validation. Do not implement destructive live restore.
4. Run focused tests, then the full suite.

## Task 2 — File-backed transaction and concurrency behavior
1. Add tests first using independent connections to a temporary file.
2. Cover foreign-key enforcement per connection, WAL reader/writer behavior, configurable busy timeout, rollback atomicity, committed durability after reopen, and subprocess exit with an uncommitted transaction.
3. Observe expected failures, implement only deterministic test harness helpers if needed, and verify bounded completion.
4. Avoid flaky scheduler-dependent assertions.

## Task 3 — Deterministic fixtures, query plans, and benchmark
1. Add tests first for deterministic generation and valid relational fixture counts.
2. Add a small smoke dataset builder based on the existing schema fixtures; larger benchmark is opt-in.
3. Capture query plans for a bounded set of high-value access paths. Do not add indexes unless a reproducible plan demonstrates need.
4. Report environment and timings; do not gate CI on wall-clock thresholds.

## Task 4 — Staged interchange validation
1. Add tests first for integer Rial parsing, rejection of floats/decimal money, required Jalali tuple completeness/range, required references, duplicate/idempotency conflicts, and all-or-nothing promotion in a disposable database.
2. Implement a narrow validation/staging helper, not a production import API or user-facing export format.
3. Verify invalid batches cannot partially commit and existing append-only/FK guards remain active.

## Task 5 — Documentation, CI, and handoff
1. Extend the existing CI workflow with the bounded reliability suite; keep the existing SQL floating-point-money scan.
2. Update database README/progress with commands, measured facts, limitations, and z.ai driver-integration obligations.
3. Run all tests and scans on the exact final SHA; inspect CI job logs and final diff.
4. Verify PR #3 remains open Draft, `main` unchanged, and no Flutter/Dart/UI files changed.

## Verification rules

- Use Python standard library only.
- Run RED before implementation for each task, then GREEN and full regression.
- Never report a test as run unless a local command or GitHub Actions result confirms it.
- If GitHub Actions cannot run or a connector operation fails, report the missing evidence explicitly.
- Keep each commit on the named branch with expected-SHA protection; never force push.


## Execution result — 2026-11-06

- [x] Task 1: online backup snapshot, read-only validation and new-file restore verification.
- [x] Task 2: file-backed WAL, connection-local FK, busy-timeout, rollback/durability and abrupt-process recovery tests.
- [x] Task 3: deterministic schema-backed inventory fixture, query-plan report and opt-in benchmark.
- [x] Task 4: CSV/JSON parsing, strict Rial/Jalali/reference/idempotency validation and atomic promotion tests.
- [x] Task 5: CI smoke benchmark, README/progress handoff, final diff and PR state checks.
- Verified implementation commit `d870b0278645293aa549aa5c78e88b16c3f52337`: 50 tests passed; Actions #206 and #207 succeeded. The later documentation-only verification record was also checked by Actions #208 and #209.
- Scope audit: no Flutter/Dart/UI files changed; migrations 0001–0020 unchanged in this reliability work; PR #3 remains Draft and unmerged.
