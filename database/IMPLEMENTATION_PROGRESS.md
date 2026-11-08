# وضعیت اجرای دیتابیس Stage 1

آخرین بازبینی: 2026-11-07  
شاخه: `feat/android-sqlite-and-onishop-branding`  
PR: [#5](https://github.com/onimeno62/onishop3/pull/5) (PR #4 مرج‌شده است)

## وضعیت

| بخش | وضعیت | توضیح |
|---|---|---|
| Core / catalog / people | **Done** | فروشگاه، انبار، کالا، واحد، بارکد، قیمت و اشخاص |
| Documents / events | **In progress** | ریشه سند و event، خطوط، subtypeها، finalization link و revision؛ migration `0011` شماره‌گذاری سالانه شمسی و تخصیص immutable را enforce می‌کند؛ void-number workflow و transaction integration در برنامه کاربردی باقی است |
| Inventory / FIFO provenance | **Done** | stock movements، origin layers، allocation، transfer و سقف برگشت خرید |
| WAC storage | **In progress** | migration `0014` ترتیب قطعی رویدادها، sequence immutable، preview/approval برای خرید backdated، مرجع snapshot و FIFO برای مرجوعی، و ورودی‌های تعدیل مثبت را enforce می‌کند؛ محاسبه واقعی WAC و replay execution متعلق به application transaction است |
| Payments / obligations | **In progress** | split payment، installments، cheque lifecycle، card settlement gross/fee/net و migration `0012` oldest-due/direction/party/payment-total guards؛ migration `0016` اجزای پرداخت تأیید/برگشت‌شده را immutable می‌کند؛ migration `0017` تطابق provenance مرجوعی خرید، ترتیب snapshot هم‌روز و journal الزامی تعدیل مثبت را enforce می‌کند؛ migration `0018` تاریخ/عامل انتقال چک را به رویداد audit متصل و وصول/برگشت پس از واگذاری را به آخرین انتقال لینک می‌کند؛ migration `0019` زمان تأیید، یکتایی mapping فعال و تاریخ اثر mapping را کنترل می‌کند؛ تخصیص‌ها append-only هستند؛ atomic posting integration هنوز لازم است |
| Accounting schema | **In progress** | chart/mapping version و journal/balance guards؛ seed عمومی نسخه ۱ در `0002_generic_chart_templates.sql` اضافه شده؛ store-specific bootstrap، review و activation باقی است |
| Attachments / audit | **Done** | FKهای صریح، audit event و immutable revision/link |
| Reference seeds | **Done** | واحدهای پایه در migration و optional module catalog در seed |
| SQLite verification | **50 Python tests passed** | GitHub Actions #206 و PR run #207 موفق؛ benchmark smoke و SQL float-money scan نیز موفق؛ مجموعه Dart (`flutter test`، ۳۴ تست) در CI `dart-database.yml` سبز است |
| Application integration | **Stage 1 DB integration: Delivered** | لایه داده Dart روی این شاخه اجرا شده است (executor/migrations/bootstrap/idempotency/backup/use-case + repositories؛ ضمیمه پایین سند). Flutter UI و use caseهای finalize اسناد و WAC هنوز باقی است — گزارش: `docs/development/reports/2026-11-06-database-integration-final-report.md` |

## Migration sequence

1. `0001_core.sql` — store, catalog, people, documents, events, periods, stock and FIFO origins
2. `0002_financial_ledgers.sql` — WAC, accounts, obligations, payments, cheques and journals
3. `0003_integrity_and_views.sql` — lifecycle triggers, ledger constraints and derived views
4. `0004_additional_integrity.sql` — provenance links and effective-date/period guards
5. `0005_payment_and_posting_guards.sql` — mapping-role validation and payment allocation guards
6. `0006_history_and_stage1_expense.sql` — append-only financial history and cash-expense safeguards
7. `0007_master_and_allocation_guards.sql` — immutable mapping versions and allocation integrity
8. `0008_explicit_link_foreign_keys.sql` — FK-backed finalization, payment, cheque, expense and attachment links
9. `0009_posted_journal_requirements.sql` — posted-journal requirement for financial finalization
10. `0010_immutable_link_guards.sql` — immutable lifecycle links and referenced chart history
11. `0011_annual_jalali_numbering.sql` — store + document type + Jalali year sequences and immutable number allocations
12. `0012_safe_integer_and_payment_allocation.sql` — safe-integer range guards and D-126 oldest-due allocation
13. `0013_chart_settlement_cheque_transfers.sql` — generic chart templates, card gross/fee/net and cheque transfer chain
14. `0014_wac_order_replay_and_valuation_guards.sql` — stable WAC ordering, backdated replay approval and return/adjustment valuation prerequisites
15. `0015_scoped_number_uniqueness_and_wac_approval.sql` — D-125 display-number uniqueness scoped by store/type/year and immutable approved WAC preview inputs
16. `0016_payment_allocation_immutability.sql` — freeze payment-component details and deletion once the parent payment leaves draft
17. `0017_supplier_return_and_adjustment_integrity.sql` — bind supplier-return WAC provenance and same-day snapshot order; require posted mapped journal for positive adjustment
18. `0018_cheque_transfer_lifecycle_link.sql` — validate transfer audit actor/date/order and link collection/bounce/return to the latest transfer
19. `0019_account_mapping_activation_guards.sql` — require approval timestamp, one active mapping version per store and mapping effective date before journal posting
20. `0020_card_settlement_atomic_posting.sql` — validate event/component/account-bound gross and net movements; require one immutable confirmation backed by a posted journal with exact mapped roles; expose pending/posted status

## Verification record

GitHub Actions run: [SQLite database verification #191](https://github.com/onimeno62/onishop3/actions/runs/42096120212)
- Python: 3.12
- SQLite-backed tests: **35 passed, 0 failed**
- SQL float-money scan: passed
- `PRAGMA foreign_key_check`: no rows; `PRAGMA integrity_check`: `ok`
- Final job conclusion: **success**

## Owner decisions and remaining implementation work

The owner approved all former OPEN-01..OPEN-10 policy gates on 2026-11-04; they are recorded as D-117..D-126 in `docs/decisions/decisions.md`. Approval is not implementation completion.

Remaining database/application handoff work:
- Implement the WAC arithmetic and replay executor; SQL now fixes the ordering and requires approved/checksummed preview before backdated purchase cost events.
- Positive-path supplier-return schema test now builds a real finalized purchase line, origin layer/receipt, FIFO return allocation and historical snapshot. SQL rejects future same-day snapshots, mismatched event/movement/product provenance and allocation above movement quantity. Exact WAC/D-014 arithmetic remains application-side.
- Positive-adjustment SQL now requires a balanced posted journal for the same business event; existing journal guards require active mapping version and open period. Exact WAC valuation remains application-side.
- Instantiate and review the global chart/mapping template per store, then activate a complete mapping version before financial finalization; SQL now requires approval timestamp, a single active version per store and effective-date eligibility.
- Migration 0020 now requires matching gross clearing outflow and net bank inflow, and a final immutable confirmation row backed by a posted journal with the three mapped roles. The application must insert `payment_settlement_postings` last in the same transaction.
- SQL now links collection/bounce/return events to the latest cheque transfer and validates transfer audit actor/date/order; the application still owns the atomic cheque, custody, person-ledger and journal transaction.
- Complete void-number workflow and atomic application reservation/finalization for D-125.
- Enforce per-product/unit excess fractional precision and exact conversion in the application before scaled-integer persistence; SQL rejects unsafe integer ranges.
- Run full app-level cross-platform integration tests; this database-only branch does not implement Flutter/Dart.

Until each dependent path has executable rules and passing tests, it must remain fail-closed.

No SQLCipher, backup encryption, Dart/Flutter data access, production DB creation, or PR merge has been performed.


## Reliability verification work — 2026-11-06

- Design: `docs/superpowers/specs/2026-11-06-sqlite-reliability-design.md`.
- Execution plan: `docs/superpowers/plans/2026-11-06-sqlite-reliability-implementation-plan.md`.
- Added `database/tools/sqlite_backup.py`: SQLite Online Backup API snapshot, read-only integrity/FK/schema validation, restore into a new file only, strict JSON/CSV parsing, integer-Rial/Jalali tuple/reference/idempotency validation, and atomic batch promotion.
- Added `database/tools/sqlite_benchmark.py`: deterministic schema-backed inventory fixture generator, representative query-plan capture, and opt-in benchmark report.
- Added `database/tests/test_sqlite_reliability.py`: file-backed backup/restore, WAL snapshot consistency during an uncommitted write, multi-connection locking, crash recovery, interchange validation and deterministic benchmark tests.
- CI additionally executes a bounded query-plan benchmark smoke run. Final commit `d870b0278645293aa549aa5c78e88b16c3f52337` passed 50 tests; push run #206 and PR run #207 both succeeded.
- Production app restore/encryption and Flutter/Drift platform integration are intentionally not claimed here; see the README reliability section and design document.


## Final verification — 2026-11-06

- Verified implementation code commit: `d870b0278645293aa549aa5c78e88b16c3f52337`.
- GitHub Actions push run #206: [success](https://github.com/onimeno62/onishop3/actions/runs/42198638224).
- GitHub Actions pull-request run #207: [success](https://github.com/onimeno62/onishop3/actions/runs/42198645264).
- Python 3.12.16 / SQLite 3.46.1: **50 tests passed, 0 failed**.
- Deterministic CI benchmark: 100 products, 500 stock movements, 3 query repetitions; sample median 26,149 ns. This is an environment-specific smoke measurement, not a product performance guarantee.
- Query-plan evidence: stock-on-hand uses `ix_stock_movements_balance`; annual numbering uses `ux_numbering_sequences_annual_scope`; card settlement uses indexed event/posting lookups. Business-event chronology uses a temporary B-tree for ordering; the WAC view uses the replay index but a temporary B-tree for its final order term. No speculative index was added from this small smoke dataset.
- SQL floating-point money declaration scan: passed. Existing migration/schema suite includes `foreign_key_check` and `integrity_check` assertions.
- PR #3 remains open, Draft, and unmerged. `main` remains unchanged and the feature branch has no divergence behind `main`. No merge was performed.

## Flutter/Dart database-layer integration — 2026-11-06 (addendum)

Correction to the section above: PR #3 was subsequently merged and its
`chore/project-scaffold` branch deleted; `main` advanced to
`1f409b0` ("docs: merge database architecture design references"). The
"PR #3 remains open, Draft, and unmerged" statement described the state at
the time of writing and is now historical. The same applies to the
"No SQLCipher, backup encryption, Dart/Flutter data access" statements in
the PR #3-era sections: this branch ships a Dart data layer (below) and a
SQLCipher compatibility spike (`tool/build_sqlcipher_spike.sh`), while
production encryption and encrypted backups remain unimplemented.

New integration work lives on `feat/flutter-database-integration` (PR to
`main`) and adds the Dart data layer that consumes this database package:

- `tool/generate_migrations.dart` + `lib/core/database/generated/`: the repo's
  `database/migrations` and `database/seeds` SQL is bundled into Dart with
  checksums; CI regenerates and diffs to prevent divergence. The SQL files
  remain the single source of truth.
- `lib/core/database/migration_runner.dart`: implements the README protocol
  (BEGIN IMMEDIATE per migration, version row in the same transaction,
  foreign_key_check/integrity_check after, fail-closed on newer databases and
  on tampered history; seed application tracked in `app_metadata`).
- `lib/core/database/connection_pragmas.dart` + `app_database.dart`: per-
  connection `foreign_keys=ON` (verified), WAL, `synchronous=FULL`,
  `busy_timeout=5000ms`; Drift is used as executor/typed-read only.
- `lib/core/database/bootstrap_service.dart`: atomic initial-store bootstrap
  (store, default warehouse, cash customer, store-wide WAC pool, Jalali
  period, D-125 year-scoped numbering rows, modules, D-123 chart
  instantiation as DRAFT; activation via `MappingActivationService`).
- `lib/core/database/backup_service.dart`: `VACUUM INTO` snapshots with
  validation and restore-to-new-file only (live swap is a later
  user-confirmed flow; D-113 encryption is a separate workstream).
- `lib/core/usecase/`, `lib/features/*/data/`: transactional use-case
  pattern, idempotency service (key + payload hash against
  `business_events`), and read repositories over the derived views.
- Tests under `test/` mirror the Python harness on the Dart/driver level:
  fresh migration, idempotent re-run, partial upgrade then completion,
  restart durability, newer-database refusal, WAL concurrency, SIGKILL crash
  recovery, backup/restore, and a bundled-SQLite STRICT compatibility proof
  (`tool/build_bundled_sqlite.sh`).

Still intentionally not done here: Flutter UI, document finalize use cases
(sales/purchases/payments/WAC arithmetic), SQLCipher enablement, encrypted
backups, and on-device (Android hardware/emulator) verification.


## زیرساخت Android و سخت‌سازی بازکردن دیتابیس — 2026-11-07

- نام رسمی محصول رویه‌های نمایشی به **oniShop** یکپارچه شد (گزارش: `docs/development/reports/2026-11-07-onishop-name-unification-report.md`)؛ شناسه‌های فنی (package، applicationId، ONISHOP_*، نام مخزن) طبق قواعد سازگاری حفظ شدند.
- `sqlite3_flutter_libs` + `path_provider` اضافه شد: موتور SQLite اخیر به‌تفکیک ABI داخل APK باندل می‌شود؛ نسخه و STRICT در زمان اجرا توسط E2E اثبات می‌شود. راهنما: `docs/development/android-sqlite-runtime.md`.
- مجموعه E2E مشترک (`test/support/database_e2e_scenarios.dart`) هم روی میزبان و هم روی Android emulator (CI job جدید `android-database-tests`، API 34/x86_64 با KVM) اجرا می‌شود: ۱۵ سناریو از ساخت فایل تازه تا بازگشایی و integrity gates.
- `AppDatabase.open/openInMemory`: آزادسازی تضمینی منابع در همه مسیرهای شکست و حفظ خطای اصلی.
- `MigrationRunner.validateHistory`: تطبیق کامل نسخه/نام/ترتیب/تکراری/مفقود تاریخچه؛ fail-closed با `HistoryInconsistencyException`. checksum به‌صورت طرح پیشنهادی ثبت شد (نیازمند تصمیم مالک برای migration 0021 و تغییر پروتکل).
- گزارش کامل مأموریت: `docs/development/reports/2026-11-07-android-database-mission-report.md`.
