# Stage 1 Visual Application: Eligibility Manifest (Batch 0)

**Date:** 2026-11-25
**Source revision:** branch `docs/stage1-visual-application` @ the `docs/ux-product-inventory-continuation` head `2e3f929d3323bf0d76121041ac115905320f72a9` (PR #13 head; `main` @ `fac024d13e057f71c71cd7eaa6a45ef96ae44d0d` does not yet contain these UX sources).
**Method:** every Screen Inventory §7 row (94) parsed by script; class rules applied mechanically; owning-artifact references verified to exist (link audit); no status inferred from document existence alone.
**Gate rule:** a row enters visual execution only when requirement, specification, structural wireframe and behavior/state dimensions are complete and their approval is recorded. Proposals, Drafts and Blocked rows are excluded until their owning artifact is approved.

## 1. Summary

| Class | Rows | Visual execution decision |
|---|---|---|
| A: Visual UI already owner-approved | 16 | Excluded from new work; reuse as approved constraints |
| B: D-146 visual draft already applied (Batch 1 reconciliation scope) | 32 | Reconciled and verified this pass; owner visual review pending |
| C: Draft with unresolved presentation trigger | 2 | Excluded per task exclusion A; no trigger invented |
| D: Draft Visual with incomplete upstream (AC/Beh/WF partial or Proposed) | 21 | Excluded per task exclusion C; upstream must be approved first |
| E: Visual Missing, upstream incomplete/blocked | 23 | Excluded per exclusions B/C; readiness reported only |
| **Total** | **94** | 0 new screens eligible beyond the 32 already drafted |

## 2. Class A: Visual UI already owner-approved (16, excluded)

| Screen | Approved visual specification |
|---|---|
| Category / tag / attribute management | Package §18.6 (owner-approved 2026-11-25) |
| Inventory receipt form | Package §18.9 (owner-approved 2026-11-25) |
| Inter-warehouse transfer form | Package §18.10 (owner-approved 2026-11-25) |
| Sales entry / POS | Package §18.8 (owner-approved 2026-11-25) |
| Sales invoice draft / create | Package §2.7 (owner-approved 2026-11-25) |
| Sales invoice details | Package §2.8 (owner-approved 2026-11-25) |
| Sales order list / create / details | Package §18.2 (owner-approved 2026-11-25) |
| Fulfillment / delivery form | Package §18.3 (owner-approved 2026-11-25) |
| Partial fulfillment and history | Package §18.3 (owner-approved 2026-11-25) |
| Customer sales return | Package §18.4 (owner-approved 2026-11-25) |
| Purchase order list / create / details | Package §17/§18.11 (owner-approved 2026-11-25) |
| Purchase invoice draft / create | Package §18.1 (owner-approved 2026-11-25) |
| Purchase invoice details / list | Package §18.1 (owner-approved 2026-11-25) |
| Supplier return | Package §18.5 (owner-approved 2026-11-25) |
| People list / search / filters | Package §18.7 (owner-approved 2026-11-25) |
| Person create / edit form | Package §18.7 (owner-approved 2026-11-25) |

## 3. Class B: Batch 1 reconciliation scope (32 rows, D-146 draft present)

| Screen | Owning artifact / visual section | Reconciliation result |
|---|---|---|
| Main bottom navigation | dashboard-and-navigation.md §7 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product quick-add | product-form.md §12.2 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product create form | product-form.md §12 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product edit form | product-form.md §12 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product details — overview | product-details.md §21.2 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product details — inventory | product-details.md §21.3 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product details — prices | product-details.md §21.4 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product details — units and barcodes | product-details.md §21.5 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product details — variants | product-details.md §21.6 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product details — movements | product-details.md §21.7 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Product details — related documents/history | product-details.md §21.8 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Warehouse context selection in stock workflows | product-inventory-entry-points.md §11 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Transfer dispatch / destination receipt | inventory-receipt-and-warehouse-transfer.md §7.2 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Stocktake creation and counting | stocktake-and-adjustment.md §9 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Stocktake review and finalization | stocktake-and-adjustment.md §9 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Inventory correction / reversal | inventory-document-corrections.md §11 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Inventory report — current stock | inventory-report.md §10.2 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Inventory report — movements | inventory-report.md §10.3 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Inventory report — alerts | inventory-report.md §10.4 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| POS cart and line editing | collapsible-checkout-bar.md §11 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Checkout summary and fixed action bar | collapsible-checkout-bar.md §11 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Sales report — overview | sales-report.md §11 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Sales report — invoices | sales-report.md §11 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Sales report — products | sales-report.md §11 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Sales report — customers | sales-report.md §11 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Purchase receipt from invoice | inventory-receipt-and-warehouse-transfer.md §7.1 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Purchase report — overview | purchase-report.md §10 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Purchase report — invoice / receipt / product views | purchase-report.md §10 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Cashbox and bank account management | cash-bank-checks-and-reconciliation.md §13.1 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Cheque lifecycle and events | cash-bank-checks-and-reconciliation.md §13.2 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Financial dashboard drill-down destinations | financial-dashboard-and-reports.md §9 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |
| Simple cash expense entry (D-097) | simple-cash-expense-stage1.md §11 | section exists; D-146 tokens, states, RTL, 320dp, Light/Dark, owner-review boundary verified |

## 4. Class C: Unresolved presentation trigger (2, exclusion A)

| Screen | Existing draft | Open dependency |
|---|---|---|
| Product list | product-list.md §12 (Draft v1) | row quick-action presentation trigger is an owner decision; no tap/long-press/swipe/overflow behavior invented |

## 5. Class D: Draft Visual, incomplete upstream (21, exclusion C)

| Screen | Vis | Blocking upstream gap |
|---|---|---|
| Home dashboard | Draft | home-dashboard-stage1.md §8 owner-bounded items open (card arrangement, secondary indicators, quick-action density) |
| Price selection during sale | Draft | product-pricing.md open-rules list (7 rules) are owner decisions |
| Warehouse details — overview | Draft | warehouse-details.md §10 owner-bounded (metric definitions, overflow actions) |
| Warehouse details — inventory | Draft | warehouse-details.md §10 owner-bounded (row density, advanced filters) |
| Warehouse locations tree and management | Draft | warehouse-details.md §10 owner-bounded (tree presentation) |
| Internal location transfer form | Draft | warehouse-details.md §9.1/§10 owner-bounded (field order, confirmations) |
| POS product search / barcode scan | Draft | behavior Partial: barcode-and-receipt-device-states-stage1.md §9 device validation pending |
| Payment and mixed settlement dialogs | Draft | payment-dialogs.md §9 named cases open (owner/financial decisions) |
| Purchase payment / allocation | Draft | payment-dialogs.md §9 supplier cases open |
| Person account — statement | Draft | person-account.md §4 composition is Proposed, owner review outstanding |
| Person account — invoices | Draft | person-account.md §4 composition is Proposed, owner review outstanding |
| Person account — installments | Draft | person-account.md §4 composition is Proposed; partial cheque case open |
| Person account — cheques | Draft | person-account.md §4 composition is Proposed, owner review outstanding |
| Person account — profile/info | Draft | person-account.md §4 composition is Proposed, owner review outstanding |
| General receipt dialog / flow | Draft | payment-dialogs.md §9 cases open (AC Partial) |
| Installment receipt dialog / flow | Draft | payment-dialogs.md §9 partial-cheque case open |
| Supplier payment dialog / flow | Draft | payment-dialogs.md §9 three source-listed questions open |
| Bank reconciliation | Draft | bank import format engineering/domain dependency (AC Partial) |
| Reports destination / category landing | Draft | reports-landing-stage1.md §8 gaps open (cash-flow choice, recent/saved reports) |
| Barcode scan interaction / permission / fallback | Draft | §9 real-device validation items + owner review pending |
| Receipt preview / print options | Draft | §9 printer model/protocol/content items + owner review pending |

## 6. Class E: Visual Missing, upstream incomplete/blocked (23, exclusions B/C)

| Screen | WF / Beh | Blocking gap |
|---|---|---|
| App launch / initial loading and recovery | Draft / Draft | onboarding-stage1.md §9.1 wireframe/behavior Draft pending owner review (exclusion B) |
| Intro / onboarding pages | Draft / Draft | onboarding-stage1.md §9.2 Draft pending owner review (exclusion B) |
| Demo environment selection/confirmation | Draft / Draft | onboarding-stage1.md §9.3 Draft pending owner review (exclusion B) |
| Demo data deletion preview/confirmation | Draft / Draft | onboarding-stage1.md §9.4 Draft pending owner review (exclusion B) |
| Guided store setup wizard | Draft / Draft | onboarding-stage1.md §§9.5-9.6 Draft pending owner review (exclusion B) |
| Smart assistant card / alerts | Draft / Draft | smart-assistant-stage1.md §8 proposed contract; scope owner-bounded |
| More / grouped destinations | Draft / Draft | more-menu-stage1.md §8 owner decisions open (destination list, local search, offline help) |
| More — Backup Center entry | Draft / Draft | backup-restore-stage1.md §10 security/engineering gates; row Blocked |
| More — Smart Assistant destination | Draft / Draft | smart-assistant-stage1.md §8 proposed contract; scope owner-bounded |
| Smart Assistant — dedicated page | Draft / Draft | smart-assistant-stage1.md §8 proposed contract; scope owner-bounded |
| Settings — Smart Assistant controls | Missing / Partial | settings-stage1.md §13 bounded items; wireframe Missing |
| Settings — SKU custom text-block builder | Missing / Partial | settings-stage1.md §13 bounded items; wireframe Missing |
| Global search / notifications | Missing / Missing | no approved Stage 1 upstream (Req/WF/Beh/AC Missing) |
| Debtors report — overview/list/drill-down | Draft / Partial | historical balance source financial dependency; row Blocked (aging closed by D-145) |
| Manual backup — configuration → result | Draft / Complete | wireframe Draft pending owner review + backup §10 gates; Blocked |
| Backup restore — selection → result | Draft / Complete | wireframe Draft pending owner review + backup §10 gates; Blocked |
| App lock — setup/unlock/recovery | Draft / Partial | failed-attempt/recovery policy and masking scope are owner decisions |
| Settings landing and groups | Missing / Partial | settings-stage1.md §13 bounded items; wireframe Missing |
| Store profile and basic information settings | Missing / Partial | safe-change flow Blocked; settings-stage1.md §13 items; wireframe Missing |
| Regional display settings | Missing / Partial | settings-stage1.md §13 bounded items; wireframe Missing |
| Optional module toggles | Missing / Partial | settings-stage1.md §13 bounded items; wireframe Missing |
| Navigation slot and home customization | Missing / Partial | settings-stage1.md §13 bounded items; wireframe Missing |
| Theme and appearance settings | Missing / Partial | settings-stage1.md §13 bounded items; wireframe Missing |

## 7. Blockers and owner dependencies for visual continuation

1. Product List and Sales Invoice List: row quick-action presentation trigger (owner decision).
2. Onboarding five rows: owner review of onboarding-stage1.md §9 structural/behavior package (exclusion B gate).
3. payment-dialogs §9 three cases; pricing 7 open rules; warehouse-details §10 items; more-menu §8; settings §13; home-dashboard §8; reports-landing §8; smart-assistant §8: owner decision registers gating their rows.
4. Backup/restore §10 security/engineering gates, store-profile safe-change flow, D-097 §10 gates, debtors historical balance source: Blocked rows.
5. Device/component verification (contrast in real components, Vazirmatn shaping, 320/360/400dp, font scaling, TalkBack, older devices) after any visual approval; token-level contrast calculations below are not a certification.

**Rendering evidence:** no Flutter/Android preview environment was available in this pass; no screenshots were produced and none are claimed. All specifications are text/component specifications; device QA remains a separate owner/QA activity.

**Status:** Draft working manifest for owner review. It records eligibility only; it does not approve any visual specification and does not change any Screen Inventory status.

## 8. Owner disposition — 2026-11-26 (D-149)

- The owner approved all 32 Class B visual drafts listed in §3. Their visual status is now Approved in `ui-screen-inventory.md §7`; this is approval of the written screen-specific visual specifications, not device QA or implementation readiness.
- Product List's separate §12 visual draft is also approved. Its existing cart action is explicit in D-143 (separate 48dp target from row navigation); no new gesture is added. This resolves the Product List trigger without changing behavior.
- Sales Invoice List remains the sole unresolved Class C trigger. The approved wireframe in UX-06 Package §2.1 already lists «ثبت دریافت»، «ثبت مرجوعی» and «اصلاح» row actions, but their presentation trigger is not specified. The owner approved adding no new action; this does not authorize removing the existing approved actions or inventing a menu/gesture. Keep Vis=Draft until the existing action presentation is explicitly resolved.
- Contrast disposition: normal text on light `surfaceSecondary` uses `textPrimary` rather than the 4.33:1 `textSecondary` pair; normal-size text is not placed on dark gold `accent`-filled surfaces (4.47:1). Token values remain unchanged.
- Onboarding §9 structural/behavior owner review, the other owner-bounded/domain/engineering/security dependencies, actual Android rendering/accessibility QA and the D-130 audit gate remain open. No implementation handoff or merge is authorized.


## 7. Current-state reconciliation after D-150 and Batch 2 (2026-11-29)

The sections above are the historical Batch 0 snapshot dated 2026-11-25 and are intentionally preserved. They must not be used as the current eligibility list without this reconciliation.

Current Screen Inventory §7 has 94 rows and 11 Vis=Draft rows. D-149 moved Product List §12 into the approved visual set; D-150 resolved the Sales Invoice List trigger and approved the upstream compositions listed below. Batch 2 reviewed every remaining Draft-Vis row:

| Current disposition | Rows | Current treatment |
|---|---:|---|
| Vis Approved | 60 | 49 prior approvals + 11 delegated visual approvals under D-151 |
| Vis Draft — bounded visual application in owning artifact | 6 | Three payment shells, bank reconciliation and two peripheral surfaces remain limited by C/D dependencies |
| Vis Draft — upstream hold | 5 | Do not invent missing behavior/data contracts |
| Vis Missing | 23 | Upstream WF/Beh or security dependencies remain |
| **Total** | **94** | **0 Implementation-ready** |

**The 17 visual applications created in Batch 2 (11 now approved, 6 still Draft):** Home dashboard; Warehouse inventory; Warehouse locations tree; Internal location transfer form; Sales Invoice List; all five Person Account surfaces; General receipt; Installment receipt; Supplier payment dialog; Bank reconciliation; Reports landing; Barcode scan interaction; Receipt preview/print options.

**The five upstream holds:** Price selection during sale (C-4); Warehouse details overview metrics (D-11); POS product search/barcode scan handoff (behavior/device validation); Payment and mixed-settlement dialogs (C-3a/b and C-12); Purchase payment/allocation (WF and financial cases remain open).

The Product List is not a remaining Draft-Vis row: its §12 visual was approved under D-149. The Sales Invoice List is the single presentation-trigger row resolved by D-150; its visual application is now documented in `sales-and-purchase-invoices.md §11`, but Vis remains Draft until owner review.

D-151 approves 11 visual specifications only: Home, Warehouse inventory/tree/transfer, Sales Invoice List, the five Person Account surfaces, and Reports landing. Six visual applications remain Draft (payment shells, bank reconciliation, barcode scan, receipt preview/print); five further rows remain held by upstream gaps. No token, business rule, financial policy or implementation gate is changed. D-7 device/accessibility QA remains a separate verification gate.


## 8. D-152 update — onboarding and More (2026-11-29)

D-152 approves D-146 visual specifications for the five onboarding inventory surfaces and More/grouped destinations. Current Screen Inventory totals are **66 Vis Approved / 11 Vis Draft / 17 Vis Missing**. The remaining Missing rows are not silently treated as visual work: their upstream behavior, security or technical prerequisites remain incomplete. D-7 device/accessibility QA remains mandatory for all approved visual specifications.


## 9. D-153 Assistant visual update — 2026-11-29

D-153 approves four Assistant-related visual specifications: Smart assistant card/alerts, More — Smart Assistant destination, Smart Assistant dedicated page, and Settings — Smart Assistant controls. Current Screen Inventory totals are **70 Vis Approved / 11 Vis Draft / 13 Vis Missing**. Technical message scheduling/persistence and D-7 QA remain separate gates.


## 10. D-154 Settings update — 2026-11-29

D-154 approves four visual specifications: Regional display, optional module toggles, Navigation/Home customization and Theme/appearance. Settings landing/groups received a bounded landing-only visual Draft; detailed group wireframes remain partial. Current Screen Inventory totals are **74 Vis Approved / 12 Vis Draft / 8 Vis Missing**. D-7 QA and security/profile/SKU dependencies remain.


## 11. Visual-Missing triage — 2026-11-29

The eight remaining Missing rows and their exact gates are recorded in stage1-visual-missing-triage.md. The set includes Backup Center/backup/restore (D-2), SKU limits (C-5), global search/notification-center scope (not confirmed Stage 1), Debtors report historical balance (D-3), App lock (C-11) and safe post-setup store-profile migration (B-3). Current totals remain 74/12/8; zero Implementation-ready.
