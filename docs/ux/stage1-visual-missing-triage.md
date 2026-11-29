# Stage 1 Visual UI — Missing-row triage

**Date:** 2026-11-29  
**Source:** Screen Inventory §7, current branch head before PR review.  
**Purpose:** Record why the remaining eight Visual=Missing rows cannot safely be promoted to Draft/Approved without new product, financial, security or technical input.

## 1. Current result

After D-151 through D-154, the Screen Inventory contains 94 rows:

- **74 Visual Approved**
- **12 Visual Draft**
- **8 Visual Missing**
- **0 Implementation-ready**

The eight Missing rows were individually checked against the owning specialist artifact, D-150…D-154, Stage 1 boundaries and the relevant business/security references. No new visual specification was created for these rows because their unresolved upstream contract is material to the screen itself.

## 2. Row-by-row triage

| # | Screen Inventory row | Why Visual remains Missing | Gate / next required evidence |
|---:|---|---|---|
| 1 | More — Backup Center entry and destination | The More destination is approved, but the backup/restore destination flow cannot be presented as a usable screen until its security and recovery contract is approved. A decorative entry alone would imply a route that may not be usable. | D-2: complete backup/restore security/engineering design, validate the route and restore safety, then complete WF/Beh/Visual. |
| 2 | Settings — SKU custom text-block builder | The builder's structure exists, but numeric limits (block count/length, sequence length, total code length) remain Proposed and non-binding. Visual validation/error states depend on those limits. | Owner decision on C-5 / settings-stage1.md §14.5; then finalize WF/Beh/Visual. |
| 3 | Global search / notifications | This is not confirmed as a Stage 1 global screen. Approved local Settings search and the D-150 Assistant notification preference do not imply a global search or notification-center module. | Keep excluded from active Stage 1. Reopen only through an explicit scope decision; do not design or count it as a supported destination. |
| 4 | Debtors report — overview/list/drill-down | Aging buckets and their due-date basis are approved (D-145), but authoritative historical balance and allocation reconstruction remain unresolved. Showing summary cards or aging amounts without that source risks incorrect financial reporting. | D-3: approve/verify historical-balance source and reconciliation contract; then complete WF/Beh/Visual against authoritative ledger data. |
| 5 | Manual backup — configuration → result | Text wireframe and acceptance criteria exist, but encryption/KDF, key handling, file integrity, atomic completion and safe failure behavior remain under D-2. A visual flow could falsely imply security behavior that is not validated. | D-2: complete technical/security review and evidence; then apply D-146 to the approved flow. |
| 6 | Backup restore — selection → result | Restore replaces current data. Conflict handling, validation, emergency backup, key handling and atomic rollback must be technically approved before final visual states can be specified. | D-2: prove safe restore/rollback and define supported file/version states; then complete WF/Beh/Visual. |
| 7 | App lock — setup/unlock/recovery | Failed-attempt policy, recovery, secure storage, masking and Android platform behavior remain unresolved. A polished unlock/recovery flow would imply an unapproved security guarantee. | C-11 + security reference: approve threat model, lockout/recovery and platform contract; then complete WF/Beh/Visual. |
| 8 | Store profile and basic information settings | Basic information fields are approved, but the inventory row includes post-setup profile changes. That flow can affect categories, attributes, units and active modules; safe preview, backup, atomic migration and rollback remain Draft/Blocked. | B-3 / settings-stage1.md §14.12: approve safe migration and engineering contract. Until then, do not design a one-step profile switch or mark the full row ready. |

## 3. Scope boundaries preserved

- The D-150 Assistant notifications preference is not a global notification center.
- The Settings search required by product design §20 is local to Settings; it is not global search.
- The More destination for Backup Center does not authorize an operational backup/restore flow before D-2.
- D-113 backup encryption target and D-112 local database encryption requirements remain distinct; no UI may conflate them.
- Debtor aging uses D-145's due-date basis, but this does not supply the missing historical balance source.
- Basic store-profile editing must not be conflated with post-setup profile migration.
- No new feature, numeric limit, security policy, financial rule, or Stage 2 capability is inferred.

## 4. Exit criteria

A row can leave Visual=Missing only after its listed upstream gate has evidence and the owning artifact contains a complete wireframe, behavior/state mapping, D-146 visual specification and acceptance criteria. Device/accessibility verification remains D-7 and is separate from visual approval.

**Conclusion:** Missing-row triage is complete. All eight rows have explicit blockers/next evidence; none is silently promoted. Current Visual totals remain 74/12/8 and zero Implementation-ready.