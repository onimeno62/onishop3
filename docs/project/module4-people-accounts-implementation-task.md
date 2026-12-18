# Module 4 — People and Person Accounts: Implementation Handoff

**Status:** Prepared; implementation is gated.  
**Repository:** https://github.com/onimeno62/onishop3  
**Current integration baseline checked:** `main` = `a438b6a049bb89a29c760a6d8c1b2e5e76b4dab2` (PR #27 merged; branch rebased 2026-12-18).  
**Required predecessor:** Module 3 PR #27, head `e0320583cdaea0976925623be64ed912b990a896`, was merged by explicit owner authorization into `main` as `a438b6a…`, which contains migration `0021_module3_catalog_pricing.sql` and the D-156 customer-group schema, and all four CI jobs are green on that SHA. Module delivery acceptance remains an owner record separate from implementation and CI. This document does not authorize merge or implementation.

## 1. Objective

Implement the approved Stage 1 People and Person Accounts module as one coherent, offline-first Flutter feature: person management, customer/supplier roles, contact details, customer groups, Android one-time contact import, authoritative account summaries and statement views, and the five approved person-account surfaces.

Use the existing domain and infrastructure. This is not a redesign of the approved UX or a new accounting policy.

## 2. Mandatory start gates

The implementation agent must verify and report all gates before editing application code:

1. Fetch the latest `main`; confirm PR #27 is merged with the owner's explicit authorization, and confirm its merged commit contains migration `0021_module3_catalog_pricing.sql` and the customer-group schema required by D-156. Do not copy or recreate that schema in Module 4. **Verified 2026-12-18:** merged as `a438b6a…`.
2. Confirm Module 3 has an owner-approved delivery record. A green CI run or a Conditional-Go review alone is not module approval.
3. On the exact current `main` SHA, verify the four required CI jobs: `dart-tests`, `android-compile`, `android-database-tests`, and `sqlite-schema-tests`. **Verified 2026-12-18:** all four checks are green on `a438b6a049bb89a29c760a6d8c1b2e5e76b4dab2`.
4. Confirm a clean working tree; create a fresh topic branch from the updated `main`. Do not stack implementation on an unmerged PR branch.
5. Read in full: `AGENTS.md`; `docs/project/project-operating-instructions.md`; `docs/development/stages.md`; `docs/product/design.md` §§14–15; `docs/decisions/decisions.md` including D-005…D-007, D-044…D-047, D-083/D-084, D-103/D-110/D-114/D-115/D-126/D-127/D-150/D-151/D-156 and all later entries; `skills/store-business-rules/SKILL.md` and `references/ledger.md`, `references/persian-ui.md`, `references/security.md`; `docs/ux/person-account.md`; `docs/ux/person-account-ledger-and-reconciliation.md`; `docs/ux/payment-dialogs.md`; `docs/ux/ui-screen-inventory.md`; `docs/architecture/payment-settlement-ledger-v1.md`; and the current database migrations/repositories/tests.
6. If any gate fails, stop and report the missing evidence. Do not begin a partial implementation.

## 3. Approved scope

### A. Person master data

- One shared person identity can have customer, supplier, or both roles. Never create duplicate person identities merely to represent the two roles.
- Preserve the built-in cash customer: it is not deletable and has no person account.
- Implement create, read, update, search, archive and list/query behavior for the approved fields: required name; multiple phone/contact entries; address; notes; optional company name and national ID; default sale-price level; customer credit limit; role(s); active/archive state.
- Opening balance policy is **D-165** (approved 2026-12-18): a one-time initial financial event covering only customer opening receivable and supplier opening payable, recorded either at person creation or through the one-time opening-balance action while the corresponding role account has no financial activity and before its first ordinary transaction. It is not an ordinary editable profile field after creation. Automatic netting of a dual-role person's receivable/payable openings is prohibited. Customer credit, independent customer overpayment, supplier advance and independent supplier overpayment keep their existing approved classifications and are not opening receivable/payable.
- Opening-balance posting must use the canonical D-165 path: balanced journal mappings through the dedicated opening-balance equity account `3010` «مانده افتتاحیه» (customer: debit `1100` / credit `3010`; supplier: debit `3010` / credit `2000`) supplied by a complete chart-template version 3 snapshot; a valid active mapping version; a valid open financial period; one effective entry per person-role; integer Rial only, with zero amount creating no financial posting; atomic creation of the source document/event, person ledger entry, obligation and balanced journal in one transaction; idempotent retry behavior; and corrections only through linked, auditable correction/reversal events compliant with D-115. Once posted, an opening balance cannot be edited or deleted through ordinary profile or account operations.
- A person with history is archived, never hard-deleted. Do not rewrite or erase historical documents, contacts needed for audit, account events or ledger entries.
- Preserve optimistic concurrency/version checks and store ownership constraints already used by the repository.

### B. Customer groups (D-156)

- Reuse the customer-group schema introduced by Module 3 migration 0021 after it is present on main.
- Implement store-defined group management and assignment in the people/customer context.
- A customer has at most one effective group at a time; an unassigned customer remains valid. Group names/count are not fixed system enums.
- A group change affects only subsequent price resolution; it must not rewrite finalized invoice prices or history.
- Do not implement per-customer bespoke price lists.
- Do not duplicate the customer-group tables, triggers, or `persons.customer_group_id` column.
- Group archive/rename behavior where assigned customers exist, and removing the customer role while a group is assigned, are not explicitly settled by D-156. If the implementation needs a policy for either case, stop and ask the owner; do not infer one.

### C. Android contact import

- Provide the approved one-time contact picker only in the new-person form on Android.
- Request contacts permission only after the user taps the import action.
- Import only the contact(s) explicitly selected by the user; never enumerate/store the address book.
- Allow selecting multiple contacts in one import action as specified by product design §14.
- If permission is denied or the platform API is unavailable, manual entry remains fully usable.
- Normalize and store phone numbers as ASCII; detect duplicate numbers and show the approved warning without silently merging people.
- Do not implement contact linking, background synchronization, two-way sync, or automatic updates from the phone book.

### D. People list

- Search by name and phone with Persian/Arabic character normalization and both Persian/English digit input support.
- Filters: all, customers, suppliers, debtors, creditors. A dual-role person must remain one row; receivable and payable contexts must remain distinct.
- Show the approved summary of gross customer receivables and gross supplier payables separately. Never net them into one balance.
- Each row shows name, role chips, authoritative balance/direction and last transaction date where valid source data exists.
- Sort by name, balance and last transaction.
- Preserve filters/sort on refresh and after returning from person details.
- Row actions must use only already implemented destinations/capabilities. Do not invent a payment, invoice, messaging or reminder workflow merely to make a shortcut appear functional.

### E. Person account surfaces

Implement the five approved surfaces from `person-account.md` §§4 and 10, preserving D-150 structural approval and D-151 visual approval:

1. Statement: document-date basis by default; explicit alternative date bases only where supported by the authoritative query; role context, filters, source links, distinct opening-balance row, debit/credit and running balance only when returned by the authoritative source; PDF export preserves date range, role context, filters and generated timestamp.
2. Invoices: show only source-backed invoice records and settlement states. Do not create invoice operations in this module.
3. Installments: show source-backed installment status/due-date/amount/paid/remaining fields. Partial cheque collection remains unavailable (C-3c).
4. Cheques: keep received/issued flows separate; display cheque lifecycle independently from debt-settlement status, preserve effective policy snapshot and holder/location history. Do not implement cheque posting/lifecycle operations here.
5. Profile/info: approved person fields, archive state and period-scoped sales/purchase summaries only where authoritative source data exists. Opening balance/history cannot be edited from this screen.

The shared account header, compact-on-scroll behavior, five tabs, mobile card treatment, empty/loading/error/stale/offline states, 320/360/400dp behavior, RTL and D-146 tokens are already specified. Do not reopen or independently redesign them.

## 4. Financial and data integrity constraints

- Person balances and statement running balances are derived from authoritative ledger/query results; never calculate or persist a UI-side balance.
- For a person with both roles, customer receivable and supplier payable are separate contexts and must never be automatically offset.
- Distinguish customer credit, independent customer overpayment, supplier advance and independent supplier overpayment exactly as D-110/D-114 require.
- Apply D-115 closed-period rules. No ordinary edit or posting into a closed period; corrections use linked, auditable events in the permitted open period.
- Opening balance is a financial event, not a free-standing mutable number. It must use the canonical balanced, atomic, idempotent posting path of D-165 (clauses 9–14) and preserve effective/document date, source/setup reference, actor, registration timestamp and audit metadata required by the owning rules.
- All money is integer Rial in storage/domain; Toman conversion is presentation-only. No floating-point money arithmetic.
- Every multi-write operation is atomic and duplicate-submission resistant. Do not add a parallel ledger or bypass the accounting services.
- Missing, stale, partial or failed financial data must not produce fabricated totals. Suppress affected figures and explain the unavailable/stale state.
- Pending cheques are not cash/bank. Cheque lifecycle and debt settlement are independent.
- Module-off rules are mandatory: hide cheque/installment entry points when those modules are disabled while preserving historical data.

## 5. Out of scope

- Sales/purchase invoice creation, editing or finalization (Module 5).
- Receipt/payment finalization, allocations, cheque issuance/clearance/return/transfer operations (Module 9).
- Partial cheque collection (C-3c).
- Contact linking/synchronization, two-way sync, automatic phone-book updates, configurable reminder center and expanded communication workflows from `person-account.md` §5.
- Customer loyalty/club, customer-specific pricing, multi-currency, multi-store, cloud sync, web/Windows contact import, marketing contacts and Stage 2 features.
- General ledger screens, trial balance, manual journal editing, automatic customer/supplier netting or bank-statement import.
- Any new financial, accounting, privacy, security or lifecycle decision.

## 6. Required implementation approach

- Inspect the existing `lib/features/people/data/person_repository.dart`, `PersonBalancesRepository`, accounting read repositories, schema migrations 0001–0020 and the merged 0021 after the gate. Extend existing contracts where appropriate; do not create a competing person repository or ledger.
- Keep domain validation and business logic in pure Dart. Flutter widgets must not own business calculations.
- Reuse `TransactionalUseCase`, idempotency, audit, versioning, migration and query patterns already established in the repository.
- Add a migration only if the approved data model demonstrably requires one; document why and test every supported migration baseline. Do not change unrelated schema or workflows.
- Use the existing contact storage model if it satisfies the approved requirements; do not add a new contacts subsystem.
- Use existing PDF/export infrastructure where available; if a required export dependency or contract is absent, report the gap rather than inventing a format or weakening privacy controls.

## 7. Mandatory tests

### Domain and repository
- Required/trimmed name; all role combinations; one person identity for dual roles; invalid/duplicate roles rejected.
- Built-in cash customer cannot be deleted/archived or receive an account; regular people with history archive instead of delete.
- Create/update/archive persistence, store isolation, optimistic concurrency and transaction rollback.
- Multiple contacts, primary contact behavior, phone normalization and duplicate-number warning.
- Customer group create/rename/archive/assignment, one effective group per customer, unassigned customer, store isolation and group changes affecting future pricing resolution only. Stop rather than invent unresolved archive/role-removal semantics.
- Opening balance (D-165 mandatory matrix): customer receivable and supplier payable mappings each produce a balanced journal; a dual-role person records independent openings without netting; zero amount creates no financial event; positive integer Rial validation; one effective opening entry per person-role; retry/idempotency and concurrent duplicate submission post once; posting is rejected after ordinary financial activity exists for the role; closed-period effective dates are rejected; missing or inactive mapping versions are rejected; atomic rollback leaves no partial rows on failure at every write stage; source reference, actor, timestamp and effective date are traceable; ordinary profile editing cannot modify a posted opening balance; and the approved correction/reversal path preserves the original history.
- Person balance and statement projections reconcile to authoritative ledger views; dual-role receivable/payable are never netted.
- Filters/search/sort, last-transaction ordering, missing/stale/partial-data behavior and source-document navigation.
- PDF export retains selected scope, Jalali date basis, role and filters; generated timestamp is present.

### Android/UI
- Contact permission requested only on explicit tap; denial, cancellation and unavailable plugin leave manual form usable.
- Only selected contact data is imported; multi-select works; duplicate phone warning is visible and non-destructive.
- RTL, Jalali dates, configured digit/currency display, 48dp touch targets, 320/360/400dp layouts, large text, light/dark/system parity.
- All five account surfaces: empty/loading/error/offline/stale/archived/no-phone states; filters survive refresh/tab changes.
- Cheque/installment module-off behavior and C-3c unavailability are tested.
- TalkBack semantics and Android device rendering tests required by D-7 are run or explicitly left open; do not claim visual QA complete without them.

### Regression and CI
- `python3 -m unittest discover -s database/tests -v`
- `flutter format` (same repository/CI command)
- `flutter analyze`
- Full `flutter test`
- Bundled SQLite and SQLCipher/database suites
- Android compile and Android database emulator suite
- CI green on the final PR head. Do not delete, skip or weaken existing tests.

## 8. Acceptance criteria

The module is delivered only when:
1. Every in-scope surface matches the approved product and UX artifacts and D-146/D-150/D-151 decisions.
2. Person master data, group assignment and contact import satisfy all approved rules.
3. Financial summaries and statements are sourced from authoritative ledger queries and reconcile; no fabricated or netted balances.
4. Opening balances use the approved immutable, balanced, atomic and idempotent posting path.
5. All mandatory tests pass and final-head CI is green.
6. Diff is scope-clean; no unapproved decisions, Stage 2 features, unrelated workflow changes or inventory status promotions.
7. D-7 device/accessibility QA is evidenced or clearly remains open.
8. Owner approval of Module 4 delivery is recorded separately from implementation and CI.

## 9. Stop conditions

Stop the affected slice and report before proceeding if:
- PR #27 is not merged and owner-approved, or migration 0021 is absent from current main.
- The canonical opening-balance posting path/account mapping is missing, inactive or ambiguous.
- A person-role change conflicts with a group assignment and no approved rule covers the case.
- A group with assigned customers is archived/deleted and the required behavior is not specified.
- An authoritative ledger query cannot provide a requested balance/date/source field.
- A contact API would require reading unselected contacts or broader permission than approved.
- A financial, accounting, cheque, installment, tax, privacy or security rule is not explicit in the references.
- Any change would require altering an approved screen composition or visual token.

## 10. Delivery protocol

- One fresh topic branch from current main and one PR to main.
- PR description lists scope, decisions applied, files changed, migration impact, test commands/results, CI links, unexecuted QA and open items.
- Review the full diff and CI; no merge without explicit owner authorization.
- Do not mark the module complete or start Module 5 until Module 4 acceptance evidence and owner approval are recorded.
