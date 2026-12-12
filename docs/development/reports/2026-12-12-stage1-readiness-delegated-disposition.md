# Stage 1 Readiness — Delegated Owner Disposition (2026-12-12)

**Purpose:** Record the owner's instruction to delegate the remaining decisions needed to prepare oniShop Stage 1, reconcile audit v4 with the live PR chain, and preserve all implementation and merge gates.

## 1. Authority and decision boundary

On 2026-12-12, the owner instructed the coordinator to make the decisions needed to prepare Stage 1. This disposition is recorded as D-155.

The delegation is applied to readiness governance and bounded UX disposition. It does **not** silently resolve the financial, accounting, tax, inventory, security, or unresolved engineering decisions that D-150 explicitly reserved. Those remain module-scoped gates. No migration, schema, approved business rule, security policy, or product scope is changed here.

## 2. Audit v4 disposition — C-A

- D-130 audit v4 is accepted as the current readiness baseline.
- Its verdict remains **Conditional Go**, not Go.
- C-15 is dispositioned: all 12 current Visual-Draft rows were reviewed and deliberately remain Draft. None is promoted without its upstream specification or domain/device contract.
- This satisfies C-A under the owner's delegation and is recorded in D-155 and the UX-06 open-items register.
- D-7 Android rendering, TalkBack, font-scale, contrast and older-device QA remains a separate completion gate.

## 3. Twelve Visual-Draft dispositions

| Screen / surface | Disposition | Remaining gate |
|---|---|---|
| Price selection during sale | Remain Draft | C-4 pricing rules |
| Warehouse details — overview | Remain Draft | D-11 metric contract |
| POS product search / barcode handoff | Remain Draft | D-6 device/scanner contract |
| Payment and mixed-settlement dialogs | Remain Draft | C-3a / C-3b; C-3c unavailable |
| Purchase payment / allocation | Remain Draft | C-3a / C-3b; C-3c unavailable |
| General receipt dialog | Remain Draft | C-3a / C-3b; C-3c unavailable |
| Installment receipt dialog | Remain Draft | C-3a / C-3b; C-3c unavailable |
| Supplier payment dialog | Remain Draft | C-3a / C-3b; C-3c unavailable |
| Bank reconciliation | Remain Draft | D-9 import contract |
| Settings landing / groups | Remain Draft | landing visual specification incomplete; B-3 limits preserved |
| Barcode scan interaction | Remain Draft | D-6 device/scanner contract |
| Receipt preview / print options | Remain Draft | D-6 printer contract |

The 12-row count and source gates are taken from audit v4 §4 and ui-screen-inventory.md §7. This is a conservative disposition, not a visual approval.

## 4. Audit findings n-9 / n-10

Applied on this branch:
- ui-screen-inventory.md §7 lines 337, 341 and 342: Product-requirement values changed from the invalid vocabulary value Complete to Approved. No visual, UX, or implementation status changed.
- decisions.md progress header changed from D-150 to D-155.
- Decision index and UX index updated to match.

The audit v4 report remains immutable; this note records the follow-up corrections.

## 5. Live PR integration map

The audit v4 snapshot predates PR #21 and PR #22. Current Stage 1 integration requirements are:

**Stacked documentation chain:** #13 → #15 → #17 → #18 → #21 → #23.

**Independent Stage 1 PR:** #19 (manual database-workflow dispatch).

**Duplicate / not a prerequisite:** PR #20 adds project-operating-instructions.md, but PR #13 already contains the exact same file blob (SHA 6f6e568ec875d65072f0defc6b5add9e38c07795; independently fetched from both heads). Keep #20 out of the mandatory merge set; after #13 is integrated, #20 may be closed as redundant.

**Not a Stage 1 prerequisite:** #22 is a historical test-environment report. It may remain open for archival review and is excluded from the Stage 1 readiness merge set.

All PRs must receive diff and CI review. Merge remains prohibited until the owner explicitly authorizes it. No PR is merged by this disposition.

## 6. Remaining global and module gates

- **C-A:** dispositioned by D-155.
- **C-B:** C-3a, C-3b, C-4, C-5, C-11 and C-12 remain open and block only their affected modules/surfaces.
- **C-C residual:** after the required PRs are owner-authorized and merged, run all four required CI jobs on the updated main ref itself. Earlier green runs at PR #19/#20 heads do not satisfy this residual.
- **C-D:** owner-authorized integration of the Stage 1 PR set, followed by verification of updated main.
- **Module 1:** prepared, not started. It becomes startable only after the global gate is satisfied. D-10 SQLCipher key creation/rotation/unavailable-key verification remains an in-module task and must not enable encryption by default.

## 7. Explicit non-actions

No code, schema, migration, business rule, security policy, or Screen Inventory approval status was changed. No tests were represented as newly run. No merge, implementation start, or Go declaration is authorized by this report.
