# SQLite Reliability and Handoff Verification Design

- Date: 2026-11-06
- Status: **Proposed for owner approval; no implementation authorized by this document alone.**
- Scope: database-only reliability verification for the existing SQLite schema package in `database/`.
- Parent design: `docs/superpowers/specs/2026-11-04-database-core-design.md`.
- Existing package contract: `database/README.md`.
- Branch/PR: `chore/project-scaffold`, PR #3 (must remain Draft; do not merge).

## 1. Intent

Complete the database-only handoff by proving operational safety properties not covered by the current in-memory schema suite: consistent backup/restore behavior, file-backed concurrency and crash recovery, representative query/performance behavior, and safe staged data interchange. The deliverable is verification tooling, reproducible tests, evidence, and a concise handoff for the z.ai application agent—not application features.

## 2. Goals

1. Exercise existing migrations and schema against real temporary SQLite files as well as in-memory databases.
2. Verify SQLite Online Backup API snapshots, restore validation, and failure isolation without replacing or damaging the source database.
3. Verify transaction atomicity, WAL behavior, busy-timeout behavior, multi-connection contention, rollback, and process-crash recovery.
4. Measure representative query plans and runtime using deterministic synthetic data; keep CI checks bounded and reproducible.
5. Validate CSV/JSON interchange through a staging boundary, with strict integer-Rial and Jalali-date contracts and all-or-nothing promotion into a disposable test database.
6. Re-run all existing schema tests, migration checks, foreign-key checks, integrity checks, and the SQL floating-point-money scan.

## 3. Non-goals and anti-goals

- No Flutter, Dart, Drift, UI, application repository, or domain transaction service changes.
- No change to existing migration files or approved business rules unless a separately approved defect is found.
- No claim that a Python helper is the production application's backup implementation. Production driver and platform integration remain the responsibility of the z.ai agent.
- No implementation of backup encryption, SQLCipher, key management, cloud backup providers, or scheduled backups. Backup-file encryption remains a separate requirement under D-113 and must be designed against selected application/platform libraries.
- No destructive restore into a live/user database. All restore tests use disposable temporary files.
- No arbitrary bulk import directly into canonical tables; interchange must validate in staging and promote transactionally.
- No performance claim based on synthetic data alone and no flaky wall-clock threshold in normal CI.

## 4. Approaches considered

### A. Documentation-only handoff
Record recommended PRAGMAs and backup rules, but add no executable file-backed tests.
- Advantage: smallest change.
- Rejected because the existing suite is primarily in-memory and cannot prove locking, WAL, backup, or crash behavior.

### B. Database reliability harness in Python standard library — recommended
Add isolated test helpers, deterministic fixtures, and scripts around Python's built-in `sqlite3`; use actual SQLite files and subprocesses. Keep production policy decisions explicit and separate from test defaults.
- Advantage: no third-party dependency, directly tests SQLite behavior, matches the current test package.
- Trade-off: does not validate Flutter/Drift driver behavior; that remains a required application-agent integration check.

### C. Add a production database runtime/backup package now
Introduce a reusable production connection manager, backup service, import/export service, and runtime policies in this repository.
- Rejected because this branch is the SQL/Python database deliverable; the app agent owns runtime integration and the final SQLite driver is not selected here. This would create a second implementation boundary and risk mismatched behavior.

## 5. Design decisions and technical contracts

### 5.1 Backup and restore verification

- Use Python `sqlite3.Connection.backup()` (SQLite Online Backup API) to create a consistent snapshot from a live file-backed source.
- Backups in tests are written to a new temporary destination; never overwrite the source or a pre-existing destination implicitly.
- Validate a candidate restore in a separate temporary database before considering it valid:
  - expected SQLite file can be opened;
  - `PRAGMA integrity_check` returns exactly `ok`;
  - `PRAGMA foreign_key_check` returns no rows;
  - migration version and required schema objects are present;
  - selected critical row counts and deterministic checksums match the backup manifest.
- A failed/corrupt/unsupported candidate must not modify the source database or the previously valid backup.
- Test interruption and corruption against disposable copies. Do not simulate destructive replacement of user data.
- Production restore must follow D-025: validate in temporary storage, create an emergency backup, require explicit confirmation, then atomically replace; failed or interrupted restore leaves current data intact.
- This test harness does not implement encryption. D-113's AES-256-GCM/Argon2id target remains unimplemented until the application library and parameters are reviewed.

### 5.2 Connections, transactions, and recovery

- Exercise separate connections to the same temporary on-disk database, not only shared in-memory connections.
- Each test connection enables `PRAGMA foreign_keys=ON`; verify it is active.
- Test WAL mode as an explicit scenario, not an unconditional production mandate. Compare reader/writer behavior and checkpoint/backup compatibility.
- Make `busy_timeout` configurable in tests and assert bounded, documented outcomes for lock contention.
- Verify a failed multi-step transaction leaves no partial rows and a committed transaction survives close/reopen.
- Use a subprocess that exits while a transaction is uncommitted; after reopen, assert uncommitted effects are absent and previously committed effects remain.
- Avoid relying on nondeterministic thread scheduling; use synchronization barriers/events and bounded timeouts.

### 5.3 Performance and query plans

- Build deterministic synthetic datasets using only valid schema relationships and stable seeds.
- Provide a small CI smoke dataset and an opt-in larger local benchmark; record dataset sizes, SQLite/Python versions, PRAGMAs, and query parameters.
- Capture `EXPLAIN QUERY PLAN` for reviewed high-value queries: stock on hand, person statement, document lookup/numbering, payment allocation, WAC event order, and card settlement status.
- Add or change an index only when a measured query plan demonstrates a concrete need and correctness tests cover it. Do not add speculative indexes.
- CI asserts structural query-plan properties only where stable; wall-clock measurements are reported, not used as brittle pass/fail gates.
- Any optimization must preserve integer Rial, exact scaled quantities, Jalali business-date ordering, append-only history, and all FK/trigger invariants.

### 5.4 CSV/JSON interchange boundary

- Treat CSV/JSON as interchange formats, never as a direct database backup.
- Parse incoming data into staging structures/tables in a disposable database.
- Validate schema/version, required fields, UUID references, integer Rial values (no decimal/floating money), scaled integer quantities, and complete Jalali date tuples. Full Persian calendar/leap-year validation remains an application-domain responsibility.
- Validate cross-row references and store ownership before promotion.
- Promote a validated batch inside one transaction; any invalid row or constraint failure rolls back the entire batch.
- Tests cover duplicate/idempotency handling, malformed values, missing references, cross-store references, and rollback.
- Do not define a user-facing export format or a full production import API in this package.

### 5.5 CI and evidence

- Keep the existing GitHub Actions workflow and Python standard-library approach.
- Add only bounded deterministic smoke tests to CI. Larger performance runs remain opt-in.
- The full database test suite, money scan, `foreign_key_check`, and `integrity_check` must run on the current branch head.
- Report the exact commit SHA and run URL. A previous green run is not evidence for a later commit.

## 6. Constraints inherited from approved sources

- Integer Rial only; no REAL/FLOAT monetary storage or calculation.
- Scaled integer quantities; no silent rounding or invented fixed precision.
- Jalali business dates remain separate from UTC system timestamps.
- Store-scoped relationships retain composite foreign keys.
- Posted documents and ledgers remain append-only; corrections use linked reversals.
- Stage 1 negative stock remains disabled.
- FIFO is quantity provenance only; WAC remains valuation.
- D-023/D-025 require safe backup validation and non-destructive restore.
- D-113 keeps backup encryption independent from local database encryption.
- `AGENTS.md` and the existing database README remain authoritative.

## 7. Deliverables

1. File-backed SQLite test utilities and backup/restore verification tests.
2. Deterministic concurrency, transaction, and crash-recovery tests.
3. Synthetic data generator, query-plan report, and opt-in benchmark command.
4. Staging interchange validation tests for CSV/JSON boundaries.
5. Updated database README and progress report with exact verified commands, limits, and z.ai integration obligations.
6. CI results for the exact final branch commit, if the repository workflow can execute the added bounded tests.

## 8. Acceptance criteria

- Existing schema suite remains green.
- Backup snapshot restores to a separate temporary DB with matching integrity, FK state, migration version, and selected data checks.
- Corrupt/invalid backup candidates are rejected without changing the source DB.
- File-backed tests demonstrate atomic rollback, committed durability, bounded lock contention behavior, and recovery after abrupt process exit.
- Synthetic data generation is deterministic and creates only valid relational fixtures.
- Reviewed query plans are captured; any index change is justified by evidence.
- CSV/JSON staging rejects invalid money/date/reference data and never partially promotes a batch.
- No Flutter/Dart/UI code, no third-party Python dependency, and no production encryption claim is introduced.
- Final report distinguishes verified database behavior from application-driver integration still required from z.ai.

## 9. Review focus

- Backup consistency while writes are occurring; source/destination aliasing; destination overwrite; corruption and interrupted copy.
- WAL sidecar handling, busy timeout, lock release, and process termination during an open transaction.
- Determinism and referential validity of synthetic data; benchmark not accidentally masking N+1 or full-scan behavior.
- Staging import cannot bypass FK, store isolation, immutable-ledger triggers, or integer money constraints.
- No production guarantees inferred from Python's sqlite3 behavior that are not re-tested with the eventual Drift/native driver.

## 10. Approval gate

This document records the proposed reliability-verification scope. No implementation starts until the owner approves this document. After approval, a separate bite-sized TDD implementation plan will be prepared; implementation remains limited to database/Python/SQL files on `chore/project-scaffold`, and PR #3 remains Draft and unmerged.
