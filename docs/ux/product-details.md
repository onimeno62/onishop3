# UX: Product details

**Status:** Structural direction, behavior/interaction specification, shared page frame and all seven applicable section compositions are approved (D-135–D-141, 2026-11-14). The only remaining screen-level work is enumerated in §§20.3–20.5: the listed navigation/layout checks, section-specific states, shared-state presentation, three explicit interaction details, and acceptance scenarios. Shared Design System tokens are tracked once in `design-system-stage1.md`; they are not duplicated as a Product Details redesign. This screen is **not yet implementation-ready** until those bounded items and the shared tokens are reconciled.  
**Platform:** Android-first, mobile-first, Persian RTL.

This document defines the product-details screen only. It does not specify the full warehouse operations module.

## 1. Purpose

The product-details screen is the read-oriented place to inspect one product's identity, current commercial information, inventory summary, and related detail sections. Editing and operational actions are available through explicit entry points; the page must not imply that stock can be edited directly.

## 2. Accepted overview structure

The accepted mobile hierarchy is:

1. **Page header:** back navigation, page title, and overflow menu.
2. **Product identity:** optional product image, product name, internal code, category, and active/archive status.
3. **At-a-glance summary:** concise stock and pricing/status information, presented as separate summary items rather than a dense block.
4. **Section navigation:** access to the product overview and related information areas.
5. **Overview content:** primary product information and a compact inventory summary, followed by relevant warnings/status.

This is an accepted structural direction, not a final pixel specification. Exact dimensions and visual styling remain part of the visual-design stage.

## 3. Section navigation model

### 3.1 Sections

The product-details page uses these sections:

- Overview
- Inventory
- Prices
- Units and barcodes
- Variants (only when the product has variants / the feature is relevant)
- Stock movements
- Related documents/history

### 3.2 Navigation behavior

- The section bar is **sticky**: after the user scrolls past it, it remains pinned below the app/page header and available while scrolling the selected section.
- The section bar is a **horizontally scrollable row**. It does not collapse the less frequently used sections into a separate “More” menu.
- The selected section is visually identifiable and remains selected until the user chooses another section or leaves the product.
- Selecting a section changes the displayed content without navigating to a separate top-level destination.
- When a section is selected programmatically (for example, by tapping the stock summary card), the corresponding tab becomes selected and is brought into view if necessary.
- Horizontal tab scrolling and vertical content scrolling are independent.
- Returning to a section within the same product should preserve its scroll position where practical. Switching sections must not reset unrelated section state.
- A section that is not relevant to the product is omitted rather than shown as a confusing disabled tab. In particular, Variants is omitted for a product without variants.

### 3.3 Small-screen and RTL behavior

- The tab row scrolls horizontally; it must not shrink labels until they become unreadable.
- In Persian RTL, the initial/leading section is Overview («نمای کلی»), and directional scrolling follows the platform's RTL conventions.
- The currently selected tab must remain visible after a selection or programmatic jump.
- Tab labels remain concise; longer labels may use a compact approved Persian wording in visual design.

## 4. Header and product identity interactions

### Back navigation
- Back returns to the product list and restores the prior list state: search query, filters, sort order, selected view mode, and scroll position.
- If the list was opened from another in-app context, return to that originating context rather than creating a new product-list destination.
- State restoration must not preserve stale product data as authoritative; the list may refresh its data while retaining the user's navigation context.

### Product image
- The image is optional.
- Tapping an available image opens a larger image viewer; closing it returns to the same details position.
- If no image exists, show a neutral product placeholder. Do not show a broken-image state or imply that an image is required.

### Product code
- The internal code is read-only on this screen.
- Provide a copy action when the code is tapped or through its contextual affordance, with clear success feedback.
- Code uniqueness and editing remain governed by the product form rules.

### Edit action
- An explicit Edit action opens the existing product-edit flow.
- The details screen itself remains read-oriented; inline editing is not used for core product fields or stock.
- After a successful save, refresh the affected details content and remain on the same product. Preserve the current section when it is still valid.
- If the user leaves the edit form with unsaved changes, ask whether to discard them.
- A failed save keeps the user in the edit flow and presents an actionable error; it must not silently discard entered data.
- Changes to finalized historical documents or their snapshots are never made by editing current product information.

## 5. Overflow menu

The overflow menu contains secondary product-level actions, not routine navigation.

Proposed menu items:
- Archive / Reactivate
- Create a copy of this product
- Print product label / details
- View change history
- Share or export product information

Behavior:
- Archive and Reactivate require confirmation and show the resulting status after success.
- Archiving does not delete the product or its history. Archived products remain searchable and viewable but cannot be selected in new sales.
- Creating a copy starts a new-product flow prefilled with eligible descriptive fields. It must not copy stock, historical movements, document links, or identity values such as the internal ID. The new product receives a new unique code according to product-code rules.
- Print, share, and export actions are shown only when the corresponding capability is available in the app. Do not show dead or unreleased actions.
- Change history opens a read-only history view/section.
- Destructive or state-changing actions require confirmation; informational actions do not.
- The menu must not offer direct stock editing or deletion of a product with operational history.

The exact availability of print/share/export actions depends on the implemented Stage 1 capabilities and must not be represented as available before they exist.

## 6. Summary cards and shortcuts

Summary items are interactive entry points:

| Summary item | Tap behavior |
|---|---|
| Stock quantity | Select and reveal the Inventory section |
| Default sales price | Select and reveal the Prices section |
| Stock / product status | Reveal the relevant status explanation or warning in the appropriate section |

Additional behavior:
- A summary item must communicate its destination through its label and affordance.
- Zero stock is shown as a valid stock state, not as missing data.
- If no valid sales price is configured, show “Price required” («نیازمند تعیین قیمت») rather than presenting zero as an ordinary usable selling price.
- A minimum-sales-price threshold violation is a warning, not an automatic price change.
- Any displayed inventory value must come from the authoritative inventory/accounting source and approved costing method. The UI must not calculate it independently.
- Tapping a warning navigates to the relevant information or corrective entry point; it must not silently execute a correction.

## 7. Section content and interaction boundaries

### Overview
- Read-only product identity and primary attributes.
- Compact inventory summary grouped by warehouse.
- Relevant warnings and status explanations.
- Shortcuts may open the appropriate operational entry point, but never directly mutate stock.

### Inventory
- Show quantities independently by warehouse, and by variant when applicable.
- Show the general/unallocated warehouse quantity when no exact storage location is assigned.
- Low-stock thresholds are evaluated per product and warehouse where configured.
- Inventory-related actions are entry points to their own document-based flows. Their detailed forms and validations are outside this screen's scope.

### Prices
- Show the configured sales price levels and identify the store default / product override where relevant.
- Distinguish manually entered prices from formula-derived prices where the domain model exposes that information.
- Show persistent review warnings when a reference-price change requires review of manually maintained prices.
- Show optional purchase reference price as informational only, clearly distinct from actual inventory cost.
- Show the optional minimum sales price as a warning threshold.
- The UI displays pricing results from centralized pricing logic; it does not independently calculate them.

### Units and barcodes
- Show the base unit, additional purchase/sales units, conversion factors, and associated barcodes.
- Barcodes are displayed as identifiers; this screen does not silently reassign or duplicate them.
- Editing these values uses the product-edit flow and its validation.

### Variants
- Show only real, sellable variant combinations.
- Each variant has its own identity and stock; show its own barcode and price only when configured.
- Shared versus independent variant pricing must be represented according to the product's saved configuration.
- Do not generate or imply nonexistent Cartesian combinations.

### Stock movements
- Read-only chronological movement history with movement type, date, quantity, warehouse, and source document where available.
- Opening a source document navigates to its read-only detail view, subject to access permissions.
- A movement record is not directly editable from this list. Corrections use the appropriate document-based correction flow.

### Related documents/history
- Show linked purchase, sales, return, transfer, adjustment, and other relevant documents when applicable.
- Opening a document navigates to its detail view.
- Product attribute change history is read-only and should be distinguishable from stock movement history.

## 8. Special product states

### No image
Show a neutral placeholder; all other product actions remain available.

### Zero stock
Show zero as a valid quantity and retain access to movements and documents. Do not offer a direct “edit quantity” control.

### Archived product
Show a persistent Archived status. The product remains searchable and viewable. It cannot be selected for new sales. Reactivation is available through the overflow menu, subject to confirmation.

### Product with variants
Show total stock only as a clearly labelled aggregate where useful; variant-level stock remains available in Inventory and Variants. Do not imply that the aggregate can be edited.

### Missing or invalid selling price
Show “Price required” or the relevant warning. Follow the approved sales rule that such a product cannot be selected/finalized in an ordinary sale until a valid price is available.

### No movement or related documents
Show a concise empty state that explains no records exist yet. Do not show fabricated sample records.

## 9. Loading, offline, error, and access states

- **Initial loading:** use lightweight skeleton placeholders for identity, summary, and section content; avoid blocking the whole page if independent content can load separately.
- **Section loading:** keep the header and sticky section bar available while the selected section loads.
- **Empty state:** distinguish “no records exist” from “data could not be loaded.”
- **Error:** provide a clear retry action. Do not replace valid cached content with an empty state when refresh fails.
- **Offline:** use locally stored data in the offline-first app and communicate when information may be stale. Do not imply a successful refresh while offline.
- **Stale data:** show last-updated information where it materially affects interpretation.
- **Restricted access:** hide or disable unavailable operations with an understandable explanation, while preserving permitted read-only information.
- **No permission to edit:** retain the details view and omit or disable Edit with a clear reason.
- **Partial failure:** if one section fails, other successfully loaded sections remain usable.

## 10. Domain and integrity constraints

These existing approved product rules must remain consistent in this screen:

- Product stock is derived from valid stock movements/documents; it is never directly edited on the product form or details screen.
- Stock is tracked independently per warehouse.
- Exact storage location is optional; quantities without a specific location remain at the warehouse's general/unallocated level.
- Product variants, when enabled, have independent identities and stock.
- Stage 1 does not permit negative stock.
- A product's optional purchase reference price is informational only and is not actual inventory cost.
- If inventory value is displayed, it must use the approved costing method and authoritative inventory/accounting data; the UI must not calculate it independently.
- The optional minimum sales price is a warning threshold, not a replacement for the selected sales price.
- Archived products remain viewable/searchable but cannot be selected for new sales.
- The product image is optional.
- Historical finalized documents and their snapshots are not rewritten by changes to current product data.

## 11. Out of scope

- Full warehouse receipt, issue, transfer, counting, and adjustment flows.
- Warehouse document list and document-detail screens.
- Final pricing or costing calculations.
- Pixel-level visual tokens, spacing, typography, colors, and icon specifications.
- Implementation architecture or code.

These topics must be handled in their own design scope and must reuse the approved product/domain rules.

## 12. Visual-design handoff

The visual-design stage must validate:
- Sticky header and sticky tab-bar stacking without covering content.
- Horizontal tab scrolling in Persian RTL on narrow Android screens.
- Clear selected-tab indication and readable labels.
- Summary-card tap affordances and warning hierarchy.
- Long product names/codes, no-image placeholder, zero-stock, archived, and variant states.
- Loading, offline, partial-error, and empty states.
- Touch target sizes and performance on lower-end Android devices.


## 13. Owner-approved visual UI — 2026-11-14

**Approval status:** Approved for the visual direction and the screen composition represented in the interactive Product Details preview. This approval closes the visual review of the shared page frame; it does not claim that every section-level layout or every exceptional state has a finished visual specification.

### Approved visual scope

- The page header, back action, title, and secondary-action placement.
- Product identity area, including optional image/placeholder, product name, code, category, and active/archive status.
- Separate at-a-glance summary items for stock and pricing/status rather than a dense combined block.
- Sticky, horizontally scrollable section navigation with a clearly identifiable selected section.
- Card/surface-based content grouping, readable information hierarchy, and distinct warning/status treatment.
- The visual direction shown for the representative states: normal product, no image, zero stock, archived product, missing selling price, product with variants, offline/stale information, and loading/error presentation.

### Explicit limits of this approval

- The interactive state selector used during review is a prototype-only review control; it is not an application feature.
- Exact palette values, typography, font sizes, spacing, dimensions, radii, and component tokens are not approved by this screen review. They remain governed by the shared Stage 1 Design System review and D-133.
- At the time of the D-135 review, detailed section compositions were still pending. Subsequent owner approvals D-136 through D-141 have since approved the composition of Inventory, Prices, Units and barcodes, Variants, Stock movements, and Related documents/history respectively. These later approvals supersede that earlier pending-status statement only for the composition-level scope they explicitly cover; detailed exceptional states, responsive refinements, and shared tokens remain open.
- The previewed loading/error treatment does not close all behavior states already specified in this document, including partial failure, empty data, stale cache, restricted access, and no edit permission. Their final visual treatment remains to be completed where not explicitly shown and reviewed.

### Screen-level completion status

| Area | Visual status | Remaining work |
|---|---|---|
| Shared page frame, identity, summary, and section navigation | Composition approved (D-135) | Apply shared tokens after Design System approval; verify sticky-header/tab stacking and small-screen RTL behavior |
| Overview | Composition approved (D-135) | Complete content variants, long-content behavior, and responsive details |
| Inventory | Composition approved (D-136) | Variant-specific warehouse rows; empty/loading/offline/stale/partial-failure/access states; long warehouse names and responsive refinements |
| Prices | Composition approved (D-137) | Temporary pricing, customer/quantity rules, overlapping/conflicting rules, invalid/stale reference data, permissions, and responsive refinements |
| Units and barcodes | Composition approved (D-138) | Empty and multiple-unit/barcode states, long identifiers, variant-specific mapping, permissions, and responsive refinements |
| Variants | Composition approved (D-139) | Independent-price detail, deactivated variants/history, no-variant omission, large variant counts, and responsive refinements |
| Stock movements | Composition approved (D-140) | Full movement-type coverage, date/filter/pagination behavior, paired-transfer filtering, variant detail, source access, and exceptional states |
| Related documents/history | Composition approved (D-141) | Full linked-document coverage, history sorting/filter/pagination, unavailable source access, long histories, and exceptional states |
| Cross-section loading, offline, stale, partial failure, empty, and permission states | Behavior specified in part; visual completion pending | Define consistent section-level and page-level treatments; preserve usable cached/loaded sections when another section fails |

### Preservation constraints

- The accepted structural and behavioral specification above remains unchanged.
- Stock and financial values continue to come from authoritative domain/application data; the UI must not calculate them independently.
- No direct stock editing, historical rewriting, or unapproved capability is introduced by the visual design.
- The approved visual direction must remain consistent with D-133: one Stage 1 skin, restrained elevation, and no premature commitment to exact shared tokens.



## 14. Owner-approved Inventory section visual composition — 2026-11-14

**Approval status:** The owner approved the presented Inventory section layout on 2026-11-14. This approves its information grouping and operational entry-point composition, not every detailed row variant or shared design token.

### Approved composition

1. **Inventory summary:** a clear product-level total quantity and a distinct stock-status indicator. Zero remains a valid quantity, not a missing-data state.
2. **Warehouse breakdown:** separate, readable warehouse rows. Each row shows that warehouse's quantity and, when location data exists, a concise distinction between specifically located and general/unallocated quantity.
3. **Low-stock visibility:** show the configured threshold and warning in the context of the affected warehouse; do not imply that a product-wide aggregate alone determines every warehouse's status.
4. **Operational actions:** a compact 2-column group of four entry points:
   - Receive stock
   - Transfer between warehouses
   - Stocktake
   - Stock movements
5. **Read-only boundary:** quantities and summaries are informational. No inline quantity editor, plus/minus stock control, or direct mutation is permitted.

### Interaction and data constraints

- Selecting a warehouse row opens that warehouse's context for the same product, preserving product context.
- Product-level stock movements open the product history across all warehouses by default.
- Receive stock requires an explicit destination warehouse; transfer requires explicit source and destination; stocktake requires the warehouse to count. Product/variant context is passed according to the approved inventory entry-point specification.
- All stock-changing actions continue through their canonical document workflows. A displayed quantity changes only after the corresponding document is successfully persisted/finalized according to its workflow.
- The product-level transfer action must not preselect a source or destination warehouse.
- The sample quantities and sample warehouse names shown in the review preview are illustrative only and are not product defaults, requirements, or test fixtures.

### Remaining visual work

- Detailed variant-specific warehouse rows and aggregate/variant breakdown.
- Full empty, loading, offline/stale, partial-failure, restricted-access, and no-permission treatments.
- Long warehouse names, large quantities, small-screen wrapping, and responsive refinements.
- Apply the shared Stage 1 tokens only after the independent Design System approval.

### Preservation

The approved inventory entry-point rules in `product-inventory-entry-points.md`, warehouse rules, stock movement invariants, and Stage 1 no-negative-stock rule remain unchanged. D-136 approves presentation only and introduces no new stock workflow or business rule.


## 15. Owner-approved Prices section visual composition — 2026-11-14

**Approval status:** The owner approved the presented Prices section composition on 2026-11-14. This approval covers the visual hierarchy and the example presentation described below; it does not approve new pricing rules or the shared Design System tokens.

### Approved composition

1. **Three configurable price levels:** present the three existing sale-price levels as distinct, clearly named rows/cards. Labels are configurable; example labels such as retail, wholesale, and discount are illustrative only.
2. **Default price:** make the currently effective default price identifiable without confusing the store-wide default with a product-specific override.
3. **Price method:** distinguish manually maintained values from values suggested/calculated by the configured pricing method.
4. **Reference-price distinction:** show the purchase reference price separately from actual inventory cost. The two must not be presented as interchangeable.
5. **Review warning:** when a reference-price change may leave a manually maintained sale price needing review, show a contextual warning rather than silently changing that manual price.
6. **Optional minimum sale price:** if configured, show its warning as a separate contextual status; do not imply that this threshold is mandatory for every product.
7. **Read-only boundary:** this product-details section is for inspection. Editing remains in the existing product-edit/pricing workflow.

### Data and business-rule constraints

- The three price levels, configurable names, default-price resolution, manual/calculated methods, and reference-price semantics remain governed by `product-pricing.md` and the pricing rules in `skills/store-business-rules/references/calculations.md`.
- Formula-dependent values follow their approved pricing method; manual independent prices are not silently overwritten. Calculated prices remain suggestions until owner confirmation.
- The UI displays authoritative pricing results and warnings; it does not independently calculate pricing rules.
- Sample names and amounts shown in the review preview are illustrative only and are not defaults, requirements, or test fixtures.

### Remaining visual work

- Detailed states for temporary pricing, customer/quantity rules, conflicting or overlapping rules, unavailable reference data, invalid/stale values, and permissions.
- Complete empty, loading, offline/stale, partial-failure, and error treatments.
- Long configurable labels, large amounts, digit settings, small-screen wrapping, and responsive refinements.
- Apply shared Stage 1 tokens only after the independent Design System approval.

### Preservation

This approval is presentation-only. It does not change the three-price model, pricing precedence, formulas, rounding, cost basis, promotion rules, financial snapshots, or any other existing business rule. Exact colors, fonts, dimensions, spacing, and shared tokens remain provisional under D-133.


## 16. Owner-approved Units and barcodes section visual composition — 2026-11-14

**Approval status:** The owner approved the presented Units and barcodes section composition on 2026-11-14. This approval covers the information hierarchy and grouping shown in the preview, not every exceptional state or shared Design System token.

### Approved composition

1. **Base unit:** identify the product's single base unit clearly and distinguish it from all secondary units.
2. **Secondary units:** display each configured purchase/sales unit as a separate row or card, with its conversion factor to the base unit immediately visible.
3. **Barcode grouping:** group barcode identifiers by their target: the product/base unit or a specific secondary unit/package. The relationship must remain explicit and unambiguous.
4. **Identifier actions:** provide a copy affordance for a barcode without making the barcode itself editable on this details screen.
5. **Read-only boundary:** the section is for inspection. Unit and barcode changes remain in the existing product create/edit workflow.

### Domain and integrity constraints

- Each product has exactly one base unit. Inventory quantities are stored and calculated in the base unit.
- Secondary units use their configured conversion factor to the base unit; quantity precision and conversion behavior remain governed by the approved product and business rules.
- A product may have multiple barcodes. Each barcode maps to the product itself or a specific unit/package; variant barcodes remain associated with their variant where applicable.
- A barcode duplicated across different products is not allowed. Scanning a package barcode must resolve its mapped unit.
- After stock movements exist, changing the base unit or a conversion factor is not a free edit; it requires the controlled correction process that preserves history.
- Phone numbers, barcodes, serials, and codes are stored as ASCII. RTL presentation must isolate barcode/code strings as left-to-right where necessary, and copy must preserve the exact identifier.

### Preview data

The sample product, unit names, conversion factor, and barcode strings in the review preview are illustrative only. They are not defaults, requirements, or test fixtures.

### Remaining visual work

- Empty state when no secondary units or additional barcodes exist.
- Multiple secondary units and multiple barcodes per unit, long identifiers, large text settings, and small-screen wrapping.
- Variant-specific barcode presentation and any restricted/no-edit permission states.
- Loading, offline/stale, partial-failure, and error treatments.
- Apply shared Stage 1 tokens only after the independent Design System approval.

### Preservation

This approval is presentation-only. It does not change unit definitions, conversion arithmetic, quantity precision, barcode uniqueness, barcode-to-package mapping, variant rules, or the controlled correction policy. Exact colors, fonts, dimensions, spacing, and shared tokens remain provisional under D-133.


## 17. Owner-approved Variants section visual composition — 2026-11-14

**Approval status:** The owner approved the presented Variants section composition on 2026-11-14. This approval covers the visual grouping and representative real-variant rows, not every variant state or shared Design System token.

### Approved composition

1. **Real combinations only:** show only explicitly configured, real, sellable combinations. Do not generate or imply the full Cartesian set of attribute values.
2. **Variant identity:** each row/card identifies the combination clearly and shows its own variant identity/code where available.
3. **Independent stock:** show stock as a property of that exact variant; any product-level aggregate remains clearly distinguished from per-variant quantities.
4. **Optional barcode:** show a barcode only when one is configured for that variant. A missing barcode is not an error and must not be represented as a required setup item.
5. **Price relationship:** make it clear whether the variant uses the shared product price or has an independently configured price. Do not imply that an independent price exists when the saved configuration uses shared pricing.
6. **Read-only boundary:** this section is for inspection. Variant, stock, barcode, and price changes remain in their existing product and operational workflows.

### Domain and integrity constraints

- Variant combinations retain their independently defined identity and stock.
- Only combinations explicitly selected or created as real sellable variants are displayed; no automatic Cartesian generation is introduced.
- Shared pricing remains the default. Independent variant pricing, when configured, follows the existing three-level price structure.
- A parent product price change must not silently change an independently configured variant price.
- Deactivated variants remain available in historical records but cannot be selected for new sales.
- Variant barcodes remain optional and associated with the relevant variant; existing barcode uniqueness and mapping rules are unchanged.
- Inventory remains derived from valid movements/documents. This visual approval introduces no direct stock editing or new stock workflow.

### Preview data

The sample product, variant combinations, identifiers, stock quantities, barcode, and price relationship shown in the review preview are illustrative only. They are not defaults, requirements, or test fixtures.

### Remaining visual work

- Independent-price variants with all applicable price levels and price-review warnings.
- Deactivated variants and their distinction from variants available for new sales, while preserving historical visibility.
- Empty state when no real variants exist (the tab remains omitted for products without variants).
- Large variant counts, long attribute values/identifiers, missing optional barcodes, and small-screen wrapping.
- Loading, offline/stale, partial-failure, restricted-access, and no-edit-permission treatments.
- Apply shared Stage 1 tokens only after the independent Design System approval.

### Preservation

This approval is presentation-only. It does not change variant definitions, selection/creation rules, stock derivation, barcode uniqueness, pricing precedence, the three-level pricing model, deactivation/history behavior, or sales eligibility. Exact colors, fonts, dimensions, spacing, and shared tokens remain provisional under D-133.


## 18. Owner-approved Stock movements section visual composition — 2026-11-14

**Approval status:** The owner approved the presented Stock movements section composition on 2026-11-14. This is a visual-composition approval, not completion of every filter, movement type, exceptional state, or shared Design System token.

### Approved composition

1. **Read-only movement history:** present stock movements as an inspection/history list. Do not expose direct editing or deletion of a finalized movement.
2. **Warehouse scope:** when opened from product details, the initial scope is all warehouses. Provide an explicit warehouse filter without silently changing the meaning of the product-level history.
3. **Movement identity:** each row/card identifies the movement type, signed quantity, business date, and relevant warehouse.
4. **Source-document traceability:** show the originating document reference when one exists and provide navigation to that source document's details.
5. **Transfer pairing:** represent an inter-warehouse transfer as linked outbound and inbound movements, visibly associated with the same transfer document.
6. **Chronology:** present the newest movements first in the approved composition.

### Domain and integrity constraints

- On-hand stock remains derived from valid stock movements; the UI must not calculate authoritative stock or permit direct quantity edits.
- A transfer creates the outbound movement from the source warehouse and inbound movement to the destination warehouse as one atomic transaction.
- Finalized stock/financial documents are not physically deleted or edited in place. Corrections use the approved linked reversal/correction workflow, retaining reason and history.
- Stocktake/adjustment requires a reason and remains governed by the existing stock-document workflow.
- Movement dates, effective dates, system timestamps, warehouse references, and source-document references retain their established domain meanings.
- The section exposes navigation to existing documents only; it does not redesign receiving, transfer, stocktake, sale, return, or correction workflows.

### Preview data

All sample product names, movement types, dates, quantities, warehouse names, and document identifiers shown in the review preview are illustrative only. They are not defaults, requirements, or test fixtures.

### Remaining visual and interaction work

- Full movement-type coverage, including initial entry, purchase receipt, sale, sale return, supplier return, transfer, and adjustment.
- Empty history, no matching filter results, large histories, pagination/incremental loading, and date-range filtering.
- Variant-level movement identification where variants are enabled.
- Missing/unavailable source documents, restricted access, no permission, loading, offline/stale, partial failure, and error treatments.
- Clarify whether and how a paired transfer is grouped or expanded when filtering one warehouse versus all warehouses; preserve visibility of the counterpart without implying it belongs to the selected warehouse.
- Large quantities, long document identifiers, long warehouse names, large text settings, and responsive small-screen behavior.
- Apply shared Stage 1 tokens only after the independent Design System approval.

### Preservation

This approval is presentation-only. It does not change stock movement types, stock derivation, transfer atomicity, document lifecycle, correction/audit rules, stocktake rules, or warehouse semantics. Exact colors, fonts, dimensions, spacing, and shared tokens remain provisional under D-133.


## 19. Owner-approved Related documents/history section visual composition — 2026-11-14

**Approval status:** The owner approved the presented Related documents/history tab composition on 2026-11-14. This is a visual-composition approval; it does not close every document category, filter, exceptional state, or shared Design System token.

### Approved composition

1. **Related operational documents:** show relevant linked documents in a distinct, scannable group. The reviewed examples included purchase invoices, sales invoices, sales returns, warehouse transfers, and stocktakes. Other applicable linked documents, including adjustments, remain governed by the owning domain specifications.
2. **Separate product attribute history:** show changes to the product's own attributes in a second, visually distinct group—not mixed into operational documents or stock movements.
3. **Change detail:** where available, product-history entries show the changed field, before/after values, event time, and actor.
4. **Document navigation:** selecting a related document opens that document's detail view and preserves the originating product-details context for return navigation.
5. **Read-only history:** product attribute history is inspect-only. This section does not provide direct editing of finalized documents or historical entries.
6. **No duplicate movement list:** stock movements remain in the dedicated Stock movements section and are not repeated as a second movement-history list here.
7. **Real empty states:** when no linked documents or product changes exist, show an honest empty state; never render illustrative preview records as actual store data.

### Domain and integrity constraints

- Linked document categories, lifecycle, visibility, correction, and access rules remain governed by their owning domain specifications.
- Finalized documents and their historical snapshots are not deleted or rewritten. Corrections follow the approved linked, auditable correction workflows.
- Restricted access to a source document must not expose unauthorized details. Preserve permitted metadata and explain when the full document cannot be opened.
- This section is a navigation and inspection surface; it does not introduce new document workflows or change stock/accounting behavior.
- Historical product-attribute changes remain distinct from stock movement history and from the current product values.

### Preview data

All sample product names, counterparties, dates, statuses, and document identifiers shown in the review preview are illustrative only. They are not defaults, requirements, or test fixtures.

### Remaining visual and interaction work

- Complete coverage of all applicable linked document types and their labels/statuses.
- Define sorting/filtering and pagination or incremental loading if required for large histories.
- Empty history, no matching results, long histories, missing/unavailable source documents, restricted access, and no permission states.
- Loading, offline/stale, partial-failure, retry, and error treatments.
- Long document identifiers, long counterpart names, long before/after values, large text settings, and responsive small-screen behavior.
- Apply shared Stage 1 tokens only after the independent Design System approval.

### Preservation

This approval is presentation-only. It does not change document lifecycle, stock movement semantics, auditability, correction policy, historical snapshots, or access controls. Exact colors, fonts, dimensions, spacing, and shared tokens remain provisional under D-133.

## 20. Product Details screen consistency review — 2026-11-14

**Review status:** Documentation consistency pass completed against the current product/domain UX specifications and owner approvals D-135 through D-141. This review reconciles status and traceability; it does not create a new product decision or expand implementation scope.

### 20.1 Consolidated approval state

- **Structure:** the accepted page hierarchy and section-navigation model in sections 2–3 remain the structural baseline.
- **Behavior:** the interactions, read-only boundaries, source-document navigation, origin-context restoration, offline behavior, and domain constraints in sections 4–10 remain the behavioral baseline.
- **Visual composition:** the shared frame/overview and the six applicable detail sections have composition-level owner approval: D-135 (page frame and overview direction), D-136 (Inventory), D-137 (Prices), D-138 (Units and barcodes), D-139 (Variants), D-140 (Stock movements), and D-141 (Related documents/history).
- **Design System:** exact palette values, typography, dimensions, spacing, radii, elevations, and shared component tokens remain provisional under D-133 and the Draft design-system-stage1.md. Screen-level composition approval does not approve those tokens.
- **Readiness:** Product Details is not implementation-ready until the remaining screen-level visual/state work and acceptance coverage below are completed and reconciled with the shared Design System.

### 20.2 Cross-section consistency rules

1. **One product context:** changing sections does not create a new top-level destination. Back navigation restores the originating list/context, including search, filters, sorting, view mode, and scroll position where available.
2. **Conditional Variants section:** omit the Variants tab entirely when the product has no configured real variants. Do not show a disabled placeholder tab or generated Cartesian combinations.
3. **Read-only details surface:** product fields, prices, units/barcodes, variant configuration, stock and history are inspected here. Editing uses the existing product-edit flow; stock-changing actions use their canonical document workflows.
4. **No duplicated stock history:** the Stock movements section owns the chronological movement list. Related documents/history may link to operational source documents, but must not repeat the movement list as a second history feed.
5. **Authoritative values:** stock, price, cost, and other financial values are displayed from authoritative application/domain results. The UI must not calculate or infer them. Unavailable or stale data must not be represented as zero or as a current authoritative value.
6. **Source-document navigation:** opening a movement source or related operational document opens its permitted read-only detail view and preserves the product-details origin for return navigation. Permission restrictions must not leak protected document content.
7. **Historical integrity:** current product edits do not rewrite finalized documents, historical snapshots, movements, or audit records. Corrections follow their owning approved document workflows.
8. **Preview-data isolation:** all names, codes, quantities, prices, dates, counterparties, statuses, and identifiers in visual previews are illustrative. They are not defaults, test fixtures, or live data.
9. **Stage boundary:** this screen does not add the Stage 2 product financial tab, advanced pricing formulas, or product-level interactive charts to Stage 1.

### 20.3 Remaining screen-level work

**Navigation and layout**
- Validate sticky header and section-bar stacking so neither covers content during vertical scrolling.
- Validate independent horizontal tab scrolling and vertical content scrolling in Persian RTL on narrow Android widths.
- Confirm the selected tab remains visible after selection/programmatic navigation and that section scroll positions are retained where practical.
- Verify long Persian labels, mixed Persian/Latin product names, SKU/barcode isolation, large system font scaling, and touch-target sizes.

**Section-specific visual/state completion**
- Overview: long names/codes, multiple status/warning combinations, missing or stale summary data, and responsive wrapping.
- Inventory: variant-level warehouse breakdown and all empty/loading/offline/stale/partial-failure/permission states.
- Prices: temporary prices, customer/quantity rules, conflicting rules, invalid/stale reference data, and all applicable access/empty/error states.
- Units and barcodes: no secondary units/no extra barcodes, multiple mappings, long identifiers, variant barcodes, and copy feedback/error.
- Variants: no-variant omission, deactivated variants with historical visibility, independent prices, large variant counts, and long attribute values.
- Stock movements: all applicable movement types; date-range and warehouse filtering; pagination/incremental loading; variant identity; missing/restricted source documents; and paired-transfer behavior under a single-warehouse filter.
- Related documents/history: all applicable linked document types and statuses; chronological behavior; filter/sort/pagination if required; long histories; missing/restricted source documents; and clear separation between operational documents and product-attribute changes.

**Shared states**
- Complete consistent visuals for initial/section loading, no records, no filter results, offline/cached-stale data, refresh failure, partial section failure, retry, restricted access, and no edit permission.
- Distinguish a genuinely empty result from unavailable/failed data. Preserve successfully loaded sections if another section fails.
- Use Jalali business-document dates by default; keep system event timestamps distinct. Respect configured digit display and exact Rial/Toman boundary formatting; preserve ASCII identifiers and LTR isolation where required.

### 20.4 Interaction dispositions — resolved under D-148

- The proposed overflow item “View change history” is omitted. D-141's Related documents/history section is the sole product-attribute history destination; no duplicate route is created.
- Movement and related-document history use a Jalali start/end date range, inclusive of both selected dates, defaulting to all dates. Results remain newest first. The range can be cleared without changing other filters.
- Histories load incrementally in batches of 50 rows. The batch size is an implementation tuning parameter; filter values and logical list position are retained when returning from a source document.
- Under a single-warehouse filter, the matching movement remains the primary row. Its paired transfer side is shown only as counterpart metadata with the other warehouse and shared transfer-document link; the counterpart quantity is never attributed to the selected warehouse. In all-warehouse view, both sides are visibly paired by the shared document.
- Product attribute changes remain in the read-only history group; operational documents remain in their separate group; stock movements remain exclusively in the Stock movements section. D-135–D-141 compositions and all domain integrity rules remain unchanged.

### 20.5 Acceptance coverage required before handoff

- Product with no image, no variants, zero stock, archived status, missing sale price, and long identity fields.
- Product with multiple real variants, independent variant price, optional/missing variant barcode, and deactivated historical variant.
- Product with multiple warehouses, unallocated quantity, low-stock warning, and variant-level warehouse quantities.
- Product with no movements/documents, long histories, date/warehouse filters, and linked source-document navigation.
- Inter-warehouse transfer with both movement sides visible and correctly paired; filtering one warehouse must not misattribute the counterpart.
- Product edit round-trip preserves product and section context; failed save retains entered data.
- Offline/stale cache, section-specific failure, retry, restricted document access, and no-edit-permission scenarios.
- RTL, Jalali dates, configured digit display, Toman/Rial presentation, long Latin identifiers, and large font scaling.

### 20.6 Preservation

This consistency review changes no approved product behavior, business rules, document lifecycle, inventory/accounting semantics, or Stage 1 boundary. It does not approve exact visual tokens or close the D-130 project-wide audit. Existing decisions D-135 through D-141 remain the approval record; this section only consolidates their current scope and remaining work.


## ۲۱. اعمال بصری صفحه جزئیات کالا بر مبنای D-146 — Draft برای بازبینی مالک

**وضعیت:** پیش‌نویس اعمال بصری برای قاب صفحه و هفت بخش جزئیات کالا. ترکیب‌های تأییدشده D-135 تا D-141 حفظ می‌شوند؛ این بخش آن‌ها را بازطراحی نمی‌کند. توکن‌های مشترک D-146 مبنا هستند و هیچ قاعده محصولی/مالی/موجودی جدیدی ایجاد نمی‌شود.

### ۲۱.۱ قاب صفحه و هویت کالا

- قاب از پس‌زمینه اصلی D-146 و App Bar فشرده استفاده می‌کند؛ بازگشت در سمت راست، عنوان/نام صفحه در ناحیه مرکزی و اقدام‌های مجاز موجود در سمت چپ قرار می‌گیرند.
- ناحیه هویت کالا یک سطح واحد و کم‌ارتفاع است: تصویر یا جایگزین خنثی، نام کالا، کد داخلی LTR، دسته و وضعیت فعال/بایگانی. از هدر تصویری بزرگ یا چند کارت هویت موازی استفاده نشود.
- کد داخلی با کنترل کپی موجود مشخص شود؛ هیچ ویرایش درون‌صفحه‌ای به این ناحیه اضافه نشود.
- خلاصه موجودی و قیمت در دو کارت/آیتم مجزا باقی می‌مانند. هر کارت عنوان، مقدار معتبر و مقصد خود را آشکار می‌کند؛ مقدار صفر، داده ناموجود و داده قدیمی سه حالت بصری متفاوت دارند.
- نوار تب افقی چسبان زیر App Bar باقی می‌ماند. تب انتخاب‌شده با Primary Container و نشانگر/متن واضح مشخص شود؛ تب‌های دیگر روی سطح خنثی قرار گیرند. اسکرول افقی تب‌ها از اسکرول عمودی محتوا مستقل است.
- منوی سرریز فقط اقدام‌های موجود و مجاز را نمایش می‌دهد. «مشاهده تاریخچه تغییرات» طبق D-148 به‌عنوان مسیر تکراری اضافه نمی‌شود.

### ۲۱.۲ نمای کلی

- اطلاعات پایه در گروه‌های کوتاه و قابل اسکن قرار می‌گیرند؛ عنوان گروه 16–18sp و مقدارها 14–16sp مطابق Design System.
- خلاصه موجودی به تفکیک انبار در سطح ثانویه و بدون کنترل ویرایش مقدار نمایش داده شود.
- هشدارهای وضعیت، قیمت یا موجودی در ردیف/کارت معنایی مستقل با آیکون و متن ارائه شوند؛ رنگ به‌تنهایی کافی نیست.
- نبود تصویر، نام طولانی، کد طولانی، قیمت نامعتبر و وضعیت آرشیو باید در همان قاب هویت قابل تشخیص باشند؛ هیچ داده نمونه به‌عنوان داده واقعی نمایش داده نشود.

### ۲۱.۳ بخش موجودی

- ابتدا خلاصه مقدار کل معتبر و وضعیت موجودی در دو عنصر مجزا نمایش داده شوند؛ صفر مقدار معتبر است.
- سپس فهرست انبارها به‌صورت ردیف‌های سطحی و جداشده با Divider ارائه شود. نام انبار، مقدار، واحد و در صورت وجود محل دقیق/مقدار تخصیص‌نیافته در یک سلسله‌مراتب روشن قرار گیرند.
- هشدار حداقل موجودی در همان ردیف انبار مربوط نمایش داده شود؛ از هشدار کلی‌ای که انبار مربوط را پنهان کند پرهیز شود.
- چهار ورودی عملیاتی مصوب در گروه دو ستونه و با هدف لمسی حداقل 48dp قرار گیرند: ورود موجودی، انتقال بین انبارها، شمارش موجودی و گردش‌ها. این‌ها فقط نقطه ورود به گردش‌های سندی خود هستند.
- برای تنوع‌ها، مقدار تجمیعی از مقدار هر تنوع بصری جدا بماند؛ ردیف انبار یا تنوع نباید قابل ویرایش مستقیم شود.

### ۲۱.۴ بخش قیمت‌ها

- سه سطح قیمت موجود در ردیف‌ها/کارت‌های مستقل و هم‌تراز نمایش داده شوند؛ نام هر سطح از تنظیم فروشگاه می‌آید و برچسب نمونه ثابت نشود.
- قیمت پیش‌فرض مؤثر با نشانگر متنی «پیش‌فرض» از سایر سطح‌ها متمایز شود. منبع مقدار (پیش‌فرض فروشگاه/قیمت اختصاصی کالا) و روش (دستی/پیشنهادی) فقط در صورت وجود داده معتبر و مطابق منبع قیمت‌گذاری نمایش داده شوند.
- قیمت خرید مرجع در گروهی جدا با برچسب صریح «اطلاعاتی؛ نه بهای واقعی موجودی» قرار گیرد.
- حداقل قیمت فروش، در صورت پیکربندی، به‌صورت هشدار زمینه‌ای مستقل نمایش داده شود؛ هیچ قیمت یا فرمولی در UI محاسبه یا بازنویسی نشود.
- تعارض/قدیمی‌بودن/ناموجودبودن داده مرجع به‌صورت وضعیت مستقل نمایش داده شود؛ تا تعیین تکلیف قواعد باز قیمت‌گذاری، اقدام یا نتیجه ساختگی ارائه نشود.

### ۲۱.۵ بخش واحدها و بارکدها

- واحد پایه در ابتدای محتوا با برچسب روشن و سطح Primary Container محدود مشخص شود.
- هر واحد فرعی در ردیف مستقل با نام واحد و ضریب تبدیل به واحد پایه نمایش داده شود؛ در عرض کم، ضریب به خط دوم منتقل می‌شود.
- بارکدها زیر گروه هدف خود (کالا/واحد/تنوع) قرار گیرند؛ شناسه‌ها با فونت عددی خوانا و جهت LTR نمایش داده شوند.
- اقدام کپی به‌صورت آیکون مستقل با هدف لمس 48dp و بازخورد متنی کوتاه پس از کپی ارائه شود. هیچ کنترل ویرایش یا تخصیص مجدد در صفحه جزئیات وجود ندارد.
- حالت بدون واحد فرعی یا بارکد اضافه، یک Empty State کوتاه و خنثی دارد؛ این حالت خطا یا الزام تکمیل اطلاعات نیست.

### ۲۱.۶ بخش تنوع‌ها

- هر تنوع واقعی در ردیف/کارت مستقل نمایش داده شود؛ ترکیب ویژگی‌ها، شناسه تنوع، موجودی همان تنوع و رابطه قیمت آن در سلسله‌مراتب ثابت قرار گیرند.
- مقدار کل کالا، در صورت نمایش، در خلاصه جداگانه باقی بماند و با موجودی هر تنوع جمع یا اشتباه نشود.
- بارکد فقط در صورت پیکربندی نمایش داده شود؛ نبود بارکد خطا نیست.
- تنوع غیرفعال با برچسب و نشانه معنایی خنثی/هشدار از تنوع قابل فروش جدید متمایز باشد؛ سابقه آن قابل مشاهده باقی می‌ماند.
- اگر کالا هیچ تنوع واقعی ندارد، تب طبق رفتار مصوب حذف می‌شود؛ Empty Tab یا placeholder ایجاد نشود.

### ۲۱.۷ بخش گردش موجودی

- فیلترهای تاریخ شمسی شروع/پایان و انبار در ناحیه کنترل فیلتر با برچسب روشن قرار گیرند؛ مقدار پیش‌فرض تاریخ «همه تاریخ‌ها» و انبار «همه انبارها» است.
- هر ردیف گردش شامل نوع حرکت، تاریخ سند، مقدار علامت‌دار، انبار و مرجع سند در ترتیب بصری ثابت باشد. نوع حرکت با متن و آیکون مشخص شود؛ رنگ فقط نقش کمکی دارد.
- سند مرجع به‌صورت پیوند ثانویه قابل تشخیص باشد. شناسه سند و کدها LTR هستند.
- انتقال جفت‌شده در نمای همه انبارها با شناسه سند مشترک و نشانه ارتباط دیده شود. در فیلتر یک انبار، سوی مقابل فقط اطلاعات طرف مقابل است و نباید به مقدار انبار انتخابی منتسب شود.
- بارگذاری تدریجی 50 ردیف، نشانگر انتهای فهرست/ادامه بارگذاری و حفظ فیلتر/موقعیت از D-148 پیروی می‌کنند؛ عدد 50 به‌عنوان کنترل قابل تنظیم به کاربر نمایش داده نمی‌شود.

### ۲۱.۸ بخش اسناد مرتبط و تاریخچه

- دو گروه مستقل و دارای عنوان جدا نمایش داده شوند: «اسناد عملیاتی مرتبط» و «تاریخچه تغییر ویژگی‌های کالا». هیچ فهرست گردش موجودی در این بخش تکرار نمی‌شود.
- سند عملیاتی در ردیف خود نوع سند، شماره/شناسه، تاریخ، وضعیت مجاز و طرف مرتبط (در صورت مجازبودن) را نشان می‌دهد؛ انتخاب ردیف به جزئیات فقط‌خواندنی سند می‌رود.
- رویداد تغییر ویژگی در ردیف تاریخچه شامل فیلد تغییرکرده، قبل/بعد، زمان رویداد و عامل ثبت‌کننده در صورت دسترس‌بودن است.
- دسترسی محدود، سند ناموجود و نبود مجوز باید بدون افشای محتوای محافظت‌شده نمایش داده شوند؛ پیوند غیرقابل استفاده نباید شبیه اقدام فعال باشد.
- تاریخچه خالی و اسناد خالی دو Empty State مستقل دارند؛ هیچ ردیف نمونه یا تاریخ ساختگی نمایش داده نشود.

### ۲۱.۹ حالت‌های مشترک و پاسخ‌گویی

- بارگذاری اولیه از Skeleton سبک برای هویت/خلاصه/محتوا استفاده می‌کند؛ بارگذاری یک تب نباید قاب و تب‌های صفحه را از بین ببرد.
- خالی واقعی، بدون نتیجه فیلتر، آفلاین/قدیمی، خطای بارگذاری، خطای جزئی یک بخش، تلاش مجدد، محدودیت دسترسی و عدم مجوز ویرایش با متن و نشانه مستقل ارائه شوند.
- در شکست یک بخش، بخش‌های دیگر که با موفقیت بارگذاری شده‌اند حفظ و قابل استفاده می‌مانند. خطا نباید به صفر موجودی/قیمت یا فهرست خالی کاذب تبدیل شود.
- در عرض 320dp از حاشیه 12dp و در 360/400dp از 16dp استفاده شود. ردیف‌ها در صورت نیاز چندخطی می‌شوند؛ شناسه‌ها LTR و مقدارهای مالی/تعدادی همراه واحد باقی می‌مانند.
- در فونت بزرگ، ارتفاع ردیف و کارت افزایش می‌یابد؛ تب‌ها در صورت نیاز افقی پیمایش می‌شوند و عنوان‌ها تا حد امکان خوانا می‌مانند. هدف لمسی حداقل 48×48dp حفظ شود.
- Light/Dark/System از همان Skin و توکن‌های دقیق D-146 استفاده می‌کنند. Border و فاصله بر سایه مقدم‌اند؛ blur، گرادیان سنگین، سایه چندلایه یا حرکت تزئینی اضافه نشود.

### ۲۱.۱۰ مرز بازبینی مالک و QA

- بازبینی مالک روی قاب هویت/خلاصه/تب‌ها، تراکم ردیف انبار و گردش، تفکیک قیمت مرجع از بهای واقعی، گروه‌بندی واحد/بارکد، وضعیت تنوع غیرفعال و جدایی دو گروه تاریخچه متمرکز است.
- این بخش رفتار D-135 تا D-148، قواعد مالی/موجودی، یا موارد باز دامنه را تغییر نمی‌دهد. نمونه‌های تصویری قبلی صرفاً مبنای ترکیب‌اند و کنترل انتخاب وضعیت آن‌ها قابلیت محصول نیست.
- آزمون واقعی فونت/RTL، کنتراست همه حالت‌ها، اندازه 320/360/400dp، TalkBack، بزرگ‌نمایی متن و عملکرد دستگاه هنوز اجرا نشده و در مرحله QA دستگاه قرار دارد.
- وضعیت این پیش‌نویس Draft است تا بازبینی و تأیید بصری مالک ثبت شود؛ تأیید توکن‌های D-146 جایگزین این تأیید صفحه‌ای نیست.
