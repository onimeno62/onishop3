# Decision records

The canonical decision history is [decisions.md](decisions.md), currently recorded through D-164. Keep this file concise as a chronological record and index; maintain the current operational rule in its relevant specialist document.

## Where current rules live

Keep the structure intentionally small. Do not create one file or folder per decision.

- [Product design](../product/design.md): product scope, feature behavior, and user-facing requirements.
- [Calculations](../../skills/store-business-rules/references/calculations.md): money, rounding, invoice totals, installment allocation, cost, profit, and pricing.
- [Stock and accounts](../../skills/store-business-rules/references/ledger.md): stock movements, warehouses, persons, payments, cheques, expenses, and document lifecycle.
- [Security](../../skills/store-business-rules/references/security.md): local data protection, backup/restore, app lock, privacy, and permissions.
- [Persian UI](../../skills/store-business-rules/references/persian-ui.md): RTL, Jalali dates, Persian formatting, and localization.

The decision log preserves the complete chronological record. The linked specialist documents hold the current operational rules. Update the relevant existing document when a decision changes; add a new specialist document only when none of these can reasonably own the subject.

## Maintenance

- Preserve decision IDs and approved wording.
- Add new decisions with the next unused ID.
- Mark superseded decisions explicitly; do not delete historical decisions.
- Link decisions to affected product, architecture, business-rule, and UX documents.
- **Index update (2026-11-26):** D-149 records the owner's visual approval of 32 D-146 drafts plus Product List §12 and the two contrast dispositions. The canonical decision history and progress header now both record through D-149.

- **Index update (2026-11-29):** D-150 records the owner-delegated UX-06 dispositions and their explicit exclusions; specialist artifacts and the open-items register carry the operational scope.

- **Visual review update (2026-11-29):** D-151 records delegated approval of 11 Batch 2 visual specifications; 11 other rows remain Draft due explicit upstream/technical dependencies. D-7 QA remains separate.


- **Visual review update (2026-11-29):** D-152 approves the D-146 visual specifications for five onboarding surfaces and the More landing screen under delegated UX authority. Current Screen Inventory visual totals are 66 Approved / 11 Draft / 17 Missing; D-7 QA remains open.


- **Assistant UX update (2026-11-29):** D-153 approves the bounded Stage 1 Assistant scope, wireframes, behavior and visual specifications for four inventory rows. Current totals: 70 Approved / 11 Draft / 13 Missing; technical scheduling/persistence and D-7 QA remain open.


- **Settings visual update (2026-11-29):** D-154 approves Regional display, module toggles, navigation/Home customization and Theme/appearance. Current totals: 74 Approved / 12 Draft / 8 Missing; Settings landing/group index remains Draft.


- **Readiness update (2026-12-12):** D-130 audit v4 remains **Conditional Go**. D-155 records delegated acceptance of audit v4 and disposition of C-15; all 12 Draft-Vis rows deliberately remain Draft. The n-9/n-10 one-line corrections are applied on the Stage-1 readiness-finalization branch: three Assistant Req values now use `Approved` (without changing approval status), and the decision-log progress header records D-155. C-B, the updated-main CI residual and the explicitly authorized PR integration remain outstanding.
- **D-155 (2026-12-12):** records delegated acceptance of the D-130 v4 Conditional-Go baseline and a conservative C-15 disposition; no unresolved financial, accounting, tax, inventory, security or engineering decision is resolved by this record.


- **C-4 / Module 3 decision update (2026-12-17):** D-156…D-162 close all seven Stage 1 pricing rules; D-163/D-164 close the two category-attribute rules that gate Module 3. Current operational rules are in `product-pricing.md` and `product-categories-variants-warehouses.md`; C-5 §7-4 (variant select/scan UX for invoices) and §7-5 (additional location-based reporting) remain open/out of Module 3.
