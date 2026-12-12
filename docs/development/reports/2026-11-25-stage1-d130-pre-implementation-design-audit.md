# Stage 1 Pre-Implementation Design Audit — D-130

**Report date:** 2026-11-25
**Auditor:** chat.z.ai implementation/coordination agent (first audit per D-130)
**Audit mode:** Read-only. No application code, tests, migrations, production configuration, approved decision, or screen status was changed by this audit. The only repository writes in this pass are the UX-06 deliverables committed before the audit (commits `2f79adf`, `d805453`) and this report file itself.
**Gate:** D-130 — Comprehensive design audit before main implementation.

---

## 1. Executive summary and recommendation

**Recommendation: Conditional Go.**

The Stage 1 design baseline is coherent, traceable, and sufficiently specified in structure: the decision log through D-148 is consistently reflected in the derived documents, the screen inventory now carries a per-row, per-dimension status register (96 rows, `ui-screen-inventory.md` §7), every in-scope screen has a named owning artifact and a source-backed status, and the previously missing screen-level compositions (invoices, orders, fulfillment, returns, category/tag/attribute management, people list/form, POS connected flow, inventory receipt, inter-warehouse transfer) now exist as a Draft package derived strictly from approved owning specs. No Blocker — a missing or contradictory requirement that makes safe implementation impossible or risks corrupting financial, stock, or document data — was found.

The "Conditional" part is not a formality; it is the honest state of the design:

1. The new UX-06 compositions package is **unreviewed by the owner**. Per backlog rule 6 and the anti-loop rule, no row may advance beyond Draft without recorded owner approval. The audit cannot grant that approval.
2. A bounded set of owner decisions remains explicitly open (statutory/tax fields, pricing §7, categories §7, payment-dialogs §9, warehouse §10, more-menu §8, settings §13, home §8, reports-landing §8, debtors historical-balance source, app-lock policy, assistant scope). Each is bounded to its module and none changes Stage 1 scope.
3. CI on the branch is red for a documented, non-design reason (hosted-runner assignment failures), and the repository has no verified green test run. This is a repository-readiness gate, not a design defect, but main implementation must not start without a proven test path.
4. PR #13 is open and unmerged; the documentation baseline itself must be integrated into `main` with the owner's explicit merge authorization before Phase C.

Consequently, implementation of **no module** may start until condition set C-1 (owner review/approval) is satisfied; module-specific Majors bound their own modules only. No project-wide Blocker remains.

## 2. Scope and revision audited

- **Repository:** `onimeno62/onishop3` (private).
- **Branch:** `docs/ux-product-inventory-continuation` (PR #13 head).
- **Revisions:** audit performed against head `d8054539b37134937924b0c9e5687b1802391ed6`; the two UX-06 deliverable commits audited in place are `2f79adf8ad6a046c765a60854544d6d583ac07c6` (UX-06 screen compositions package) and `d805453` (inventory §7 register + backlog update).
- **Base state:** `main` @ `fac024d13e057f71c71cd7eaa6a45ef96ae44d0d`; PR #13 open, unmerged, reported mergeable, one commit behind `main` (reference-image commit).
- **Documents read in full during this pass:** `AGENTS.md`; `docs/project/project-operating-instructions.md`; `docs/product/design.md`; `docs/development/stages.md`; `docs/ux/design-workflow.md`; `docs/ux/pre-implementation-design-audit.md`; `docs/ux/ui-screen-inventory.md`; `docs/ux/stage1-ux-completion-backlog.md`; `docs/ux/design-system-stage1.md`; `docs/ux/sales-and-purchase-invoices.md`; `docs/ux/purchase-and-sales-orders.md`; `docs/ux/sales-fulfillment-and-delivery.md`; `docs/ux/purchase-and-sales-returns.md`; `docs/ux/product-categories-variants-warehouses.md`; `docs/ux/person-account.md`; `docs/ux/inventory-receipt-and-warehouse-transfer.md`; `docs/ux/collapsible-checkout-bar.md`; `skills/store-business-rules/SKILL.md`; `skills/store-business-rules/references/ledger.md`; `skills/store-business-rules/references/persian-ui.md`.
- **Documents relied upon via the approved derived documents (inventory rows / backlog §7 pass records) rather than re-read this pass:** `warehouse-details.md`, `more-menu-stage1.md`, `settings-stage1.md`, `debtors-report-stage1.md`, `home-dashboard-stage1.md`, `reports-landing-stage1.md`, `smart-assistant-stage1.md`, `backup-restore-stage1.md`, `app-lock-stage1.md`, `onboarding-stage1.md`, `payment-dialogs.md`, `cash-bank-checks-and-reconciliation.md`, `sales-report.md`, `inventory-report.md`, `purchase-report.md`, `stocktake-and-adjustment.md`, `inventory-document-corrections.md`, `simple-cash-expense-stage1.md`, `barcode-and-receipt-device-states-stage1.md`, `product-list.md`, `product-details.md`, `product-form.md`, `stage1-end-to-end-workflow-map.md`, `product-inventory-entry-points.md`, `product-pricing.md`. This is recorded as limitation L-2 below.
- **Out of audit scope:** code, database schema, migrations, and CI implementation correctness (no code changes exist on this branch; the branch is documentation-only — verified by the PR file list and commit messages).

## 3. Skill inventory (audit spec §3)

**Available and invoked:**

| Skill / capability | Status | Purpose in this audit |
|---|---|---|
| `store-business-rules` (repository skill) | Read and applied | Domain invariants for every audited surface: money as integer Rial, stock derived from movements, documents final/cancelled-not-deleted, ledger-derived balances, cheque lifecycle, allocation rules. `SKILL.md`, `references/ledger.md`, and `references/persian-ui.md` were read in full; `SKILL.md` non-negotiables 1–11 were used as audit criteria for §4.5. |
| GitHub repository access (authenticated git + API) | Used | Reading all documents at the exact branch head; verifying PR #13 state, commits, and CI check-run payloads (runs `45488304401`/`45488304410`; jobs with `runner_id: 0`, zero steps). |

**Relevant but not used / not available:**

| Capability | Status | Reason |
|---|---|---|
| `references/calculations.md`, `references/security.md` (skill references) | Not read this pass | The audit's deeply-verified domains (documents, payments boundaries, stock lifecycle) are covered by `ledger.md`; pricing/tax math and storage security remained open items where no design claim was audited. Listed as limitation L-3. |
| Specialized UX/accessibility review, architecture-review, security/privacy, testing-strategy skills in the chat.z.ai environment | Not installed | The environment provides general analysis capability only. Per audit spec §3.4, no specialized skill is claimed beyond the repository skill above. Accessibility/security review below is therefore evidence-based document review, not a specialist certification. |
| Image/mockup generation | Not used | Not required: the audit reviews text/component specifications; D-146 tokens are the approved visual baseline. |

## 4. Screen inventory status per screen (audit spec §6.4)

The authoritative per-screen register is `ui-screen-inventory.md` §7 (96 rows, families 7.A–7.H), produced and committed in this pass. The audit verified its method (owning-artifact evidence per row; §1 vocabulary; no approval claimed without a record) against the underlying documents. Family-level summary:

| Family | Rows | Req approved | Spec complete | WF approved | WF drafted (Package) | Vis outstanding (Draft/Missing) | Blocked rows |
|---|---|---|---|---|---|---|---|
| 7.A App shell / onboarding / home | 15 | 14 | 9 | 2 | 0 | 13 | 1 |
| 7.B Products and pricing | 13 | 13 | 13 | 11 | 1 | 13 | 0 |
| 7.C Warehouses / inventory | 14 | 14 | 12 | 9 | 3 | 14 | 0 |
| 7.D Sales / POS / invoices / fulfillment | 16 | 16 | 16 | 4 | 9 | 16 | 0 |
| 7.E Purchases / supplier | 8 | 8 | 8 | 2 | 5 | 8 | 0 |
| 7.F People / accounts / payments / cheques | 13 | 13 | 13 | 4 | 2 | 13 | 0 |
| 7.G Reports / backup / security | 12 | 12 | 7 | 4 | 0 | 12 | 3 |
| 7.H Expense / peripherals | 3 | 3 | 3 | 3 | 0 | 3 | 1 |
| **Total** | **96** | **93** | **81** | **39** | **22** | **92** | **5** |

Interpretation: 93/96 rows have an approved product requirement (3 rows are bounded by unconfirmed Stage 1 destinations — global search/notifications — or owner-bounded scope). 92 rows still owe per-screen visual application review under the approved D-146 tokens — this is the single largest remaining work type and it is exactly what the D-146 approval anticipated ("per-screen application and device verification remain in UX-06"). 5 rows are Blocked by explicit engineering/security/financial gates (backup restore, app-lock policy, debtors balance source, store-profile change flow, D-097 expense gates).

**Audit conclusion on the inventory:** statuses are evidence-based and correctly conservative. The audit found no row claiming Approved or Ready without a recorded owner approval, and no row whose incompleteness is invented from an old baseline label.

## 5. Workflow coverage matrix (audit spec §6.5)

The connected-flow baseline is `ui-screen-inventory.md` §6.2 (21 workflows). Cross-checking that matrix against the UX-06 Package and the owning specs:

| Workflow | Source → destination screens | Coverage after this pass | Remaining dependency |
|---|---|---|---|
| First run | Launch → onboarding → setup → Home | Draft package exists (onboarding-stage1.md); connected path mapped | Owner review + visual |
| Product lifecycle | Product list → quick-add/full form → details → archive | Approved (D-142/143/134/135–141); routes verified | Owner visual review |
| Initial stock | Product → opening receipt → finalize | Package §11 receipt composition | Opening-inventory reason codes (domain); owner review |
| Inventory receipt | Purchase → receipt lines → review → finalize → receipt detail | Package §11 | Domain reason codes; owner review |
| Internal transfer | Location move (inside one warehouse) | Approved in warehouse-details.md; bounded §10 items open | Owner-bounded UX details |
| Stocktake/correction | Count → differences → finalize → correction | Approved UX | Domain/implementation clarifications |
| Quick sale | Product list → cart → checkout → payment → finalize → receipt | **Package §10 connected flow mapped** (previously the largest unmapped path) | Owner review; payment-dialogs §9 cases |
| Mixed settlement | Checkout → multi-method → allocation → finalize | Package §10 + payment-dialogs approved patterns | §9 named cases (partial cheque, supplier overpayment naming, insufficient cashbox) |
| Sales order/fulfillment | Order → details → fulfillment → history | **Package §4/§5** | Owner review |
| Sales return | Invoice → eligible lines → disposition → finalize → history | **Package §6** | Owner review; disposition balance support (domain) |
| Purchase/order/receipt | Supplier → PO → invoice → receipts → payment | **Package §3/§4/§11** | Owner review |
| Supplier return | Purchase → eligible lines → finalize → history | **Package §7** | Owner review |
| Receive customer payment | Person/invoice/installment → receipt dialog → allocation → finalize | Approved dialogs + documented wireframes; three entry contexts mapped | Partial-cheque-collection policy (owner) |
| Pay supplier | Obligation → payment → allocation → ledger | Approved dialogs; entry mapping done | Three §9 open questions |
| Cheque lifecycle | Register → events → reversal → history | Approved lifecycle (D-006/007/122/127) | None new; state validation during screen mapping |
| Cash/bank control | Overview → transfer/count/reconciliation → ledger | Approved twelve UX decisions | Screen visual mapping; bank import format (engineering) |
| Reports and drill-down | Landing → report → source records → return | Landing approved (D-131); report specs approved | Cash-flow-report choice; recent/saved reports (owner) |
| Simple cash expense | Entry → review → atomic finalize → trace | D-097 flow documented | §10 financial gates (authoritative cash definition, D-114 mapping, atomicity, categories, attachments, D-115) |
| Backup/restore | More → Backup Center → create/validate → restore → result | Approved flows + text wireframes + AC | §10 security/engineering gates |
| App protection | Setup → unlock → timeout → recovery | Text wireframe + AC | Failed-attempt/recovery policy; masking scope (owner); Keystore/biometric validation (engineering) |
| Receipt/scan peripherals | Permission → operate → fallback → print result | Text wireframes + exception states | §9 real-device validation; owner review |

**Coverage verdict:** every Stage 1 workflow now has an end-to-end screen path with a named source and destination, a terminal state, and an explicit remaining dependency. No workflow terminates in an undefined state.

## 6. Findings

Severity per audit spec §5. Every finding names its evidence.

### 6.1 Blockers

**None found.** The audit specifically checked for missing or contradictory requirements that would make safe implementation impossible or risk corrupting financial, stock, or document data. The financial/stock invariants are consistently restated across `SKILL.md` (non-negotiables 1–11), `ledger.md`, the owning UX specs, and `stages.md` implementation gates; finalization atomicity, immutability, reverse-then-reregister correction, idempotency, and no-negative-stock rules appear wherever relevant, and the new compositions package restates rather than weakens them.

### 6.2 Major findings (resolve/bound before the affected module starts)

| ID | Finding | Evidence | Affected module(s) | Consequence | Recommended correction |
|---|---|---|---|---|---|
| M-1 | The UX-06 compositions package (22 rows: invoices, orders, fulfillment, returns, category/tag/attribute management, people list/form, POS flow, receipt, transfer) is new Draft content with **no owner review yet**. | `stage1-ux06-screen-compositions.md` header/status; inventory §7 register; backlog rule 6 | All modules touched by the package | Implementation against unreviewed compositions risks rework and silent scope drift | Owner review round on the package; record approvals/corrections per row; only then may those rows advance beyond Draft |
| M-2 | Owner-decision items remain open and are required inputs for module-level implementation: invoice statutory/tax/backdating/discount limits (invoices §9); pricing §7 rules; categories §7 six items; payment-dialogs §9 three cases; warehouse §10 bounded UX details; more-menu §8; settings §13 seven items; home §8; reports-landing §8; assistant scope; app-lock failed-attempt/recovery and masking scope. | Each cited in inventory §7 rows and Package §14 register | Products/pricing; sales; payments; warehouse; navigation; settings; reports; assistant; security | Modules cannot be implemented completely while their bounded decisions are unresolved | Owner decision round per module, immediately before that module's implementation gate; do not batch-resolve unrelated decisions |
| M-3 | Debtors report is Blocked on the historical balance source (financial/technical dependency) even though aging is resolved by D-145; definitive overdue-day buckets must not be displayed until both are resolved. | `debtors-report-stage1.md` via inventory §7.G row; D-145 | Reports (debtors) | Displaying invented aging from a non-authoritative balance would violate ledger-derived-balance invariants | Resolve the balance source in the financial domain before implementing the debtors screen |
| M-4 | CI is red on every recent head for hosted-runner assignment failures (`runner_id: 0`, zero steps, 1–2 s runtimes; rerun attempt 2 on 2026-11-24 and run on 2026-11-25 head `2f79adf`/`d805453` show the same pattern). No test has actually executed. This is not a design defect, but main implementation must not start without a proven test path (stages.md: "Tests must precede calculation implementation"). | Check-runs for heads `2f79adf`, `d805453`; runs `45488304401`/`45488304410`; documented isolation evidence (PR #14 bare-echo failures) | Project-wide (repository readiness) | Implementation without working CI/test execution violates the project's verification protocol | Owner-side Actions settings/usage/billing and runner availability check; verify a green run before Phase C |
| M-5 | PR #13 is open and unmerged; the entire audited baseline exists only on the PR branch. | PR #13 state (open, 50 files, head `d805453`) | Project-wide | Phase C must branch from an updated `main` containing this baseline | Owner review + explicit merge authorization of PR #13 after M-1/M-2 disposition |

### 6.3 Minor findings

| ID | Finding | Evidence | Recommended correction |
|---|---|---|---|
| m-1 | `skills/store-business-rules/references/persian-ui.md` §Navigation still describes the **pre-D-131 navigation**: bottom tabs "Home, Sales, Products, **Persons**, More" and "More contains: purchases, expenses, cheques, **sales contacts**, reports, warehouses…". This contradicts the approved five-slot model with a configurable fourth slot and reports as an independent destination (D-131/D-132, `dashboard-and-navigation.md`, design §19), the Stage 2 status of sales contacts, and the D-097-only expense scope. The later decisions govern, but the stale text can mislead the implementation agent. | `persian-ui.md` Navigation section vs `dashboard-and-navigation.md`/D-131/D-132/design §19/stages.md | Owner-authorized correction of the persian-ui.md navigation section to reference the approved five-slot model and current More contents |
| m-2 | The audit could not read `docs/decisions/decisions.md` verbatim (303 KB, no partial-fetch mechanism; repository search index returned no results). D-125–D-148 contents were verified through the approved derived documents that quote their scopes (backlog §3.1/§3.5, inventory rows, PR #13 body). Risk of divergence between this audit's understanding of decision wording and the log itself is low but nonzero. | File size + search attempts during this pass | Spot-verify D-130/D-144–D-148 wording against the log during the owner review round |
| m-3 | Limitation L-2 (§2): 25 owning documents were relied upon via the reconciled inventory rows/backlog rather than re-read this pass. The inventory rows for those documents were themselves produced by prior recorded reconciliation passes (2026-11-16/2026-11-20) and were internally consistent in every cross-check performed, but they were not independently re-verified line-by-line. | Document list in §2 | Owner review round includes spot-checks of the highest-risk rows (payments, backup, app-lock) against their owning docs |
| m-4 | The compositions are packaged in a consolidated UX-06 document rather than appended inline to each owning artifact. This preserves the owning specs untouched (audit-safe) but means each owning document does not yet carry its own composition section. | `stage1-ux06-screen-compositions.md` vs owning docs | After owner review, either accept the package as the composition reference of record (recorded in the inventory) or authorize inline integration |
| m-5 | Tax semantics have two distinct layers that implementers must not conflate: the product-approved optional generic tax setting behind a toggle (design §9 calculation order; design §20 settings) versus statutory Iranian VAT/statutory invoice fields explicitly **not** approved and blocked by invoices §9.6. | design.md §9/§20; `sales-and-purchase-invoices.md` §9.6 | Keep the distinction explicit in the settings and invoice specs during the owner review round |

### 6.4 Observations

| ID | Observation | Evidence |
|---|---|---|
| O-1 | Decision traceability is strong: every inventory row names its owning artifact and section; D-142–D-148 closures are consistently reflected; the anti-loop rule is respected (no re-approval requests for closed scopes). | Inventory §2/§7; backlog §3.5; Package §1 |
| O-2 | The D-146 token system is complete and internally consistent (light/dark pairs, contrast calculations recorded, semantic status separation, restrained elevation), and the package applies it without creating a second skin. | `design-system-stage1.md` §§2–4, §8.1, §9; Package §13 |
| O-3 | Financial/stock safeguards are uniformly restated in the new compositions: atomic finalization, idempotency, immutability, reverse-then-reregister corrections, no negative stock, no over-receipt, in-transit not shown as available, no automatic refund from stock returns, D-110 overpayment choice, partial-cheque collection kept unavailable. | Package §§2–12; `ledger.md`; owning specs |
| O-4 | The documented CI failure pattern (empty steps, `runner_id: 0`, 404 BlobNotFound logs, bare-echo failures on PR #14) is a coherent isolation evidence chain; it is unrelated to documentation content. | Backlog §7 CI entries; check-run payloads of this pass |
| O-5 | `docs/product/design.md` §11 financial-tab content describes Stage 2 material inside a Stage 1-approved section; `stages.md` and inventory §6.4 already bound this correctly. Known and bounded; no action needed beyond existing documentation. | design.md §11; stages.md Stage 2; inventory §6.4 |

## 7. Cross-document contradictions and stale references

Beyond m-1 and O-5 above, the audit cross-checked decision-scope statements across `AGENTS.md`, the operating instructions, `stages.md`, the backlog, and the inventory:

- **Consistent:** Stage 1 scope and exclusions (`stages.md` ↔ design §6 ↔ backlog §4 ↔ inventory §3); D-097 expense boundary; one-skin/Light-Dark-System boundary (D-133/D-146); Product List and Product Details closure scopes (D-142–D-148); returns' financial separation; receipt vs invoice separation; two-step transfer lifecycle; cheque policy snapshot rules (D-006/007/122/127 as reflected in ledger.md and person-account.md §4.6).
- **Stale reference (m-1):** persian-ui.md navigation section.
- **Bounded historical text (O-5):** design §11 financial tab.
- No contradiction was found that changes scope, financial behavior, stock behavior, or document lifecycle.

## 8. Domain reviews (audit spec §§4.5–4.8)

**Business rules and data integrity (§4.5).** UI behavior agrees with approved accounting/inventory rules in every audited surface: totals and balances are domain-derived (SKILL 1/2/7; ledger.md); drafts have no effects; finalization is atomic and idempotent; finalized documents are immutable and corrected via linked workflows; stock enters/exits only through canonical documents; the UI never computes authoritative values. No screen implies an operation the domain cannot support. One dependency is explicit: transfer in-transit/discrepancy ledger representation (§5.5.1) must be resolved by the domain before implementation of that screen — the UX correctly does not invent it.

**Architecture and technical feasibility (§4.6).** Screen responsibilities align with the offline-first Flutter architecture; all specified capabilities (Android contact picker at tap-time, camera/keyboard-wedge scanning, ESC/POS over Bluetooth/USB, local backup files) are technically plausible on Android-first; no screen requires hidden network dependencies; performance constraints are embedded in the design system (§8: no blur/glass, restrained animation, lazy lists). Unresolved technical items are tracked as gates, not design gaps (in-transit ledger representation, SQLCipher package selection per D-112, backup format validation per D-113, peripherals §9 device tests).

**Localization, privacy, security (§4.7).** Persian RTL is structural (persian-ui + design system §7): Jalali pickers with Persian months, Persian/Latin digit setting with input normalization, LTR isolation for codes/phones/barcodes, no fixed-width labels. Privacy/security posture is consistent with D-057/D-109/D-112/D-113: optional encryption with clear warnings, permissions requested at use, no full card numbers/PINs, sensitive-operation extra password is an explicitly open owner decision (not assumed), errors do not expose internals in the audited specs.

**Testability and acceptance (§4.8).** Every important flow carries acceptance criteria traceable to its owning spec (register AC column); critical invariants have positive/negative/boundary/reversal scenarios in the owning docs (e.g., returns §6 exceptional states, receipt §2.6, transfer §3.6, invoices §7); UI states are specified without fake data (persian-ui quality checklist: "No fake numbers"); test responsibilities follow stages.md (pure-Dart calculation tests first, Python SQLite schema tests, Android emulator E2E, APK build). No test was executed in this audit (documentation-only branch) — verified state, not a claim.

## 9. Evidence and limitations register

- **L-1 (method):** all statuses derive from repository documents at head `d805453`; no prior chat summaries were used as evidence.
- **L-2 (coverage):** 25 owning documents were verified through the reconciled inventory rows/backlog rather than re-read line-by-line (m-3).
- **L-3 (skill coverage):** `calculations.md` and `security.md` were not read this pass (§3).
- **L-4 (decision log):** `decisions.md` was not read verbatim (m-2).
- **L-5 (CI):** check-run evidence is API-derived; log bodies were not retrievable (`404 BlobNotFound` per prior passes; consistent with empty-step jobs).
- **L-6 (visual):** no rendered mockups exist or are claimed; the visual baseline is the D-146 token system plus per-screen application notes, all Draft pending owner review.

## 10. Recommended remediation order

1. **Owner review round on the UX-06 package and register** (M-1): approve/correct Package §§2–12 row by row; record approvals or new decisions with next IDs; resolve m-1 (persian-ui navigation text) and m-4 (packaging decision) in the same round.
2. **Owner decision round per module** for the M-2 bounded items, ordered by intended implementation order (products/pricing → sales/invoices → payments → warehouse/inventory → reports → backup/security → assistant → peripherals), each immediately before that module's gate.
3. **Owner-side CI repair** (M-4): Actions settings/usage/billing and runner availability; verify one green run of the existing workflows before Phase C.
4. **PR #13 integration** (M-5): owner review of this audit report + the package; explicit merge authorization; verify `main` head and CI after merge.
5. **Phase C entry:** fresh implementation branch from updated `main`; module-by-module implementation behind each module's approved UX/UI gate with its listed engineering dependencies (stages.md implementation gates) resolved first.

## 11. Exit-gate mapping (audit spec §8)

- **No-Go condition (any Blocker, or insufficient evidence):** not met — zero Blockers; evidence recorded with explicit limitations L-1–L-6.
- **Conditional Go condition (no project-wide Blocker; isolated Majors bounded to affected modules):** **met** — M-1/M-2/M-3/M-4/M-5 are bounded and owned; M-1 and M-5 are project gates already required by the backlog and `AGENTS.md` workflow.
- **Go condition (all Blockers resolved; Majors resolved or explicitly bounded; inventory complete; owner explicitly approves):** the inventory is complete and Majors are bounded, but the **owner's explicit approval of this report and of the UX-06 package is not yet recorded** — therefore Go cannot be claimed by the auditor.

**Final recommendation: Conditional Go**, with implementation of every module held until condition set C-1 (items 1–4 above, culminating in the owner's explicit approval) is satisfied. The affected-module blocking of M-2/M-3 items applies per module as listed.
