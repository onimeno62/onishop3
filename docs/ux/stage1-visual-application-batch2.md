# Stage 1 Visual Application — Batch 2 Review

**Date:** 2026-11-29  
**Branch:** `docs/stage1-ux06-owner-dispositions`  
**Scope:** All 22 rows currently marked Visual UI = Draft in Screen Inventory §7.  
**Authority:** D-146 shared tokens; D-149 visual approvals; D-150 delegated UX dispositions; owning specialist artifacts remain canonical.

## 1. Result

All 22 Draft-Vis rows were individually reviewed against their current wireframe, behavior/state status, open-item register and D-146 baseline.

- **17 rows:** D-146 visual application has been added to the owning specialist artifact. Under delegated D-151, **11 visual specifications are Approved**; six remain Draft because payment, bank-import or hardware dependencies constrain their complete visual treatment.
- **5 rows:** visual work is held because upstream behavior/specification or data contracts are incomplete. No speculative UI was added.
- Inventory totals are now **60 Approved / 11 Draft / 23 Missing**; 94 total rows; **0 Implementation-ready**.

This batch is a visual-design draft and review record, not owner approval, implementation authorization, or device QA evidence.

## 2. Row-by-row disposition

| # | Screen Inventory row | Review result | Owning artifact / reason |
|---:|---|---|---|
| 1 | Home dashboard | Visual specification approved under D-151 | `home-dashboard-stage1.md §12`; D-150 approved composition; D-146 card, quick-action, assistant, today-summary and trend treatment applied without new metrics |
| 2 | Price selection during sale | Held — upstream incomplete | `product-pricing.md`; seven pricing decisions remain open under C-4. No visual treatment may imply conflict priority, override, temporary-price or zero/negative validation policy |
| 3 | Warehouse details — overview | Held — data contract incomplete | `warehouse-details.md §10`, D-11; summary metrics have ambiguous authoritative sources. No metric card or value layout finalized |
| 4 | Warehouse details — inventory | Visual specification approved under D-151 | `warehouse-details.md §12.1`; approved core filters, row density and inventory hierarchy only |
| 5 | Warehouse locations tree and management | Visual specification approved under D-151 | `warehouse-details.md §12.2`; hierarchy, indentation, expansion, selection and empty states |
| 6 | Internal location transfer form | Visual specification approved under D-151 | `warehouse-details.md §12.3`; approved field order, review and error presentation; transfer semantics unchanged |
| 7 | POS product search / barcode scan | Held — behavior partial | `barcode-and-receipt-device-states-stage1.md §§2–3, 9`; scanner/device validation and cross-flow handoff remain incomplete. Do not treat the standalone scan visual draft as approval of the POS handoff |
| 8 | Payment and mixed settlement dialogs | Held — behavior/financial gates open | `payment-dialogs.md §9`; WF remains Draft; C-3a/b and C-12 remain open. No negative-cash, supplier-overpayment or correction/tax branch invented |
| 9 | Sales invoice list / search / filters | Visual specification approved under D-151 | `sales-and-purchase-invoices.md §11`; D-150 per-row overflow trigger contains exactly the three existing actions; no gesture or new action |
| 10 | Purchase payment / allocation | Held — upstream/financial gates open | `payment-dialogs.md §9`; WF remains Draft and C-3a/b/c plus invoice/payment gates remain unresolved. No payment-allocation policy inferred |
| 11 | Person account — statement | Visual specification approved under D-151 | `person-account.md §10`; approved §4 structure, source-linked ledger rows and separate authoritative balance |
| 12 | Person account — invoices | Visual specification approved under D-151 | `person-account.md §10`; invoice status remains separate from payment status |
| 13 | Person account — installments | Visual specification approved under D-151 | `person-account.md §10`; due/paid/remaining hierarchy only; partial cheque collection is not shown (C-3c) |
| 14 | Person account — cheques | Visual specification approved under D-151 | `person-account.md §10`; cheque lifecycle remains separate from customer-debt settlement |
| 15 | Person account — profile/info | Visual specification approved under D-151 | `person-account.md §10`; identity/contact grouping only; proposed sync/reminders remain excluded |
| 16 | General receipt dialog / flow | Visual shell draft applied, partial | `payment-dialogs.md §11`; common approved receipt shell only. Cashbox overdraw branch remains open (C-3a); no negative-cash path specified |
| 17 | Installment receipt dialog / flow | Visual shell draft applied, partial | `payment-dialogs.md §11`; selected-installment context only; partial cheque collection remains unavailable (C-3c) |
| 18 | Supplier payment dialog / flow | Visual shell draft applied, partial | `payment-dialogs.md §11`; ordinary payment/allocation shell only; supplier-overpayment mapping remains open (C-3b) |
| 19 | Bank reconciliation | Visual draft applied, partial | `cash-bank-checks-and-reconciliation.md §14`; matched/unmatched comparison only; supported import format remains open (D-9) |
| 20 | Reports destination / category landing | Visual specification approved under D-151 | `reports-landing-stage1.md §10`; five approved groups and «پایان روز»; no saved/recent section until D-4 is verified |
| 21 | Barcode scan interaction / permission / fallback | Visual draft applied, partial | `barcode-and-receipt-device-states-stage1.md §10.1`; permission, scan, manual fallback and result states; D-6/D-7 remain |
| 22 | Receipt preview / print options | Visual draft applied, partial | `barcode-and-receipt-device-states-stage1.md §10.2`; generic preview/print state only; no unsupported printer, paper width or receipt content claimed (D-6) |

## 3. Shared visual constraints applied

All 17 visual drafts reuse the existing D-146 system; no token value was changed.

- Light: Primary `#596B45`, Background `#F3F0E8`, Surface `#FFFEFA`, SurfaceSecondary `#EAE5D8`, TextPrimary `#343B30`.
- Dark: Background `#141A15`, Surface `#1D261E`, SurfaceSecondary `#263127`, TextPrimary `#F4F1E8`.
- Typography: Vazirmatn with the approved system sans-serif fallback; tabular numerals for money/quantity.
- Spacing: 4dp base; 16dp page gutter (12dp only when constrained); standard card radius 12–16dp; minimum interactive target 48×48dp.
- Restrained border/elevation only; no stacked shadows, glass/blur or decorative motion.
- Persian RTL, Jalali date display, configured currency display, mixed-script identifiers and semantic status icon + label.
- D-149 contrast dispositions remain mandatory: light normal text on SurfaceSecondary uses TextPrimary; normal-size text is not placed on dark Accent-filled surfaces.

## 4. Explicit holds and dependencies

The five held rows remain held for their actual upstream reason. This batch does not close:
- C-3a/b, C-4, C-5, C-11 or C-12.
- D-6 hardware compatibility, D-7 Android rendering/accessibility QA, D-9 bank import format or D-11 warehouse metric data contract.
- Any unresolved financial, accounting, tax, pricing, correction, app-lock or backup-security policy.

The 17 visual drafts do not resolve their separate AC or implementation dependencies. A visual shell must not be used as evidence that an unresolved financial branch is supported.

## 5. Acceptance and next gate

- [x] All 22 Draft-Vis rows reconciled one-to-one with Screen Inventory §7.
- [x] Each row has an explicit visual-draft or upstream-hold disposition.
- [x] Visual applications written to owning specialist artifacts; this file is the review index only.
- [x] D-146/D-149 tokens and visual constraints preserved.
- [x] No new product, financial, accounting, security or Stage 2 rule introduced.
- [x] Visual status totals preserved; no row advanced to Approved.
- [x] Delegated visual review approved 11 specifications under D-151; the remaining 11 Draft rows have explicit upstream/technical dependencies.
- [ ] D-7 device/accessibility verification (320/360/400dp, TalkBack, font scaling, Light/Dark/System, older Android).
- [ ] D-130 v4 read-only audit after visual review and CI evidence is available.

**Conclusion:** Batch 2 review is complete. Eleven visual specifications are Approved under delegated D-151; eleven remain Draft for the explicit dependencies above. D-7 QA and the D-130/CI gates remain open.

## 6. Subsequent visual approval — D-152 (2026-11-29)

After Batch 2, the five onboarding surfaces and More/grouped destinations received their D-146 visual specifications in onboarding-stage1.md §10 and more-menu-stage1.md §10. These six rows are approved under D-152. This does not change the 22-row Batch 2 review result; it advances the overall Screen Inventory to **66 Approved / 11 Draft / 17 Missing**. D-7 QA and the remaining technical/security gates remain open.
