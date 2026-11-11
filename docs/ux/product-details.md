# UX: Product details

**Status:** Initial overview direction accepted; detailed behavior and visual specification remain in progress.  
**Platform:** Android-first, mobile-first, Persian RTL.

This document defines the product-details screen only. It does not specify the full warehouse operations module.

## 1. Purpose

The product-details screen is the read-oriented place to inspect one product's identity, current commercial information, inventory summary, and related detail sections. Editing and operational actions are available through explicit entry points; the page must not imply that stock can be edited directly.

## 2. Accepted overview direction

The user accepted the overall direction of a mobile product-details overview with the following hierarchy:

1. **Page header:** back navigation, page title, and overflow menu.
2. **Product identity:** optional product image, product name, internal code, category, and active/archive status.
3. **At-a-glance summary:** concise stock and pricing/status information, presented as separate summary items rather than a dense block.
4. **Section navigation:** access to the product's overview and related information areas.
5. **Overview content:** primary product information and a compact inventory summary, followed by relevant warnings/status.

This is an accepted structural direction, not a final pixel specification. Exact card count, order, dimensions, sticky behavior, and visual styling remain subject to the later interaction and visual-design stages.

## 3. Candidate section navigation

The following sections are the current design proposal for organizing product information:

- Overview
- Inventory
- Prices
- Units and barcodes
- Variants
- Stock movements
- Related documents/history

The section names, grouping, horizontal scrolling behavior, and whether every section is shown as a tab or opened through another navigation pattern are not yet approved.

## 4. Domain constraints that the screen must respect

These are existing approved product rules and must remain consistent in this screen:

- Product stock is derived from valid stock movements/documents; it is never directly edited on the product form or details screen.
- Stock is tracked independently per warehouse.
- Exact storage location is optional; quantities without a specific location remain at the warehouse's general/unallocated level.
- Product variants, when enabled, have independent identities and stock.
- Stage 1 does not permit negative stock.
- A product's optional purchase reference price is informational only and is not actual inventory cost.
- If inventory value is displayed, it must use the approved costing method and authoritative inventory/accounting data; the UI must not calculate it independently.
- The optional minimum sales price is a warning threshold, not a replacement for the selected sales price.
- Archived products remain viewable/searchable but cannot be selected for new sales.
- The product image is optional and must not be treated as required information.

## 5. Entry points to other operations

The overview may expose shortcuts to relevant inventory actions. At this stage, these are only entry points. Their forms, document lifecycle, validation, and detailed flows belong to the later warehouse-operations UX phase and are not defined here.

No shortcut may bypass the document-based inventory rules or directly mutate stock.

## 6. Open design work

### Structural wireframe
- Confirm the exact summary information shown above the section navigation.
- Confirm the overview information grouping and reading order.
- Determine how section navigation behaves on narrow screens.
- Define how product image absence and long product names/codes are handled.

### Behavior and interactions
- Define edit and overflow-menu actions.
- Define navigation and state preservation between product sections.
- Define tap behavior for stock, price, warning, and status summaries.
- Define empty, unavailable, offline, loading, and error states.
- Define permissions and read-only behavior for archived products.

### Visual design
- Establish final spacing, card density, typography, colors, icons, and responsive behavior.
- Validate the design on small Android screens and with Persian RTL text.

## 7. Explicitly not specified here

- Full warehouse receipt, issue, transfer, counting, and adjustment flows.
- Warehouse document list and document-detail screens.
- Final pricing or costing calculations.
- Exact visual tokens or pixel measurements.
- Implementation architecture or code.

These topics must be handled in their own design scope and must reuse the approved product/domain rules.
