# وضعیت اجرای دیتابیس Stage 1

آخرین بازبینی: 2026-11-04  
شاخه: `chore/project-scaffold`  
PR: [#3](https://github.com/onimeno62/onishop3/pull/3)

## وضعیت

| بخش | وضعیت | توضیح |
|---|---|---|
| Core / catalog / people | <badge>done</badge> | فروشگاه، انبار، کالا، واحد، بارکد، قیمت و اشخاص |
| Documents / events | <badge>done</badge> | ریشه سند و event، خطوط، subtypeها، finalization link، numbering و revision |
| Inventory / FIFO provenance | <badge>done</badge> | stock movements، origin layers، allocation، transfer و سقف برگشت خرید |
| WAC storage | <badge>schema ready</badge> | pool، immutable events، snapshots و replay-run metadata؛ الگوریتم وابسته به OPEN-01..04 مسدود است |
| Payments / obligations | <badge>done</badge> | split payment، allocations، installments، cheques، settlement و person ledger |
| Accounting schema | <badge>schema ready</badge> | chart/mapping version، journal، balancing و period controls؛ seed کدینگ تا OPEN-07 مسدود است |
| Attachments / audit | <badge>done</badge> | FKهای صریح، audit event و immutable revision/link |
| Reference seeds | <badge>done</badge> | واحدهای پایه در migration و optional module catalog در seed |
| SQLite verification | <badge color="success">19 tests passed</badge> | تست‌های واقعی SQLite در GitHub Actions، به‌علاوه foreign_key_check و integrity_check |
| Application integration | <badge>not in scope</badge> | متعلق به ایجنت z.ai؛ این شاخه هیچ Flutter/Dart/UI ندارد |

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
10. `0010_immutable_link_guards.sql` — immutable lifecycle links, numbering and referenced chart history

## Verification record

- GitHub Actions run: [SQLite database verification #53](https://github.com/onimeno62/onishop3/actions/runs/41894701687)
- Python: 3.12
- SQLite-backed tests: **19 passed, 0 failed**
- `PRAGMA foreign_key_check`: no rows
- `PRAGMA integrity_check`: `ok`
- schema scan: no REAL/FLOAT/DOUBLE declarations in migrations
- final job conclusion: **success**

## Still intentionally blocked

OPEN-01..09 remain open in the approved design. Do not treat the following as completed merely because the storage tables exist:
- WAC same-day ordering and backdated replay policy;
- supplier-return value allocation across discount/freight/tax;
- positive stock adjustment valuation and offset account;
- quantity precision upper bound and cross-platform numeric range;
- cheque endorsement workflow;
- owner-approved chart of accounts and account mappings;
- exact manual card-terminal settlement workflow;
- numbering reset/scope policy.

No SQLCipher, backup encryption, Dart/Flutter data access, production DB creation, or PR merge has been performed.
