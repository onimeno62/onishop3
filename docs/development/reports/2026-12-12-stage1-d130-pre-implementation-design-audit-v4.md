# Stage 1 Pre-Implementation Design Audit — D-130 (refresh v4)

**Report date:** 2026-12-12
**Auditor:** chat.z.ai implementation/coordination agent (fourth audit pass per D-130, on the owner's Stage-1-readiness mission)
**Audit mode:** Read-only. No code, test, schema, migration, production configuration, approved decision, or Screen Inventory approval status was changed by this audit. The separate documentation-alignment commits on this branch (decisions README, handoff refresh, register D-1 evidence note) are the owner-mandated sync deliverables and are enumerated in §9 of this report; the audit verified them without further modification.
**Relationship to prior reports:** v1 (`2026-11-25-…audit.md`), v2 (`…-v2.md`) and v3 (`2026-11-27-…audit-v3.md`) are preserved verbatim as historical records; nothing in them was rewritten. Their findings M-1…M-5, m-1…m-5, n-1…n-8, L-1…L-7″, O-1…O-5 are dispositioned below against the current repository state.

---

## 1. Executive summary and updated recommendation

**Recommendation: Conditional Go** (verdict unchanged; the evidence base is materially stronger than v3, and the remaining conditions are now four and precisely bounded).

Since audit v3 (head `45cc4e9`, pre-D-150), the repository state advanced through four recorded decisions and one real CI recovery:

1. **D-150 (2026-11-29):** owner-delegated UX-06 dispositions — onboarding §9 WF/Beh, Sales Invoice List trailing per-row overflow trigger, no warehouse overflow, reconciled More destinations, «پایان روز» financial group, bounded read-only Assistant, Settings search per product design §20, person-account §4 composition; B-1/B-2/B-4/B-5 approved in scope, B-3 partial. Explicitly not decided: C-3a, C-3b, C-4, C-5, C-11, C-12.
2. **D-151–D-154 (2026-11-29):** delegated visual approvals of 11 Batch-2 specs, 6 onboarding/More specs, 4 Assistant specs and 4 Settings-control specs. Screen Inventory Visual totals moved 49/22/23 → **74 Approved / 12 Draft / 8 Missing** across 94 rows; zero rows Implementation-ready.
3. **CI recovery (evidenced this pass):** the hosted-runner assignment failure recorded in the register's D-1 (`runner_id=0`, 1–4 s failures, empty steps) no longer reproduces. Two independent, fully executed green runs exist on branch heads derived from `main` (see §8).
4. **New local test evidence (executed this pass):** the Python SQLite suite passes on `main` code (§8.3).

No project-wide Blocker exists. The remaining conditions for a full Go are exactly C-A, C-B, C-C(remaining), C-D in §11.

## 2. Scope and revision audited

- **Repository:** `onimeno62/onishop3`.
- **Revision:** documentation state at branch `docs/stage1-d130-v4-readiness-2026-12-12` tip `ed9fc1089f71e962a3cd0c7c34274387166a26bc` (= PR #18 head, the top of the stacked chain PR #13 `2e3f929d` → #15 `5341f70b` → #17 `1932d3ae` → #18 `ed9fc108`). `main` @ `fac024d13e057f71c71cd7eaa6a45ef96ae44d0d` (2026-11-13) is **unchanged** and un-advanced; commit `e649f7fa` (2026-12-05) is the head of PR #19 only, **not** of `main`.
- **Code identity (verified by `git diff` this pass):** `origin/main` vs the stack tip over `lib/`, `database/`, `test/`, `pubspec.yaml`, `android/`, `.github/` → **empty diff**. The entire documentation stack carries zero code changes. Therefore the green CI runs on PR #19/#20 heads (which differ from `main` only by a 1-line workflow edit and docs, respectively) test exactly the code state of the audited stack tip.
- **PR states verified this pass (API):** PR #13, #15, #17, #18, #19, #20 all **open, unmerged**; no recorded reviews on #13/#20; `e649f7fa`'s only change is `.github/workflows/sqlite-database.yml` (+1 line, `workflow_dispatch`). PR #20 (created 2026-12-11) adds `docs/project/project-operating-instructions.md` on a branch based on `main`.
- **Documents read in full this pass (primary evidence):** `AGENTS.md`; `docs/project/project-operating-instructions.md`; `docs/product/design.md` (end-to-end); `docs/development/stages.md`; `docs/decisions/decisions.md` (**full 320 KB end-to-end read — v3's L-4″ limitation lifted**); `docs/decisions/README.md`; `skills/store-business-rules/SKILL.md` + all four references (`calculations.md`, `ledger.md`, `persian-ui.md`, `security.md`); `docs/ux/design-workflow.md`; `docs/ux/ui-screen-inventory.md` (§7 re-parsed by script); `docs/ux/pre-implementation-design-audit.md`; `docs/project/stage1-implementation-handoff.md`; `docs/ux/stage1-ux06-open-items-register.md`; `docs/ux/stage1-visual-missing-triage.md`; audit v3. Batch-2 visual detail (`stage1-visual-application-batch2.md`) was verified through the register's D-151 records, handoff §12/§16 and the triage document rather than a full re-read.
- **Out of scope:** application code changes, CI implementation, workflow configuration; no device, emulator or rendered-mockup review exists.

## 3. Skill inventory (audit spec §3)

| Skill / capability | Status | Use in this pass |
|---|---|---|
| `store-business-rules` (+ all 4 references) | Present in the agent environment; the **canonical repository copies** were read in full (blob `c047298ff…` for SKILL.md, matches v3's verified copy) | Applied as review criteria throughout: integer-Rial money (D-103/D-014), derived stock, no hard deletion, fixed calculation order, module-off rule 9, safe-parser pricing, D-006/D-114/D-122/D-127 cheque mappings, D-110/D-115 classifications, persian-ui RTL/Jalali/digit rules, security.md backup/key rules |
| `design-system` skill | Present and invocable | Not invoked: the repository's own D-146 system of record (`design-system-stage1.md`) governs; documentation-level pass |
| Other available skills (docx/pdf/xlsx, charts, fullstack, ui-styling, …) | Present | Not relevant to a read-only design audit; not invoked |
| `ui-ux-pro-max` / specialist UI-review skill | **Still absent** from this environment (gap carried from Batch 0/1 and v3) | Not used; gap recorded honestly |
| Local scripted verification (Python) | Used | §7 register re-parse (94 rows, per-dimension distributions, out-of-vocabulary detection); `git diff` code-identity check; full local execution of `database/tests` (§8.3) |
| GitHub API via integration | Used | Branch/PR state, check-runs (HTTP 200 this pass — v3's L-3′ 403 limitation lifted), commit stats |

No skill is claimed as used merely because it exists. Skill guidance did not override approved oniShop decisions.

## 4. Screen inventory status (audit spec §6.4) — script-verified at `ed9fc108`

The authoritative register is `ui-screen-inventory.md` §7. Script re-parse this pass (tolerant cell parsing, §7 family tables only):

| Dimension | Verified value (94 rows) |
|---|---|
| Product requirement | 90 Approved / 1 Open / **3 out-of-vocabulary** (n-9, see §7.3) |
| UX specification | 87 Complete / 6 Partial / 1 Missing |
| Structural wireframe | 82 owner-Approved / 11 Draft / 1 Missing |
| Behavior and states | 44 owner-Approved / 45 Complete / 4 Partial / 1 Missing |
| Visual UI | **74 owner-Approved** / **12 Draft** / **8 Missing** — matches D-154's recorded totals exactly |
| Acceptance criteria | 71 Complete / 22 Partial / 1 Missing |
| Implementation handoff | 88 Not ready / **6 Blocked** (More→Backup Center, manual backup, restore, debtors, store-profile safe-change, D-097) |
| Rows Implementation-ready | **0** |

**The 12 Draft-Vis rows, each with its exact remaining gate (verified row-by-row against the owning-artifact citations in the register):** Price selection during sale (C-4); Warehouse details — overview (D-11 metric contract); POS product search/barcode scan (D-6 scanner validation); Payment & mixed-settlement dialogs, Purchase payment/allocation, General receipt dialog, Installment receipt dialog, Supplier payment dialog (C-3a / C-3b / C-3c financial branches); Bank reconciliation (D-9 import format); Settings landing and groups (B-3 partial, landing-only visual); Barcode scan interaction (D-6); Receipt preview/print options (D-6).

**The 8 Missing-Vis rows** match `stage1-visual-missing-triage.md` one-to-one (Backup Center entry, SKU custom-text limits, Global search/notifications, Debtors report, Manual backup, Backup restore, App lock, Store profile migration); none was promoted without its upstream contract.

Per-screen wireframe/behavior/visual comparison against owning artifacts (mission item ③): the §7 evidence column cites the owning artifact and decision for every row whose status changed under D-150–D-154 (Home §11/§12, onboarding §§4/9–10, More §§9–10, warehouse §10.1–§10.2/§12.1–§12.3, Sales Invoice List §11, person-account §4/§10, Reports landing §10, Assistant §§13–14, Settings §§14.10/14.13–14.18). Spot-checks of these citations against the decisions' recorded scopes found no row whose status exceeds its recorded approval.

## 5. Workflow coverage (audit spec §6.5)

The §6.2 matrix (20 end-to-end workflows) was re-verified. Coverage claims are unchanged from v3 and remain bounded by the same gates: Quick sale / Mixed settlement / Receive customer payment / Pay supplier all route their open cases exclusively to `payment-dialogs.md` §9 (C-3a, C-3b, C-3c — C-3c closed as "unavailable in Stage 1" by D-150, C-3a/b open); Purchase/order/receipt keeps D-8's technical clarifications; Cash/bank control keeps D-9; Reports keeps D-4/D-7 and the D-3 debtors gate; Backup/restore and App protection keep D-2/C-11/D-10; Simple cash expense keeps D-5; Receipt/scan peripherals keep D-6. First run, Product lifecycle, Initial stock, Inventory receipt, Internal transfer, Stocktake/correction, Sales order/fulfillment, Sales return, Supplier return and Cheque lifecycle have approved WF/Beh baselines with only their recorded bounded items. No workflow was marked complete beyond its evidence; purchase→receipt→sale→return→payment→stock-control chains are connected through the approved UX-06 package surfaces (owner-approved 2026-11-25).

## 6. Business-flow, architecture and financial-rule verification (audit spec §§4.5–4.8)

All §4 invariants of the handoff were re-verified this pass against `SKILL.md`, `ledger.md`, `calculations.md`, `security.md` and the decision log — and, where the existing suites cover them, **against executed tests**:

- **Money (⑦):** integer-Rial storage, no binary floating point, rounding only at final recording, D-107 remainder-to-last-installment — enforced and machine-checked (`test_money_columns_reject_fractional_values`, schema suite) and stated consistently in calculations.md/design §9/§17.
- **Ledger and final vouchers (⑦):** balanced double-entry postings required for every finalized financial event, posted journals immutable and balanced, financial documents require posted journals, closed-period correction via linked documents (`test_posted_journal_must_balance_and_be_immutable`, `test_financial_document_requires_posted_journal`, `test_migrations_are_versioned_and_foreign_keys_are_clean` — all pass locally and in CI). D-006 policy snapshot, D-114 clearing accounts (pending-customer-settlement, transferred-cheques-asset), D-127 transfer-≠-settlement, D-110 overpayment options, D-115 period close/reopen rules are consistently restated across decisions.md, ledger.md, the handoff §4 and cash-bank-checks-and-reconciliation.md.
- **Stock (⑥⑦):** movements append-only, on-hand derived, negative-stock movement guard, supplier-return valuation fail-closed without FIFO origin + snapshot, WAC event order deterministic per D-117 (`test_stock_movements_are_append_only`, `test_stock_movement_cannot_make_on_hand_negative`, `test_wac_event_order_uses_immutable_store_finalization_sequence`, `test_supplier_return_wac_event_fails_closed_without_fifo_origin_and_snapshot` — pass). D-116 keeps negative stock disabled with no UI switch; product-list §12's legacy "warn and continue" line is superseded and is not restated anywhere as active.
- **Transactions/idempotency (⑥):** migration/bootstrap/versioned-seed framework (0001–0020 migrations, generic chart v2 seeds), payment-allocation immutability, scoped annual numbering immutability, safe-integer guards, card-settlement atomic posting (`test_payment_allocations_and_confirmed_components_are_immutable`, `test_finalized_document_requires_immutable_number_allocation`, `test_migrations_are_versioned_and_foreign_keys_are_clean` — pass). The idempotency-service/transactional-usecase patterns remain the reference for every multi-write operation.
- **RTL/Jalali/digits/small screens (⑧):** persian-ui.md rules (RTL default with mirroring rules, digit normalization, Jalali default with vetted-package requirement, LTR isolation for codes/barcodes, text reflow) are coherent with D-056/D-103/D-106/D-146 and the DS §9/Package §18.12 checklists. All are **written specifications**; their execution on devices remains D-7 and is not claimed here.
- **Security/backup/recovery (⑨):** D-109/D-112 (optional SQLCipher, OS-keystore key, rotation/unavailable-key behavior), D-113 (per-file AES-256-GCM + Argon2id, unencrypted-backup warning), D-023–D-025 (validation, temporary environment, emergency backup, atomic replacement) are consistently separated (DB encryption ≠ backup encryption) across security.md, the triage document §3 and settings rows. All implementation remains behind D-2/D-10; nothing is presented as active.
- **Offline-first/feasibility (⑥):** design §3/D-052 keep v1 fully offline; assistant scope (D-150/D-153) is local rule-based read-only; no screen requires an unsupported platform capability; peripherals are permission-fallback-safe per design §22 and D-059.

## 7. Findings

### 7.1 Blockers

**None.** No missing or contradictory requirement makes safe implementation impossible or risks corrupting financial, stock, or document data.

### 7.2 Major findings (disposition of v3's M-2…M-5)

| ID | Finding | Disposition at `ed9fc108` + this pass's evidence |
|---|---|---|
| M-2 | Bounded per-module owner decisions open | **Still open by design** — C-3a (cashbox overdraw), C-3b (supplier-overpayment naming/mapping), C-4 (7 pricing rules), C-5 (attribute migration/validation, variant select/scan, location reporting), C-11 (app-lock policy), C-12 (invoice §9 clarifications). Each gates only its own module (C-B). None may be invented; D-150 explicitly reserves them for the owner. |
| M-3 | Debtors blocked on historical-balance source | **Still open** — register D-3; aging basis closed by D-145; §7.G row stays Blocked. |
| M-4 | CI red without any executed test | **RESOLVED this pass** (was open in v3). Real green runs now exist and are documented in §8; register D-1 receives the evidence note in this branch's alignment commit. Remaining CI work is only the post-merge re-verification on updated `main` (part of C-D). |
| M-5 | PR #13/#15/#17/#18 (+ #19, #20) open/unmerged | **Still open** — all six verified open/unmerged this pass; no recorded reviews. Gate C-D stands. |

### 7.3 Minor findings

| ID | Finding | Evidence | Exit criteria |
|---|---|---|---|
| n-9 | Three §7 rows carry an out-of-vocabulary Req value: `Complete` is not a valid §1 Product-requirement value | `ui-screen-inventory.md` §7.A lines 337/341/342 (Smart assistant card / More—Smart Assistant destination / Smart Assistant — dedicated page), introduced by the 2026-11-29 D-153 update after v3's vocabulary cleanup | Normalize Req to `Approved` (the product scope of these rows is approved under design §24/D-132/D-150; this advances nothing). Pending owner/next-pass apply — recorded precisely, not applied by this read-only audit. |
| n-10 | `decisions.md` progress header names D-150 as the latest recorded decision while D-151–D-154 are present in the same file | `docs/decisions/decisions.md` line 14: "آخرین تصمیم ثبت‌شده در این دفتر: **D-150**" | Change to "**D-154**" (header-only, history untouched). Pending apply — 320 KB file could not be rewritten through the available write channel; exact one-line correction recorded here and in the handoff refresh. |
| n-11 | Handoff "Sources of truth" line cited the decision log "(through D-150)" | `stage1-implementation-handoff.md` §Sources | **Fixed in this branch's alignment commit** (now "through D-154") plus a dated §18 refresh. |
| n-12 | Register D-1 row ended at the 2026-11-29 failing evidence | `stage1-ux06-open-items-register.md` §6 D-1 | **Updated in this branch's alignment commit** with the 2026-12-05/2026-12-11 green-run evidence and exit-criteria status; all prior failure history preserved verbatim. |
| n-13 | PR #19's workflow change adds manual dispatch only to `sqlite-database.yml` | commit `e649f7fa` (+1 line) | Informational: the Dart/Android workflow already executed on push; no action needed. |

### 7.4 Observations

O-1 Decision traceability is again stronger: the full decision log was read end-to-end this pass (v3's L-4″ gap closed); D-150–D-154 verified verbatim including D-150's same-day clarification (C-7 §19 reconciliation, C-13 closure by product design §20). O-2 D-146 token discipline holds: no decision after D-146 claims token-value changes; D-149's two contrast dispositions are restated unchanged in D-151–D-154 boundaries. O-3 Financial/stock safeguards remain uniformly restated: partial cheque collection is unavailable and must not be shown as supported (D-150 item 3); no automatic refunds; orders reserve nothing. O-4 The CI evidence chain is now coherent end-to-end: documented failures (2026-11-25 PR #13 `45654040888/45654041035`; 2026-11-30 PR #18 `46289007436/46289007480` plus the register's earlier run IDs) → two green runs (2026-12-05, 2026-12-11) — the recovery is bracketed and reproducible. O-5 Stage boundaries consistent (stages.md ↔ design §6 ↔ inventory §3 ↔ handoff §8).

## 8. CI and local-test evidence (Phase-4 of the readiness mission; replaces v3 §9 L-3″)

### 8.1 Verified CI runs at commit `e649f7fa0ea5d70204a9daff8c6c341df523736e` (PR #19 head, 2026-12-05)

| Run | Job | Conclusion | Window (UTC) |
|---|---|---|---|
| `47567495920` | `dart-tests` (job `145822481691`) | **success** | 20:47:58 → 20:50:49 |
| `47567495920` | `android-compile` (job `145823345551`) | **success** | 20:50:51 → 20:56:34 |
| `47567495920` | `android-database-tests` (job `145823345555`) | **success** | 20:50:51 → 20:58:48 |
| `47567495979` | `sqlite-schema-tests` (job `145822481640`) | **success** | 20:47:58 → 20:48:08 |

All four jobs of both mandated runs completed with real durations (minutes-scale for Dart/Android — categorically different from the 1–4 s `runner_id=0` failures). Combined commit status on the head: all checks succeeded.

### 8.2 Second independent green run at commit `3d11f8b03b88e6dfbf92d132bcbe6e80598c3285` (PR #20 head, 2026-12-11)

| Run | Job | Conclusion |
|---|---|---|
| `48895971032` | `dart-tests` (job `150374446667`) | **success** |
| `48895971032` | `android-compile` (job `150375846905`) | **success** |
| `48895971032` | `android-database-tests` (job `150375846953`) | **success** |
| `48895971027` | `sqlite-schema-tests` (job `150374446361`) | **success** |

PR #20's branch is based on `main` and adds documentation only, so this run exercises `main`'s code state — corroborating the PR #19 result one week later. **Boundary preserved (mission rule):** neither green run is a CI execution on the `main` ref itself; `main`'s own last commit (`fac024d`, 2026-11-13) has no recorded green run at its ref. C-C's "at least one real green CI test run exists" is now evidenced at the integration base; re-verification on updated `main` after the owner-authorized merge remains part of C-D.

### 8.3 Locally executed tests (this pass, Linux sandbox)

| Command | Result |
|---|---|
| `python3 -m unittest discover -s database/tests -v` (clone of `origin/main` @ `fac024d`) | **Ran 51 tests — OK** (3.277 s). Suites: `test_sqlite_schema.py` + `test_sqlite_reliability.py`. Environment: Python 3.12.16, SQLite 3.54.1 |
| `flutter format` / `flutter analyze` / `flutter test` | **NOT RUN — blocked**: Flutter/Dart SDK not installed in this environment (`flutter`/`dart` absent). Their green state is evidenced only by CI jobs `dart-tests`/`android-compile`/`android-database-tests` (§8.1/§8.2) |
| Android database integration tests (emulator/device path) | **NOT RUN — blocked**: no Android SDK, no adb, no emulator/KVM, no device. CI job `android-database-tests` is the executed evidence |

No unexecuted test is claimed as passing; the two blocked rows are recorded as blocked, not as failures.

## 9. Documentation-alignment deliverables on this branch (Phase-5; enumerated, audit itself unchanged)

1. `docs/decisions/README.md` — index updated to "through D-154" + dated 2026-12-12 entry (blob replaced).
2. `docs/project/stage1-implementation-handoff.md` — Sources-of-truth line updated to D-154; new dated §18 records D-151–D-154 state, the CI evidence (§8 of this report), the local-test evidence, audit v4 as the current audit, and the unchanged gates.
3. `docs/ux/stage1-ux06-open-items-register.md` — D-1 row receives the dated evidence update (n-12) and a closing dated note; all history preserved.
4. `docs/development/reports/2026-12-12-stage1-d130-pre-implementation-design-audit-v4.md` — this report (new, independent; v1/v2/v3 untouched).
5. `docs/project/stage1-execution-package-2026-12-12.md` — the owner-mandated execution package + first-module prompt (new; authorizes nothing).
6. **Not applied this pass (recorded, not hidden):** n-9 (inventory lines 337/341/342) and n-10 (decisions.md line 14) — both files exceed the practical size limit of the available write channel; exact corrections are recorded in §7.3 for immediate owner/next-pass apply.

## 10. Evidence and limitations register

- **L-1‴ (method):** every status derives from repository content at `ed9fc108` / `fac024d` fetched this pass; no chat summaries used as evidence.
- **L-2‴ (coverage):** all 11 mission-mandated documents + 4 SKILL references + audit v3 + triage read in full; decisions.md read end-to-end (L-4″ lifted); `stage1-visual-application-batch2.md` and the UX-06 Package verified through the register, handoff §§12/16 and D-151–D-154 records, not re-read end-to-end.
- **L-3‴ (CI):** check-runs API returned 200 for PR #13/#18/#19/#20 this pass; PR #15/#17 check-runs were not re-fetched — their last documented state (failure pattern, register §6) is carried forward as history, superseded by the two green runs for the code state.
- **L-4‴ (device/visual):** no Android device/emulator run, no rendered mockups, no screenshots; D-7 QA unexecuted and not claimed; visual approvals remain written-specification approvals (D-149–D-154 boundary).
- **L-5‴ (local toolchain):** Flutter/Dart/Android toolchains absent locally; only the Python SQLite suite was locally executable (51/51 pass).
- **L-6‴ (write channel):** `decisions.md` (320 KB) and `ui-screen-inventory.md` (93 KB) could not be rewritten through the available content-push channel; their two minor corrections are recorded verbatim in §7.3.

## 11. Recommended remediation order and exit-gate mapping

**Remediation order:**
1. **Owner:** apply the two one-line corrections of §7.3 (n-9, n-10) or authorize the next pass to apply them.
2. **Owner:** record the C-A round — approve/correct this audit report and disposition the 12 Draft-Vis rows (register C-15) by screen family.
3. **Owner:** resolve C-3a/C-3b/C-4/C-5/C-11/C-12 at their respective module gates (C-B) using the register's single questions; D-2…D-11 exit evidence as modules reach their gates.
4. **Owner:** explicit merge authorization for the stack PR #13 → #15 → #17 → #18 and the independent PR #19/#20 into `main` (C-D); after merge, verify `main` head + one green CI run on updated `main` (closes C-C's residual).
5. **Only then:** cut a fresh implementation branch from updated `main` and start `docs/project/stage1-execution-package-2026-12-12.md` module 1 under its prompt; nothing starts before that authorization.

**Exit-gate mapping (audit spec §8):**
- **No-Go:** not met — zero Blockers; evidence recorded with explicit limitations.
- **Conditional Go:** **met** — no project-wide Blocker; remaining Majors bounded and owned (M-2 module gates, M-3 = D-3, M-5 = C-D); CI evidence now exists; local suite green.
- **Go:** **not claimable yet** — owner approval of this report and the C-A round is not recorded, C-B module decisions remain open, the PRs are unmerged, and no green run exists on updated `main`. The auditor cannot grant Go; only the owner's recorded approval can.

**Final recommendation: Conditional Go**, with C-A / C-B / C-C(residual) / C-D as the explicit, verifiable conditions.