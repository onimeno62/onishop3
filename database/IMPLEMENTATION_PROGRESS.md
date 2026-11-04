# وضعیت اجرای دیتابیس Stage 1

آخرین بازبینی: 2026-11-04  
شاخه: `chore/project-scaffold`  
PR: [#3](https://github.com/onimeno62/onishop3/pull/3)

## وضعیت

| بخش | وضعیت | توضیح |
|---|---|---|
| Core / catalog / people | **Done** | فروشگاه، انبار، کالا، واحد، بارکد، قیمت و اشخاص |
| Documents / events | **In progress** | ریشه سند و event، خطوط، subtypeها، finalization link و revision؛ migration `0011` annual Jalali numbering + immutable allocation را enforce می‌کند؛ اتصال به workflow void و application transaction هنوز نیازمند تکمیل است |
| Inventory / FIFO provenance | **Done** | stock movements، origin layers، allocation، transfer و سقف برگشت خرید |
| WAC storage | **Schema ready** | pool، immutable events، snapshots و replay-run metadata؛ الگوریتم وابسته به OPEN-01..04 مسدود است |
| Payments / obligations | **Done** | split payment، allocations، installments، cheques، settlement و person ledger |
| Accounting schema | **Schema ready** | chart/mapping version، journal، balancing و period controls؛ seed کدینگ تا OPEN-07 مسدود است |
| Attachments / audit | **Done** | FKهای صریح، audit event و immutable revision/link |
| Reference seeds | **Done** | واحدهای پایه در migration و optional module catalog در seed |
| SQLite verification | **21 tests passed** | GitHub Actions run #82 موفق؛ 21 تست SQLite و SQL float-money scan موفق؛ foreign_key_check و integrity_check در test suite موفق |
| Application integration | **Not in scope** | متعلق به ایجنت z.ai؛ این شاخه هیچ Flutter/Dart/UI ندارد |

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
11. `0011_annual_jalali_numbering.sql` — store + document type + Jalali year sequences and immutable number allocations

## Verification record

- GitHub Actions run: [SQLite database verification #82](https://github.com/onimeno62/onishop3/actions/runs/41899462082)
- Python: 3.12
- SQLite-backed tests: **21 passed, 0 failed**
- `PRAGMA foreign_key_check`: no rows
- `PRAGMA integrity_check`: `ok`
- schema scan: no REAL/FLOAT/DOUBLE declarations in migrations
- final job conclusion: **success**

## Owner decisions and remaining implementation work

The owner approved all former OPEN-01..OPEN-10 policy gates on 2026-11-04; they are recorded as D-117..D-126 in `docs/decisions/decisions.md`. Approval is not implementation completion.

Remaining database-only work:
- Implement/test deterministic WAC ordering and backdated correction without rewriting posted history.
- Implement/test supplier-return WAC value, original discount/landed-cost allocation, and separate recoverable-tax reversal.
- Implement positive adjustment valuation and mapped offset posting.
- Complete simple cheque transfer/endorsement lifecycle and tests.
- Review and seed generic versioned chart of accounts and event mappings.
- Complete manual card-clearing settlement with partial/aggregated allocations and fee reconciliation.
- Complete void-number allocation lifecycle and application transaction integration for annual Jalali numbering (D-125); schema now requires a year-scoped sequence, immutable allocation, and matching allocation at finalization.
- Verify oldest-due-first payment allocation, deterministic tie-breaks, manual override, and party-direction isolation.
- Run cross-platform numeric range/precision validation; no fixed six-decimal maximum is approved.

Until each dependent path has executable rules and passing tests, it must remain fail-closed.

No SQLCipher, backup encryption, Dart/Flutter data access, production DB creation, or PR merge has been performed.
