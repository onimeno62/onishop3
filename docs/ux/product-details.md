# UX: Product details

**Status:** Structural direction accepted; behavior and interaction specification approved; visual UI approved for the page shell and previewed states (2026-11-14); detailed section layouts and shared design tokens remain incomplete/provisional.  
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
- The preview does not complete detailed visual layouts for every section. The Inventory section composition is separately approved under D-136; full price-level presentation, units/barcodes, variant detail, movement history, and related-document lists still require their own section-level visual completion.
- The previewed loading/error treatment does not close all behavior states already specified in this document, including partial failure, empty data, stale cache, restricted access, and no edit permission. Their final visual treatment remains to be completed where not explicitly shown and reviewed.

### Screen-level completion status

| Area | Visual status | Remaining work |
|---|---|---|
| Shared page frame, identity, summary, and section navigation | Approved | Apply shared approved tokens when the Design System is finalized |
| Overview | Approved at composition level | Complete all content variants and responsive details |
| Inventory | Approved at composition level (2026-11-14, D-136) | Complete variant-specific row details, all exceptional states, and responsive refinements |
| Prices | Draft | Complete price-level hierarchy, reference-price distinction, and warnings |
| Units and barcodes | Approved at composition level (2026-11-14, D-138) | Complete empty, multiple/long identifier, variant-specific, exceptional-state, and responsive details |
| Variants | Approved at composition level (2026-11-14, D-139) | Complete exceptional states, independent-price detail, inactive/history presentation, and responsive refinements |
| Stock movements and related documents/history | Draft | Complete separate list layouts, source-document affordances, and empty states |
| Loading, offline, and error | Review | Complete skeleton, partial failure, stale-data, empty, and permission-specific visuals |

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
