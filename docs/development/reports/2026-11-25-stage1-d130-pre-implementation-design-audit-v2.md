# Stage 1 Pre-Implementation Design Audit — D-130 (refresh v2)

**Report date:** 2026-11-25
**Auditor:** chat.z.ai implementation/coordination agent (second audit pass per D-130)
**Audit mode:** Read-only with respect to approved decisions and screen statuses. The documentation corrections committed in this pass are reconciliation fixes listed in §7; they change no approved decision, no approved composition, and no owner-approved status.
**Relationship to the first audit:** the first report (`2026-11-25-stage1-d130-pre-implementation-design-audit.md`, audited head `d805453`) is **preserved verbatim as the historical record**; its findings M-1…M-5, m-1…m-5, L-1…L-6 and C-1 remain referenced below and are dispositioned here against the current repository state. Nothing in that report was rewritten.

---

## 1. Executive summary and updated recommendation

**Recommendation: Conditional Go** (unchanged verdict; the condition set is materially smaller than in the first audit and is now precisely bounded).

Since the first audit, the owner reviewed the UX-06 package in-repo and recorded: (a) approval of the structural wireframes and behavior/state mappings for **all 25 package surfaces** (§§2–12 and §17); (b) approval of the **visual specifications in §§2.7–2.8 and §§18.1–18.11** (the matching 16 Screen Inventory rows now record Vis=Approved); (c) the bounded §2.6 sales-invoice-list direction approval («خوبه ادامه بده») with its quick-action trigger still open; (d) the purchase-order compositions (§17/§18.11) including their explicitly Proposed lifecycle labels; and (e) the stale decision-index correction in `decisions.md` (now names D-148). This audit pass verified those records, verified the §7 register by script count, corrected the residual stale statements it found (§7), and confirmed that no approved decision was weakened and no open item was silently closed.

No project-wide Blocker exists. The remaining conditions for a full Go are exactly:

- **C-A (owner gate):** the owner explicitly approves this audit report and the remaining page-by-page visual review round (the 55 Draft-Vis rows, of which 34 have no other gap; plus `product-list.md` §12; plus the §2.6 quick-action trigger).
- **C-B (module decisions):** the bounded owner-decision registers of each module (M-2 below) are resolved immediately before that module's implementation gate — they do not batch-block the whole project.
- **C-C (repository readiness):** CI must demonstrate at least one real green test run (currently every run fails at hosted-runner assignment before any step executes — verified again on the current head, §6 M-4).
- **C-D (integration):** PR #13 is merged into `main` with the owner's explicit merge authorization; Phase C then branches from updated `main`.

## 2. Scope and revision audited

- **Repository:** `onimeno62/onishop3` (private).
- **Branch:** `docs/ux-product-inventory-continuation` (PR #13 head).
- **Revisions:** audited head `886b5f85658e5522656753f666e65ef150983a38` (2026-11-25T10:20:48Z). This pass re-verified the delta `681f131..886b5f8` (36 owner commits: purchase-order compositions, structure/behavior approval record, visual drafts §§18.1–18.12, §2.7/§2.8 visuals, product-list §12, decision-index correction, repository/CI evidence refreshes).
- **Base:** `main` @ `fac024d13e057f71c71cd7eaa6a45ef96ae44d0d`; PR #13 open, non-draft, unmerged, GitHub-reported mergeable=true; the branch remains 1 commit behind `main` (the documented reference-image commit). No rebase/merge performed.
- **Verification performed this pass (targeted, per the standing instruction not to re-read every report):** full re-read of `ui-screen-inventory.md` (§7 register row-by-row), `stage1-ux-completion-backlog.md`, `stage1-ux06-screen-compositions.md` §§15–18 and §2.6–2.8 status lines, `product-list.md` §12, `persian-ui.md` navigation section, `docs/decisions/README.md` and the corrected `decisions.md` progress header; script-based count of every §7 row; live GitHub API check of PR #13 state and CI check-runs/jobs for the current head. All other documents inherit the first audit's full-read verification (its §2 list), which this pass found still accurate wherever re-checked.
- **Out of scope:** application code, schema, migrations, CI implementation correctness (the branch is documentation-only; verified by diff inspection `681f131..886b5f8` — only the seven documented files changed).

## 3. Skill inventory (audit spec §3)

| Skill / capability | Status | Purpose in this pass |
|---|---|---|
| `store-business-rules` (repository skill) | Applied | Invariant cross-check of the reconciled rows and the new §17/§18 content (integer-Rial money, derived stock, final-document effects, ledger-derived balances, no reservation wording, no silent settlement). `SKILL.md` non-negotiables and `references/persian-ui.md` (navigation, RTL, digits, Jalali) were used as criteria; `references/ledger.md` and `references/calculations.md` rules were carried over from the first audit's full read. |
| Authenticated git + GitHub API access | Used | Branch/PR state, per-commit diffs, check-run and job payloads for the current head. |
| Local scripted verification (Python) | Used | §7 register row parsing and status counts (§4); superseded hand tallies. |

Not available/not used: specialized accessibility, security-review, or architecture-review skills in this environment; rendered mockups/device images. These remain limitations (§9, L-2/L-6 of the first audit carry over).

## 4. Screen inventory status (audit spec §6.4) — verified counts

The authoritative register is `ui-screen-inventory.md` §7. Script-parsed counts on this head (correcting the earlier 96/38/5 tallies, now fixed in §7.I):

| Measure | Verified value |
|---|---|
| Register rows (families 7.A–7.H) | **94** |
| Structural wireframe (WF) owner-approved | 62 rows (incl. the 25 package surfaces) |
| Behavior (Beh) owner-approved | 31 rows, 36 rows Complete by owning spec |
| Visual UI (Vis) owner-approved | **16 rows** — Package §§2.7–2.8, 18.1–18.11 |
| Visual UI Draft | 55 rows |
| Visual UI Missing (owning artifact has no screen-specific visual spec yet; shared-DS application noted) | 23 rows |
| Draft-Vis rows whose **only** gap is owner visual review | **34** |
| Rows blocked by explicit engineering/security/financial gates (HO=Blocked) | 6 (More→Backup Center, manual backup, backup restore, debtors balance source, store-profile safe-change flow, D-097 gates) |
| Rows marked Implementation-ready | **0** (every HO = Not ready/Blocked) |

Reconciliation of the owner's task numbers: 22 delegated surface dispositions (Package §16, preserved verbatim), 25 surfaces with owner-approved structure/behavior, 16 visually approved rows — all three verified against the register and package exactly. The earlier "38 visual Draft rows" figure predates the 16 visual approvals; the verified current count by the same definition is 34, and total Draft-Vis is 55. The register and backlog now state these verified numbers.

## 5. Workflow coverage (audit spec §6.5)

The first audit's workflow-coverage review (inventory §6.2 matrix, 20 workflows) stands; this pass re-verified the rows affected by new content: the purchase/order/receipt path now cites Package §17 compositions; the sales-order/fulfillment, returns, receipt and transfer paths cite the owner-approved §§12/17/18 records; no workflow claims coverage its owning artifact does not record. The Quick-sale and Mixed-settlement rows correctly keep payment-dialogs §9 as the only open case set. No workflow was marked complete beyond its evidence.

## 6. Findings

### 6.1 Blockers

**None.** No missing or contradictory requirement makes safe implementation impossible or risks corrupting financial, stock, or document data. All invariants restated in §8.

### 6.2 Major findings — disposition of the first audit's M-1…M-5 (no new Majors)

| ID | First-audit finding | Disposition at head `886b5f8` |
|---|---|---|
| M-1 | UX-06 package had no owner review | **Resolved for its recorded scope.** Owner approved structure/behavior for all 25 surfaces and visuals for §§2.7–2.8 + 18.1–18.11 (16 rows); §2.6 direction approved with trigger open. Remaining bounded residue: page-by-page review of the 55 Draft-Vis rows (34 visual-only) and `product-list.md` §12 — tracked as C-A, not a Major. |
| M-2 | Bounded per-module owner decisions open (invoices §9 clarifications; pricing §7; categories §7 six items; payment-dialogs §9 three cases; warehouse §10; more-menu §8; settings §13; home §8; reports-landing §8; assistant scope; app-lock policy) | **Still open by design** — every item is explicitly registered in Package §14 and the §7 rows with its owning source; none was silently closed; none blocks a different module. Gate per module (C-B). |
| M-3 | Debtors report blocked on historical-balance source (aging resolved by D-145) | **Still open** — §7.G row correctly Blocked; no invented aging buckets anywhere. Financial-domain owner must resolve before the debtors screen is implemented. |
| M-4 | CI red without any executed test (hosted-runner assignment failures) | **Still open; re-verified on the current head:** runs `45594104425` (Dart database layer) and `45594104442` (SQLite database verification), both `failure` at 2026-11-25T10:20:53Z; jobs `dart-tests`/`sqlite-schema-tests` show `runner_id: 0`, empty step lists, ~1 s runtimes; `android-compile`/`android-database-tests` skipped. Same pattern as all prior documented runs (incl. rerun attempt 2 and the PR #14 bare-echo isolation evidence). No test has ever executed on this branch; no green run exists. Repository-readiness gate C-C stands. |
| M-5 | PR #13 open/unmerged; baseline exists only on the PR branch | **Still open** — verified open/mergeable this pass. Gate C-D stands. |

### 6.3 Minor findings — disposition of m-1…m-5 and new minors found this pass

| ID | Finding | Disposition |
|---|---|---|
| m-1 | persian-ui.md stale pre-D-131 navigation text | **Resolved** (commit `8cea762`); re-verified this pass: the section now states the approved five-slot model, configurable fourth slot, reports as independent destination, and Stage-2 expenses/contacts boundaries. |
| m-2 | decisions.md not read verbatim; index said D-143 | **Reduced.** The owner corrected the progress header to D-148 (commit `69e05da`, verified in-file this pass); the first audit's derivation risk stands as a residual limitation (§9). |
| m-3 | 25 owning docs relied on via reconciled rows | **Reduced.** This pass re-read the register, backlog, package tail, product-list §12 and persian-ui navigation; no inconsistency beyond those fixed in §7. |
| m-4 | Compositions consolidated in the package vs inline in owning artifacts | **Open for the owner** (record-keeping choice, not a defect): accept the package as composition reference of record or authorize inline integration. |
| m-5 | Two-layer tax semantics | **Resolved in documentation** (Package §16 row 2; invoices §6/§9.6 alignment verified); the distinction stays explicit for implementers. |
| n-1 (new, fixed) | §7.I tallies stale (96/38/5) and its closing bullet claimed "no row marked Approved" while 16 Vis=Approved rows existed | Corrected in this pass to the script-verified counts (94/16/55/23/34/6) with an accurate approval-state bullet. |
| n-2 (new, fixed) | Package §18 intro, §15(3) and §16 counting note still said "only §2.6 has owner approval" after the owner's §§2.7–2.8/18.1–18.11 visual approval | Corrected in this pass. |
| n-3 (new, fixed) | Two §7 rows had evidence text contradicting their owner-approved Vis column (Category/tag/attribute management; Sales invoice details) | Corrected in this pass. |
| n-4 (new, flagged) | The §7 row "Transfer dispatch / destination receipt" maps to §18.10, whose visual spec is owner-approved, but the row stays Vis=Draft (the owner's 16-row approval list did not include it) | **Preserved as-is** (no approval invented). The row's text now states this explicitly. Owner should either include it in the next visual review round or record its approval to make the count 17. |
| n-5 (new, noted) | §18.12 Android rendering/accessibility QA is specified but unexecuted (no device run exists) | Not a documentation defect; it is the required device gate before visual QA can be claimed complete (folded into C-A). |

### 6.4 Observations (carry-over, still valid)

O-1 decision traceability (strengthened this pass by the owner's in-repo approval records); O-2 D-146 token consistency incl. §18 applications; O-3 financial/stock safeguards uniformly restated in §17/§18 (no reservation wording — verified by text search of §§4, 7, 17, 18.11); O-4 coherent CI isolation evidence chain (extended with today's run IDs); O-5 design §11 Stage-2 text remains bounded by stages.md and inventory §6.4.

## 7. Cross-document contradictions and stale references — this pass

Checked and **fixed** (documentation-only, no approved status changed): §7.I tallies and closing bullet; two contradictory row texts; "transfer dispatch" row ambiguity; Package §18 intro / §15(3) / §16 counting-note approval statements. Checked and **consistent**: stages.md ↔ design §6 ↔ backlog §4 ↔ inventory §3 scope and exclusions; D-131–D-148 scopes vs backlog §3.5 approval lock; §16 dispositions vs owning specs (invoices §6, orders §8.1, returns §8.3/8.4, fulfillment §9.4, receipt §5.1, transfer §5.3, D-110/D-115, payment-dialogs §9); decisions index ↔ decisions.md header; persian-ui navigation vs D-131/D-132; one-skin Light/Dark/System boundary everywhere. No remaining contradiction was found beyond the explicitly open registers (M-2/M-3).

## 8. Domain reviews (audit spec §§4.5–4.8) — invariants re-verified

Money integer-Rial/rounding, derived stock with movement-only mutation, draft-inert/final-only effects, immutability with reverse-then-reregister corrections, no negative stock, receipt reference rules, in-transit unavailability, disposition-gated saleability, no automatic refund/settlement from returns, D-110/D-115 classifications, partial-cheque collection unavailable, one-skin tokens, RTL/Jalali/digit rules — all consistently restated in the reconciled documents and the owner-approved §17/§18 content. The Android small-screen/RTL/accessibility/rendering requirements exist as written specifications (§18.12 checklist, D-146 tokens, persian-ui rules, 320 dp rules in each §18.x); their *execution* on devices is outstanding and correctly not claimed.

## 9. Evidence and limitations register

- **L-1′ (method):** every status in this report derives from repository content at head `886b5f8`; no chat summaries used as evidence.
- **L-2′ (coverage):** the 36-commit delta and the §7 register were verified row-by-row; documents outside that delta inherit the first audit's verification (its L-2). No owning spec was found contradicted by the register rows re-read this pass.
- **L-3′ (CI):** check-run/job evidence is API-derived; job logs are not retrievable through available permissions (prior passes: `404 BlobNotFound`), consistent with pre-runner failures. The Actions/billing root cause remains owner-side.
- **L-4′ (decision log):** `decisions.md` was verified at its header/progress lines and via the corrected index, not re-read verbatim end-to-end (303 KB).
- **L-5′ (device):** no Android device/emulator run exists; §18.12 checks are unexecuted and are not claimed.
- **L-6′ (visual):** no rendered mockups; the visual baseline is the D-146 token system plus the approved written specifications.

## 10. Recommended remediation order

1. Owner: review this report; resolve C-A (approve report + remaining visual round incl. n-4) — then record approval.
2. Owner: per-module decision round for the M-2 registers immediately before each module gate (C-B).
3. Owner: repository/Actions runner cause check until one real green run exists (C-C).
4. Owner: explicit PR #13 merge authorization; merge; verify `main` head + CI (C-D).
5. Only then: fresh implementation branch from updated `main`; execute `docs/project/stage1-implementation-handoff.md` module by module behind its gates.

## 11. Exit-gate mapping (audit spec §8)

- **No-Go** (any Blocker or insufficient evidence): **not met** — zero Blockers; evidence recorded with explicit limitations.
- **Conditional Go** (no project-wide Blocker; remaining Majors bounded and owned): **met** — M-1 resolved; M-2/M-3/M-4/M-5 bounded with named owners and gates C-A…C-D.
- **Go** (all Blockers resolved; Majors resolved/bounded; inventory complete; owner explicitly approves): **not claimable yet** — the owner's explicit approval of this report and of the remaining visual round is not recorded, CI has no executed green run, and PR #13 is unmerged. The auditor cannot grant Go; only the owner's recorded approval can.

**Final recommendation: Conditional Go**, with C-A…C-D as the explicit, verifiable conditions.
