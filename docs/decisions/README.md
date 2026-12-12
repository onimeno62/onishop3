# Decision records

The canonical decision history is [decisions.md](decisions.md), currently recorded through D-154. Keep this file concise as a chronological record and index; maintain the current operational rule in its relevant specialist document.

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


- **Readiness update (2026-12-12):** the D-130 audit v4 (`docs/development/reports/2026-12-12-stage1-d130-pre-implementation-design-audit-v4.md`) re-verified the full decision log end-to-end, recorded real green CI runs at the PR #19 head `e649f7fa` (2026-12-05) and the PR #20 head `3d11f8b0` (2026-12-11) — all four jobs each — plus 51/51 passing local SQLite tests on `main` @ `fac024d`, and updated register D-1 evidence. Verdict: **Conditional Go** (C-A / C-B / C-C residual / C-D). Two one-line corrections are recorded as findings n-9/n-10 pending apply: the `decisions.md` progress header (line 14) still reads D-150 and must be corrected to D-154, and three §7 Screen Inventory rows carry an out-of-vocabulary Req value.