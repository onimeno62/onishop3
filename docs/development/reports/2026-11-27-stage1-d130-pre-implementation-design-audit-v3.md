# Stage 1 Pre-Implementation Design Audit — D-130 (refresh v3)

**Report date:** 2026-11-27
**Auditor:** chat.z.ai implementation/coordination agent (third audit pass per D-130, ordered by Issue #16 Phase 2)
**Audit mode:** Read-only. No code, test, schema, migration, production configuration, approved decision, or Screen Inventory status was changed by this audit. The documentation edits committed in this pass are the Phase 1 reconciliation deliverables (register + B-drafts + register-row sync) and are enumerated in the backlog §13 and the report below; the audit itself verified them without further modification.
**Relationship to prior reports:** the first audit (`2026-11-25-stage1-d130-pre-implementation-design-audit.md`, head `d805453`) and the second (`…-v2.md`, head `886b5f8`) are preserved verbatim as historical records. Their findings M-1…M-5, m-1…m-5, n-1…n-5, L-1…L-6, O-1…O-5 are dispositioned below against the current repository state. Nothing in those reports was rewritten.

---

## 1. Executive summary and updated recommendation

**Recommendation: Conditional Go** (verdict unchanged since v2; the condition set is now fully enumerated in one artifact — the [UX-06 open-items register](../../ux/stage1-ux06-open-items-register.md) — and the documentation baseline is vocabulary-clean and count-verified).

Since audit v2 (head `886b5f8`, pre-D-149), the owner recorded **D-149** (2026-11-26): group approval of all 32 Class B D-146 visual drafts plus Product List §12, the two contrast dispositions without token changes, and the explicit boundary that Sales Invoice List's row-action trigger stays open. This pass verified D-149 verbatim in `docs/decisions/decisions.md` (§ D-149), re-verified the §7 register by script after the Phase 1 reconciliation (94 rows; Vis 49 Approved / 22 Draft / 23 Missing; zero out-of-vocabulary dimension values), executed Issue #16 Phase 1 (every open UX-06 item now carries exactly one A/B/C/D disposition; five sourced B-drafts written into owning artifacts as Drafts; locks honored), and found **no project-wide Blocker**.

No project-wide Blocker exists. The remaining conditions for a full Go are exactly:

- **C-A (owner review round):** the owner reviews (a) this audit report, (b) the five Phase 1 B-drafts (register C-15), (c) the remaining 22 Draft-Vis rows / 23 Missing-Vis rows by family, (d) the Sales Invoice List trigger (C-2) and Onboarding §9 (C-1), and (e) the C-decision registers — then records approval. The audit cannot grant this approval.
- **C-B (module decision gates):** the per-module owner-decision registers (register §5, C-3…C-14) are resolved at each module's gate; they do not batch-block the project.
- **C-C (repository readiness):** at least one real green CI test run exists. On the final recorded head `5341f70b` the documented failure pattern persists (Dart run 45880156204, SQLite run 45880156217 — failure with empty steps, Android jobs skipped, logs 404 `BlobNotFound`). On this pass's branch head, the check-runs API returned 403 for this integration, so CI could not be independently re-inspected; no green run is claimed anywhere.
- **C-D (integration):** PR #13 (and the stacked PR #15 / this PR) are merged into `main` with the owner's explicit merge authorization; Phase C then branches from updated `main`.

## 2. Scope and revision audited

- **Repository:** `onimeno62/onishop3` (private).
- **Branch:** `docs/stage1-ux06-closeout`, cut from PR #15 head `5341f70b294edc7c3f01cab64f49e3c29c510cd4` (itself stacked on PR #13 head `2e3f929d3323bf0d76121041ac115905320f72a9`; `main` @ `fac024d13e057f71c71cd7eaa6a45ef96ae44d0d` unchanged throughout — verified via `git ls-remote` this pass).
- **Verification basis:** the full documentation state at head `45cc4e9` (Phase 1 complete: register + owning-artifact B-drafts + inventory/backlog/README sync). This report is committed afterward; it changed no audited file.
- **Documents read in full this pass (primary evidence):** `AGENTS.md` (branch revision, including the mandatory operating-instructions reference), `docs/project/project-operating-instructions.md`, `docs/product/design.md`, `docs/development/stages.md`, `docs/decisions/README.md` + `decisions.md` §D-147–§D-149 (verbatim), `docs/skills-installed.md`, `skills/store-business-rules/SKILL.md` + `references/persian-ui.md`, `docs/ux/design-workflow.md`, `design-system-stage1.md`, `ui-screen-inventory.md` (twice: pre- and post-reconciliation), `stage1-ux-completion-backlog.md`, `stage1-visual-eligibility-manifest.md`, `pre-implementation-design-audit.md`, `stage1-implementation-handoff.md`, `product-pricing.md`, `product-categories-variants-warehouses.md`, `warehouse-details.md`, `home-dashboard-stage1.md`, `more-menu-stage1.md`, `reports-landing-stage1.md`, `settings-stage1.md`, the D-130 v1/v2 reports, the Batch 0/1 report, the UX-06 delegated-review closure report, and the open-item sections of `payment-dialogs.md` (§9–10), `smart-assistant-stage1.md` (§12), `debtors-report-stage1.md` (§10), `backup-restore-stage1.md` (§10), `app-lock-stage1.md` (§10), `simple-cash-expense-stage1.md` (§10), `barcode-and-receipt-device-states-stage1.md` (§9), `onboarding-stage1.md` (§9 status). The full UX-06 Package (104 KB) was verified via its section index (§1–§18 headings exist as cited) and the Batch 1 script-verified citations rather than a full re-read.
- **Out of scope:** application code, schema, migrations, CI implementation, workflow configuration (verified documentation-only by `git diff --stat` of this branch's commits).

## 3. Skill inventory (audit spec §3)

| Skill / capability | Status | Use in this pass |
|---|---|---|
| `store-business-rules` (+ `references/persian-ui.md`) | Present in the agent environment; the workspace copy is byte-identical to the repository canonical copy (git blob SHA `c047298ffa1dffb4fea8478c05c3ed226a2e599b` verified this pass) | Applied: non-negotiables (integer-Rial money, derived stock, no hard deletion of history-bearing entities — used as the A-5 closing citation, module-off behavior rule 9, sync-ready data) used as review criteria for every A/B disposition and B-draft; persian-ui RTL/digits/Jalali rules used for the Persian B-drafts |
| `design-system` skill | Present and invocable in the agent environment | Not invoked: this pass is documentation reconciliation; the repository's own D-146 system of record (`design-system-stage1.md`) was used directly, consistent with the Batch 0/1 precedent |
| `antislop` / `antislop-human` / `antislop-layoutmobile` / `antislop-code` | Present and invocable | Not invoked as skills this pass; the repo's D-146/D-149 rules and the audit spec itself were the review filters |
| `ui-ux-pro-max` / `design` | **ABSENT** from the current agent environment (gap first recorded in the Batch 0/1 report §3; unchanged) | Not used; gap carried forward honestly. No skill was installed and the approved skill set was not changed |
| Local scripted verification (Python) | Used | §7 register parsing: row count, per-dimension value distributions, out-of-vocabulary detection (found and fixed 8 WF + 10 Beh values — see §6 n-6) |
| GitHub access (git + API via integration) | Used | Branch/PR state, `ls-remote` verification of main/PR heads; check-runs API returned 403 for this integration (limitation §9 L-3′) |

No skill is claimed as used merely because it exists. Skill guidance did not override approved oniShop decisions.

## 4. Screen inventory status (audit spec §6.4) — script-verified counts at head `45cc4e9`

The authoritative register is `ui-screen-inventory.md` §7. Script-verified counts (this pass, superseding the v2 table):

| Measure | Verified value |
|---|---|
| Register rows (families 7.A–7.H) | **94** |
| UX specification | 86 Complete / 7 Partial / 1 Missing |
| Structural wireframe (WF) | 62 owner-Approved / 31 Draft / 1 Missing |
| Behavior and states (Beh) | 31 owner-Approved / 55 Complete / 7 Partial / 1 Missing |
| Visual UI (Vis) | **49 owner-Approved** (16 of 2026-11-25 + 33 under D-149) / **22 Draft** / **23 Missing** |
| Acceptance criteria | 69 Complete / 24 Partial / 1 Missing |
| Implementation handoff | 88 Not ready / **6 Blocked** (More→Backup Center, debtors, manual backup, restore, store-profile safe-change, D-097) — unchanged |
| Rows Implementation-ready | **0** |
| Draft-Vis rows whose only remaining gap is owner visual/trigger review | **1** (Sales Invoice List, C-2) |
| Open UX-06 items with a recorded disposition | **40** (8 A, 5 B, 16 C, 11 D) in the register |

Reconciliation of the owner's task numbers (Issue #16 baseline): 49 Vis Approved / 22 Draft / 23 Missing of 94 — verified exactly. D-149's 33-row visual approval set, the 16-row 2026-11-25 approval set, and the 25-surface structure/behavior approval are all preserved and reflected in the register without re-approval.

## 5. Workflow coverage (audit spec §6.5)

The inventory §6.2 matrix (20 workflows) was re-verified against this pass's changes. No workflow's coverage claim changed: the Quick-sale and Mixed-settlement rows keep payment-dialogs §9 (now C-3a/b/c) as the only open case set; the Reports and drill-down row's landing-level items are now dispositioned (B-5 verified route documentation; C-9 cash-flow choice; D-3 debtors gate); the Backup/restore and App protection rows keep their §10 gates (D-2, C-11). No workflow was marked complete beyond its evidence; no new workflow was added.

## 6. Findings

### 6.1 Blockers

**None.** No missing or contradictory requirement makes safe implementation impossible or risks corrupting financial, stock, or document data. The §8 invariants remain consistently restated across the reconciled documents.

### 6.2 Major findings — disposition of v2's M-1…M-5 (no new Majors)

| ID | v2 finding | Disposition at head `45cc4e9` |
|---|---|---|
| M-1 | UX-06 package lacked owner review | Resolved for its recorded scope (v2); D-149 added the visual approvals. Remaining bounded residue is the C-A review round (22 Draft-Vis rows, 23 Missing-Vis rows' upstream, C-1/C-2/C-15) — tracked in the register, not a Major. |
| M-2 | Bounded per-module owner decisions open | **Still open by design, now fully enumerated** in the register §5 (C-3…C-14 with options/consequences/suggestion/question each). None silently closed; none blocks a different module. Gate per module (C-B). |
| M-3 | Debtors blocked on historical-balance source | **Still open** — register D-3 with owner/exit criteria; aging itself closed by D-145 (register A-7). §7.G row stays Blocked. |
| M-4 | CI red without any executed test | **Still open.** Last recorded evidence unchanged (head `5341f70b` failure-with-empty-steps pattern); this pass's check-runs API returned 403, so no new CI evidence exists — neither green nor a new assertion failure. Gate C-C stands (register D-1). |
| M-5 | PR #13 open/unmerged; baseline not in `main` | **Still open** — verified open/mergeable-state unstable this pass; PR #15 open/unmerged; this pass's PR is stacked and also unmerged. Gate C-D stands. |

### 6.3 Minor findings — v2's m-1…m-5/n-1…n-5 and new items this pass

| ID | Finding | Disposition |
|---|---|---|
| m-1 | persian-ui.md stale navigation text | Resolved (v2); re-verified this pass by reading the reference — the approved five-slot model is in place. |
| m-2 | decisions.md progress header/index | Resolved for D-148 (v2) and extended: decisions README now records "through D-149" (verified this pass); D-149 verified verbatim in the log. Residual: the 305 KB log was still not re-read end-to-end (§9 L-4′). |
| m-3 | Owning docs relied on via reconciled rows | Reduced further: 24 owning/registry documents were read in full this pass (§2 list); no inconsistency beyond those recorded here. |
| m-4 | Package-vs-inline composition record-keeping | **Open for the owner** (unchanged); the register extends the same choice to the five new B-drafts (C-15 part c). |
| m-5 | Two-layer tax semantics | Resolved in documentation (v2); settings B-draft §14.4 restates the optional-generic-tax boundary and no-VAT rule. |
| n-1…n-5 | v2's minor items | All remain fixed/preserved as recorded in v2 §6.3; n-4 (transfer-dispatch row) was superseded by D-149's Class B approval — the row is now Vis=Approved as the manifest's Class B list includes it. |
| n-6 (new, fixed this pass) | The §7 register carried 18 out-of-vocabulary dimension values (8 WF: one "Partial", three "Complete", five "Proposed"; 10 Beh: all "Draft") | Normalized to the closest honest §1 value (WF→Draft; Beh→Complete-as-drafted or Partial per row evidence) without advancing any approval; script re-verified zero out-of-vocabulary values remain. |
| n-7 (new, noted) | Register-row evidence and §2 narratives were stale relative to D-149/B-work in three spots (Home, Settings-landing, More) | Aligned this pass (commits recorded in backlog §13). |
| n-8 (new, noted) | The Phase 1 B-drafts are Drafts; five rows now show Spec/Beh/AC Complete-as-drafted which must not be read as approval | Explicitly bounded: the register, each B-draft's status line, and §7.I all state the Draft/owner-review boundary; C-15 is the approval gate. |

### 6.4 Observations (carry-over)

O-1 decision traceability strengthened again (D-149 verified verbatim; register cross-references every disposition). O-2 D-146 token consistency unchanged (§2.3 evidence + D-149 dispositions intact). O-3 financial/stock safeguards uniformly restated — no reservation wording, no partial-cheque capability presented as supported, no automatic refunds. O-4 coherent CI evidence chain preserved (all recorded runs share the empty-step pattern; nothing new claimed). O-5 stage boundaries consistent (stages.md ↔ design §6 ↔ backlog §4 ↔ inventory §3).

## 7. Cross-document contradictions and stale references — this pass

Checked and **fixed** in the Phase 1 commits (documentation-only): §7 register vocabulary violations (n-6); stale §2 narratives for Home/Settings-landing/More; owning-doc open-item sections now cite the register's dispositions (settings §13, categories §7, more-menu §8, reports-landing §8, warehouse §10, home §8). Checked and **consistent**: stages.md ↔ design §6 scope; D-131–D-149 scopes vs the backlog approval lock; the register's A-citations vs their closing sources (each citation verified in the cited document this pass); persian-ui navigation vs D-131/D-132; one-skin Light/Dark/System boundary everywhere; settings §14 B-draft vs settings §§3–9 and design §20 (no unapproved control added). **No remaining contradiction was found** beyond the explicitly open C/D registers.

## 8. Domain reviews (audit spec §§4.5–4.8) — invariants re-verified

Money integer-Rial/rounding (D-103/D-014), derived stock with movement-only mutation, draft-inert/final-only document effects, immutability with reverse-then-reregister corrections, no negative stock, receipt-reference rules, in-transit unavailability, disposition-gated saleability, no automatic refund/settlement from returns, D-110/D-115 classifications, partial-cheque collection unavailable (C-3c keeps it so), one-skin D-146 tokens with the D-149 contrast dispositions, RTL/Jalali/digit rules (persian-ui) — all consistently restated in the reconciled documents and this pass's B-drafts. The B-drafts introduce no new financial/security behavior: the settings module matrix cites only design §20.4's approved set; the profile-change flow composes only design §5's approved migration properties; the transfer-form copy composes only §9.1's approved semantics. Android rendering/accessibility requirements exist as written specifications (§18.12, DS §9); their **execution** remains outstanding (D-7) and is not claimed.

## 9. Evidence and limitations register

- **L-1″ (method):** every status derives from repository content at head `45cc4e9` (verified via git); no chat summaries used as evidence.
- **L-2″ (coverage):** 24 registry/owning documents read in full; the UX-06 Package verified via section index + Batch 1 script-verified citations, not a full re-read; `decisions.md` verified at D-147–D-149 verbatim + README index, not end-to-end (305 KB). These inherit the v1/v2 full-read verification where re-checked.
- **L-3″ (CI):** check-runs API 403 for this integration on 2026-11-27; the last inspectable CI evidence remains the documented `5341f70b` failure-with-empty-steps pattern. No test command, assertion failure, or green run is claimed. Root cause remains owner-side (Actions/billing/permissions).
- **L-4″ (decision log):** as m-2 above.
- **L-5″ (device):** no Android device/emulator run exists; §18.12 checks unexecuted and not claimed.
- **L-6″ (visual):** no rendered mockups; the visual baseline is the D-146 token system plus the approved written specifications; no screenshots exist and none are claimed.
- **L-7″ (local tests):** no local test suite was run this pass (documentation-only branch); the only executed scripts were the register-validation parsers, whose output is quoted in the backlog §13 and commit messages.

## 10. Recommended remediation order

1. **Owner:** review this report and the register; record the C-A round (approve/correct B-1…B-5, C-1 onboarding §9, C-2 sales-invoice trigger, then the C-3…C-14 registers per module).
2. **Owner:** per-module decision resolution at each module gate (C-B), using the register's single questions.
3. **Owner:** repository/Actions runner cause check until one real green run exists (C-C / D-1).
4. **Owner:** explicit merge authorization for PR #13 (then #15, then this PR) into `main` (C-D); verify `main` head + CI after merge.
5. **Only then:** fresh implementation branch from updated `main`; execute `docs/project/stage1-implementation-handoff.md` module by module behind its gates (the handoff was refreshed this pass to cite the register).

## 11. Exit-gate mapping (audit spec §8)

- **No-Go** (any Blocker or insufficient evidence): **not met** — zero Blockers; evidence recorded with explicit limitations.
- **Conditional Go** (no project-wide Blocker; remaining Majors bounded and owned): **met** — M-2/M-3/M-4/M-5 are bounded in the register with named gates C-A…C-D.
- **Go** (all Blockers resolved; Majors resolved/bounded; inventory complete; owner explicitly approves): **not claimable yet** — the owner's approval of this report and the C-A review round is not recorded, CI has no executed green run, and the documentation PRs are unmerged. The auditor cannot grant Go; only the owner's recorded approval can.

**Final recommendation: Conditional Go**, with C-A…C-D as the explicit, verifiable conditions.
