# UX: Warehouse details

**Status:** Warehouse page structure, tab navigation, information hierarchy, inventory browsing, movement/document lists, location lifecycle and management interactions, internal-location transfer rules and form interactions, and store-level inventory architecture are approved. Receipt and inter-warehouse transfer product/domain lifecycles are approved in inventory-receipt-and-warehouse-transfer.md; their detailed screen composition and visual UI remain unapproved. Visual styling of warehouse details remains out of scope.  
**Platform:** Android-first, mobile-first, Persian RTL.  
**Scope:** Warehouse details screen, its tabs, location tree, inventory visibility, operation entry points, and the simplified inventory experience for a store without separate warehouses. Detailed receipt and inter-warehouse transfer proposals are maintained in inventory-receipt-and-warehouse-transfer.md. Other stock-document forms and visual styling are out of scope.

## 1. Approved UX decisions

The following warehouse-page decisions were explicitly approved:

- **Navigation:** independent tabs.
- **Storage locations:** hierarchical tree.
- **Operations:** prominent actions visible near the top of the page.
- **Location selection:** selecting a tree node displays that location's contents within the same Locations tab; it does not navigate to a separate page.
- **Location management entry point:** when detailed location management is enabled, users can create and edit locations directly from the Locations tab; they do not need to leave for warehouse settings for routine location management.
- **Internal location transfers:** moving stock between two locations in the same warehouse is recorded as a separate, traceable inventory document/workflow, not as a direct quantity edit. It must preserve the movement history and must not change the warehouse's total stock. The warehouse-level unallocated stock is also a valid source and destination: stock may move from unallocated stock to a physical location, or from a physical location back to unallocated stock.
- **Internal transfer document rules:** the source and destination may each be a physical location or warehouse-level unallocated stock, but they must be different. Transfers identify a specific stock-managed product or variant; services and non-stock items are excluded. Quantity must be positive and respect the product unit's permitted precision. The transfer quantity cannot exceed transferable stock at the source. Saving a draft does not affect stock; drafts may be edited or cancelled. Finalization atomically decreases source quantity and increases destination quantity, so no partial update or temporary double-counting is allowed. Finalized documents cannot be edited or deleted. A finalized transfer can be corrected only through a traceable reverse-transfer document linked to the original. The document must appear in the inventory movement history for the product and both locations. If saving/finalization fails, no partial stock change is allowed and entered data should be preserved where possible.
- **Location lifecycle and hierarchy:** a location containing stock or child locations cannot be deleted directly. Before deletion, its stock must be transferred out through inventory documents and its child locations must be moved or otherwise resolved. A deactivated location remains visible in historical records but cannot be selected for new transfers or other new stock operations. Moving a location under another parent is allowed, provided the move cannot create a hierarchy cycle (including moving a node under itself or one of its descendants) and historical movements/documents retain their original location references and meaning.

The following store-level inventory architecture principle was also approved:

- **A store does not have to configure a separate warehouse.** Every store starts with a system-managed primary stock-holding location/container, presented in the simple experience as **«موجودی فروشگاه»**. A small store can manage all stock there without creating a warehouse or defining shelves and bins.
- **Warehouse management and detailed physical locations are optional capabilities.** They can be enabled when the store's operation requires them. The simple experience must not force the user through warehouse setup or expose warehouse-management complexity unnecessarily.
- **The underlying stock/document model remains consistent.** Purchases, sales, returns, stocktakes, and other inventory operations use the same canonical documents and stock rules in both simple and multi-warehouse modes. The system-managed primary stock location is a valid inventory context, not an informal quantity field.
- **When separate warehouses are enabled**, the user can manage those warehouses and their optional location hierarchies. The system must preserve the same authoritative stock ledger and reconciliation rules.

These are product/UX behavior decisions, not visual styling specifications. Colors, typography, iconography, spacing, and component skin belong to the visual-design and implementation stage.

## 2. Page purpose and context

Warehouse details is the operational view of one separately managed warehouse. It must let the user understand the warehouse's current state, inspect its inventory and storage structure, and start the appropriate stock-document workflow without directly changing stock.

The page receives a warehouse identity as its required context. When opened from Product details > Inventory, it may also receive a product context; in that case, the warehouse view should retain that product context for the relevant return path and filtering behavior.

### 2.1 Store without separately managed warehouses

A small store may keep all goods within the store itself and have no separate warehouse. This is a supported first-class operating mode, not an incomplete setup.

- During setup, the system provides a system-managed primary stock context, presented to the user as **«موجودی فروشگاه»**.
- The user can receive, sell, return, and count stock using the standard inventory documents without first creating a warehouse.
- Creating a warehouse, defining a location tree, and assigning products to shelves/bins are optional.
- In this simple mode, do not require or expose the full warehouse-management page and its warehouse-specific tabs/tree. Provide a simplified store-inventory experience with the same core inventory operations.
- If the store later enables separate warehouse management, provide a clear migration/setup flow to add warehouses and, where needed, transfer or assign stock through auditable inventory documents. Do not silently relocate or rewrite historical stock movements.

The system-managed primary stock context must be treated as a real stock-holding context by domain logic, even though the UI does not ask the user to manage it as a warehouse.

## 3. Proposed page structure

### 3.1 Header and warehouse identity

- Back navigation.
- Page title: warehouse details.
- Overflow menu for secondary warehouse-level actions, subject to permissions and product capabilities.
- Warehouse name and internal code.
- Active/inactive status.
- Optional descriptive note/address if those fields are supported by the warehouse model.

The identity area must remain unambiguous when the user navigates between warehouses.

### 3.2 Summary area

Approved summary information:

- **Products with stock:** number of distinct products with positive stock in this warehouse.
- **Inventory lines:** number of stock-bearing product/variant records in this warehouse, if the domain model exposes this metric consistently.
- **Storage locations:** number of active physical location nodes, if configured.
- **Last stock activity:** date/time and movement type of the latest finalized movement, when available.

Do not show a single grand total of quantities across products with different units. Quantities such as pieces, kilograms, meters, and liters are not additive. Any aggregate quantity metric must be explicitly defined and unit-consistent. Per-product quantities must retain their own units.

A zero-stock product is not counted as a product with stock. Distinguish zero from missing or unavailable data.

### 3.3 Prominent operations

The following warehouse-context actions are proposed as visible primary actions near the top:

1. **Receive stock** — current warehouse preselected as destination.
2. **Transfer to another warehouse** — current warehouse preselected as source.
3. **Receive from another warehouse** — current warehouse preselected as destination.
4. **Stocktake** — current warehouse preselected as the counting warehouse.

These actions must launch the canonical document workflows defined in `product-inventory-entry-points.md`. They must not implement separate stock logic.

- Do not add a generic direct “decrease stock” action.
- Sales, returns, waste, and other outgoing movements must use their proper document workflows.
- Stock movement history is accessed through its tab, not represented as a stock-mutating action.
- If the warehouse is inactive, actions that create new stock activity must be unavailable with a clear explanation.
- If the user lacks permission, hide or disable the relevant action consistently with the app's permission model.

The number and arrangement of prominent actions must remain usable on narrow Android screens. The exact responsive presentation is a visual-design decision.

### 3.4 Tabs

The proposed tab set is:

1. **Overview**
2. **Inventory**
3. **Locations**
4. **Movements**
5. **Documents**

Tabs are independent content sections within the same warehouse details destination; selecting a tab must not open a new top-level destination.

Approved tab-navigation behavior:

- Keep the tab selector visible while scrolling the selected tab's content (sticky tab selector).
- Allow horizontal tab scrolling if all tabs do not fit.
- Keep horizontal tab navigation independent from vertical content scrolling.
- Preserve each tab's scroll position when switching tabs where practical.
- Opening a warehouse from a product's inventory context may activate Inventory and apply the originating product filter.
- Back navigation restores the prior screen and its relevant list/filter/scroll state.

## 4. Tab content

### 4.1 Overview

Purpose: provide a concise operational snapshot, not duplicate the full inventory list.

Approved content:
- Key warehouse metrics from section 3.2.
- Recent finalized stock activity.
- Low-stock products, based only on configured product thresholds and authoritative stock data.
- Empty-state guidance when no inventory or activity exists.
- A shortcut to the relevant tab when a summary item is selected.

Do not invent a low-stock threshold at warehouse level if the product/store rule does not define one.

### 4.2 Inventory

Show the stock-bearing products and variants in this warehouse.

Approved behavior:
- Search by product name, internal code, or barcode.
- Provide filters for all, in stock, low stock, and out of stock. The low-stock filter is available only when a minimum-stock threshold is configured for the relevant product; do not invent a threshold.
- Each row shows product identity, variant where relevant, quantity with its unit, and any meaningful stock warning.
- Do not merge variant-level quantities into an ambiguous product quantity. If a product-level aggregate is shown, label it clearly and provide the variant breakdown.
- A product may have stock in multiple locations; the inventory total for this warehouse must reconcile with the sum of its assigned-location quantities plus its unallocated warehouse-level quantity.
- Selecting a product opens Product details while retaining the warehouse as the return context.
- No inline quantity editing.

### 4.3 Locations — hierarchical tree

Display the warehouse's configurable, arbitrary-depth location hierarchy as a tree.

Approved selection behavior:
- Selecting a location node displays that location's contents within the same Locations tab. It must not navigate to a separate page or top-level destination.
- Keep the user within the Locations tab and preserve the warehouse context.
- Show the selected location's path (breadcrumb) so the user can understand where they are in the hierarchy and move back to an ancestor or the full tree without losing the warehouse context.
- Provide a clear way to return to the full tree view.
- The contents view shows stock-bearing products/variants assigned to the selected location, with each quantity and its unit. Do not combine unlike units.
- Selecting a product from the location contents opens Product details and retains both warehouse and location context for return navigation.

Approved location-management behavior:
- Provide create and edit entry points from the Locations tab, in the context of the selected warehouse and, when applicable, the selected parent location.
- Creating a child location from a selected node must preserve the parent relationship and arbitrary hierarchy depth.
- Editing a location must not silently change stock quantities or rewrite historical movements/documents.
- A location containing stock or child locations cannot be deleted directly. Stock must first be transferred out using traceable inventory documents, and child locations must be moved or otherwise resolved before deletion.
- A deactivated location remains available in historical views and document references but cannot be selected for new transfers or other new stock operations.
- Moving a location under another parent is permitted only if it does not create a hierarchy cycle; a node cannot be moved under itself or any of its descendants. The move changes the current hierarchy only and must not rewrite historical location references in movements/documents.
- Location-management controls are available only when the capability is enabled and the user has the required permission. In simple store mode, do not expose these controls by default.

Other proposed tree behavior:
- Expand and collapse each parent node independently.
- Support arbitrary hierarchy depth; do not assume fixed levels such as aisle/rack/shelf.
- Each node may show its name, location code if available, and a count of distinct products or stock lines. Do not sum heterogeneous quantities at parent nodes.
- Search should find a location by name/code and reveal its path in the tree.
- When search is active, matching nodes and the ancestor path needed to locate them remain visible.
- Empty locations remain discoverable if the product supports creating and managing locations.
- The warehouse-level **unallocated stock** must be shown as a separate, clearly labelled special entry. It is not a physical location and must not be represented as a normal child location. It may be selected as the source or destination of an internal transfer. The source and destination must differ; the transferred item must be a stock-managed product/variant; the quantity must be positive, respect unit precision, and not exceed available source stock. Draft creation has no stock effect. Finalization atomically decreases the source and increases the destination. A finalized transfer is immutable; correction requires a linked reverse-transfer document.
- Moving stock between locations within the same warehouse must use the approved separate, traceable internal-location transfer document/workflow. It must not change the warehouse total and must retain movement history. The unallocated warehouse-level stock may be selected as either the source or destination, enabling assignment to a physical location or return to unallocated stock.

The tree must not imply that every product has a precise location. Unallocated stock remains valid and visible.

### 4.4 Movements

Show finalized stock movements associated with this warehouse.

Approved row information:
- Date/time.
- Product and variant, if applicable.
- Movement type and direction.
- Quantity and unit.
- Related document reference, when available.
- For transfers, the other warehouse.

Approved filters:
- Inbound.
- Outbound.
- Transfer in.
- Transfer out.
- Internal location movement, if supported.
- Stocktake/correction.
- Returns, where represented by the domain's movement types.

Selecting a movement opens its source document in read-only mode, subject to permissions. A movement row is not directly editable; corrections must use the appropriate correction document.

### 4.5 Documents

Show documents related to this warehouse, including receipts, transfers, stocktakes, and other supported inventory documents.

Approved filters:
- Document type.
- Status (draft/finalized/cancelled, where applicable).
- Date range.
- Search by document number/reference.

Draft and finalized documents must be visually and semantically distinguishable. Opening a document follows the document's supported detail/edit permissions; historical finalized documents remain read-only.

## 5. Warehouse status and exceptional states

- **Active warehouse:** permitted operations are available according to user permissions.
- **Inactive warehouse:** historical inventory, movements, and documents remain viewable; new operations that create stock activity are restricted. Reactivation, if supported, follows an explicit confirmation flow.
- **Empty warehouse:** show a useful empty state and the permitted receive-stock action.
- **No location hierarchy configured:** show the inventory and unallocated stock; offer location setup only if the user has permission and the feature is supported.
- **Zero stock:** distinguish a genuine zero from missing or failed data.
- **No movement/documents:** show separate empty states for each tab.
- **Loading/partial failure/offline:** preserve the selected tab and available cached information; identify stale or unavailable sections rather than presenting them as zero.
- **Restricted permissions:** preserve read-only access where allowed and explain unavailable actions.
- **Document failure:** retain the originating warehouse context and preserve entered data in the canonical workflow where possible.

## 6. Navigation and workflow handoff

- Operations launched here pass the current warehouse as the correct source or destination context.
- Transfer direction must be explicit in the action label and document.
- Source and destination warehouses must differ.
- Available source stock is validated; Stage 1 prohibits negative stock.
- After successful finalization, return to this warehouse and refresh affected data.
- On cancellation, return without changing stock.
- On failure, do not present stock as changed; preserve the workflow data where possible.
- If the user opened this screen from a product, retain that product context for the return path.

All stock-changing operations must use the shared workflows and domain validations. The page itself never mutates stock.

## 7. Data integrity and calculation rules

- Stock values come from authoritative inventory/domain data; the UI does not calculate or independently edit stock.
- Warehouse totals must reconcile with location-level quantities plus unallocated warehouse-level quantities.
- Internal location transfers are recorded through a separate, traceable inventory document/workflow and do not change the warehouse total. Unallocated warehouse-level stock is a permitted source and destination. Source and destination must differ; only stock-managed products/variants are eligible; quantity must be positive, respect unit precision, and not exceed source availability. Drafts do not affect stock and can be edited or cancelled. Finalization atomically decreases source and increases destination. Finalized documents are immutable; correction requires a linked reverse transfer. Failed finalization must never leave a partial stock update.
- Product and variant identities remain distinct.
- Quantities always display with their own units.
- Do not aggregate unlike units into a single total.
- Historical finalized documents and their snapshots are not rewritten by current product or warehouse edits.
- The system-managed primary stock context used by a store without separate warehouses must follow the same authoritative movement/document ledger and reconciliation rules.

## 8. Acceptance criteria

- The page has independent Overview, Inventory, Locations, Movements, and Documents tabs when a separately managed warehouse exists.
- The Locations tab represents the configured arbitrary-depth hierarchy as a tree.
- Locations containing stock or child locations cannot be deleted directly; stock and children must be resolved first.
- Deactivated locations remain visible in historical records but are unavailable for new stock operations.
- Moving a location in the hierarchy cannot create a cycle and does not rewrite historical movement/document references.
- Selecting a location displays its assigned inventory within the same tab, with a visible hierarchy path and a way back to the full tree.
- Unallocated stock is visible but is not represented as a physical location.
- Primary warehouse operations are prominently accessible and carry the correct warehouse context.
- Transfer in/out direction is unambiguous.
- Every stock-changing action launches the shared canonical document workflow.
- Internal location transfers are separately documented and traceable, with no change to warehouse-level total stock; source and destination may include unallocated stock; quantity and source-availability validation apply; drafts do not affect stock; finalization is atomic; finalized documents are immutable and corrected through linked reverse transfers.
- No direct stock mutation is possible from this page.
- Product/variant quantities retain their units and are not misleadingly summed.
- Inventory reconciles across physical locations and unallocated stock.
- Selecting a product retains warehouse context for return navigation.
- Loading, empty, offline, partial failure, inactive, and permission states are distinguishable.
- Finalized movement rows and historical documents are read-only.
- A store without separately managed warehouses can complete core inventory operations using the system-managed «موجودی فروشگاه» context, without creating a warehouse or configuring physical locations.
- Enabling separate warehouse management does not bypass the canonical stock-document ledger or silently rewrite historical movements.


## 9.1 Approved UX: internal location transfer form

**Status:** Approved UX interaction specification.  
**Scope:** Internal stock transfer within one warehouse, between two distinct physical locations and/or the warehouse-level unallocated-stock bucket. This is not a transfer between separate warehouses.

### Form structure and context

The form is a canonical inventory-document workflow launched from the warehouse Locations context. It must use the same inventory ledger and domain validation as other stock documents; it must not mutate stock directly.

The form is organized into these logical stages:

1. Transfer context (warehouse, source, destination).
2. Product/variant lines.
3. Quantity and unit validation for each line.
4. Review of the complete transfer.
5. Save as draft or finalize.

The current warehouse is fixed as the document context. Source and destination are selected from that warehouse's active physical locations or its special **unallocated stock** bucket. Unallocated stock is a valid transfer endpoint but is not a physical location. Source and destination must be different.

When launched from an explicit location action, prefill that location on the corresponding side (source for a transfer-out action; destination for a transfer-in action). Do not infer a direction when the entry point does not express one; require the user to select both endpoints. The user may change prefilled endpoints if permitted.

### Product and variant lines

- A single transfer document may contain multiple product/variant lines.
- All lines in one document share the same source and destination. To transfer stock between different endpoint pairs, the user creates separate documents.
- Search products by name, internal code, or barcode.
- Only stock-managed products are eligible; services and non-stock items are excluded.
- If a product has variants, the user must select the exact stock-managed variant. Do not silently transfer an aggregate across variants.
- Each line displays the product/variant identity, available transferable quantity at the selected source, quantity to transfer, and the applicable unit.
- Each line can be removed while the document is still a draft.
- The document may include an optional note.

### Quantity validation and live feedback

- Transfer quantity must be positive and conform to the unit's configured precision.
- Quantity must not exceed the currently transferable source quantity for that product/variant.
- Show the source's available quantity with its unit before the user enters the transfer quantity.
- Revalidate availability when the source, product, variant, or quantity changes.
- If the entered quantity exceeds availability, block progression/finalization and show the current permitted quantity. Do not silently reduce the entered quantity.
- If source availability is zero, the line cannot be transferred; explain why and allow the user to change the source or remove the line.
- Revalidate all lines against authoritative current stock at finalization. A value displayed earlier in the form is informational and cannot guarantee that stock remains available.

### Review and document lifecycle

Before finalization, show a review summary containing the warehouse, source, destination, and every product/variant line with its quantity and unit. The review must make the common source/destination relationship clear.

- **Save draft:** stores the document without changing stock. Drafts can be reopened, edited, or cancelled.
- **Resume draft:** reloads its saved lines and endpoints, then refreshes current availability. A draft with newly insufficient source stock remains editable but cannot be finalized until corrected.
- **Finalize:** after explicit user confirmation and server/domain revalidation, atomically decreases stock at the source and increases stock at the destination for all lines. Either every line is applied or none is; partial finalization and temporary double-counting are prohibited.
- **After successful finalization:** show a success state and the finalized document reference; return to the originating warehouse context and refresh affected inventory/location/movement/document data.
- **Cancel form:** leave stock unchanged. If the draft has unsaved changes, use the app's standard unsaved-change protection.
- **Finalized document:** read-only and cannot be edited or deleted. Correction is made only by a linked reverse-transfer document.

### Error and exceptional states

- Missing source or destination: require selection before adding/finalizing lines.
- Same source and destination: block continuation and identify the conflicting endpoints.
- Inactive/deactivated location: unavailable for new source/destination selection; historical documents remain readable.
- Empty line list: prevent saving/finalizing an empty transfer.
- Zero or invalid quantity: identify the affected line and explain the valid quantity/precision requirement.
- Insufficient source stock: identify the affected line and display the latest available quantity; preserve the user's entered data.
- Stock changed after review or while a draft was open: block finalization, refresh availability, identify affected lines, and allow correction. Never finalize against stale availability.
- Save/finalization failure: do not apply any stock change; preserve entered data where possible and provide a recoverable retry path.
- Offline or partial data failure: do not present unavailable stock as zero and do not permit finalization without authoritative validation.

### Acceptance criteria

- One document supports multiple product/variant lines with one shared source and destination.
- Source and destination are selected from the current warehouse's active physical locations or unallocated stock.
- Unallocated stock is clearly distinguished from physical locations and is valid on either side.
- Same-endpoint transfers are rejected.
- Only stock-managed products/variants can be transferred; exact variant selection is mandatory when applicable.
- Every line shows its unit and current source availability.
- Positive quantity and configured unit precision are enforced.
- Source availability is checked during editing and authoritatively rechecked at finalization.
- Draft save/resume/cancel never changes stock.
- Finalization applies all lines atomically or applies none.
- A failed finalization never leaves partial stock changes and preserves entered data where possible.
- Successful finalization returns to the originating warehouse context and refreshes affected views.
- Finalized documents are immutable and correction uses a linked reverse-transfer document.


## 9.2 Approved UX: location lifecycle and hierarchy management

**Status:** Approved UX interaction specification.  
**Scope:** Creating, editing, moving, deactivating, reactivating, and deleting physical locations within a separately managed warehouse. This section defines the user-facing management behavior; it does not authorize direct stock changes or historical-record rewrites.

### Entry points and action availability

Location-management actions are available from the warehouse Locations tab when detailed location management is enabled and the user has the required permission.

- **Add location:** creates a root-level location unless a parent is explicitly selected.
- **Add child location:** creates a child under the currently selected location and preselects that parent.
- **Edit location:** edits the selected location's descriptive fields.
- **Move location:** changes the selected location's parent in the current hierarchy.
- **Deactivate / Reactivate:** changes whether the location can be used in new stock operations.
- **Delete:** available only when the location has no stock, no child locations, and no historical document or movement references.

Actions are scoped to the selected location. Hide actions that are not applicable; where a visible action is disabled, explain the reason. Respect capability and permission checks consistently. In simple store mode, do not expose detailed location-management controls by default.

### Create location

The create form supports:

- Required location name.
- Optional location code, if supported by the domain model.
- Optional parent location.
- Optional description/note, if supported.
- Initial status set to active.

When opened through **Add child location**, prefill the selected location as parent. When opened through **Add location** without a selected parent, create a root-level node unless the user explicitly chooses a parent.

On successful save, show the new node at the correct position in the tree and keep its parent expanded so the result is discoverable. Validate required name and code uniqueness where codes are supported. Do not treat unavailable validation data as proof that a value is unique.

### Edit location

Allow editing supported descriptive fields such as name, code, and description.

- The location's stable identity/ID must not change.
- Editing descriptive fields must not change stock, reassign inventory, or rewrite historical movements/documents.
- Validate duplicate or invalid codes and show the error beside the relevant field.
- Protect unsaved changes using the app's standard confirmation behavior.
- After save, refresh the tree and preserve the user's current warehouse and Locations-tab context; retain the selected node where possible.

### Move location to another parent

Moving a location changes the current hierarchy only. It is not a stock transfer and must not change any stock quantity or inventory movement.

Interaction:

1. Open **Move location** for the selected node.
2. Show its current full path.
3. Let the user choose a new eligible parent, including a root-level option.
4. Exclude the selected node itself and all its descendants from eligible destinations.
5. Show the proposed new path before confirmation.
6. Show the number of descendant location nodes and the number of stock-bearing product/variant lines in the subtree, when authoritative data is available.
7. Require explicit confirmation before applying the move.
8. On success, refresh the tree, reveal the moved subtree at its new location, and preserve selection/context where practical.

Validation rules:

- A node cannot be moved under itself.
- A node cannot be moved under any descendant.
- A move that creates any hierarchy cycle is rejected.
- Inactive or otherwise ineligible destination parents cannot be selected for a new hierarchy move.
- If the destination becomes invalid before save, reject the move and explain why.
- The move must preserve all descendant relationships within the moved subtree.
- Existing stock assignments remain attached to the same stable location identities.
- Historical movements and documents retain their original location references and meaning; changing the current tree path must not rewrite historical snapshots or references.

### Deactivate and reactivate

Deactivation prevents a location from being selected for new transfers or other new stock operations. The location remains visible in the current hierarchy and in historical document/movement views, with its inactive status clearly indicated.

**Safety rule — approved:** a location cannot be deactivated while it contains transferable stock or has active child locations.

Before deactivation, the system checks authoritative stock and child-location state:

- If stock remains at the location, block deactivation and direct the user to transfer it out using the approved traceable inventory-document workflow.
- If active child locations remain, block deactivation until those children are moved or otherwise resolved.
- If the location is clear of stock and active children, show a confirmation that explains the effect on future operations and historical visibility.
- If stock/child data is unavailable or stale, do not treat it as zero/none; block the action until validation can be completed.

Reactivation is an explicit action. Confirm the change and explain that the location becomes eligible for new operations again, subject to permissions and other domain constraints. Reactivation does not alter stock or historical records.

### Delete location

Physical deletion is intentionally restrictive to protect stock and document references.

| Location state | Expected behavior |
|---|---|
| Contains stock | Block deletion; transfer stock out through traceable inventory documents first. |
| Has child locations | Block deletion; move or resolve child locations first. |
| Has historical document or movement references | Hard deletion is forbidden; offer deactivation instead. |
| Empty, no children, and no historical references | Deletion may be offered with explicit confirmation. |
| Inactive but has historical references | Preserve the location and its historical references; do not hard-delete it. |

Before deletion, revalidate stock, children, and historical references. If any condition has changed or cannot be authoritatively verified, block deletion and explain the reason. Deletion must never cascade into child locations, inventory, or historical documents.

### Error, empty, and exceptional states

- **Missing name:** block creation/save and identify the required field.
- **Duplicate/invalid code:** block save and show a field-level explanation.
- **Invalid parent destination:** explain whether the destination is self, a descendant, inactive, or otherwise ineligible.
- **Stock remains:** block deactivation/deletion and provide the approved transfer-out route.
- **Active children remain:** block deactivation/deletion and require the hierarchy to be resolved.
- **Historical references exist:** block hard deletion and explain that deactivation preserves history.
- **No eligible destination:** explain why the move cannot proceed; do not offer invalid nodes.
- **Save failure:** retain entered data where possible and allow a recoverable retry.
- **Offline/partial data failure:** do not present unavailable stock, child, or history checks as empty/zero; block safety-critical changes until authoritative validation is possible.
- **Insufficient permission or disabled capability:** do not expose an executable action; provide a clear explanation where the action is shown as unavailable.

### Acceptance criteria

- Users with the required capability and permission can create root and child locations from the Locations tab.
- Creating a child from a selected node preserves that parent relationship at arbitrary hierarchy depth.
- Users can edit supported descriptive fields without changing location identity, stock, or historical records.
- Users can move a location and its entire subtree to an eligible parent, including root, without changing stock.
- Self/descendant moves and any cycle-producing move are rejected.
- The move preview shows current and proposed paths and, where authoritative data is available, subtree and stock-line counts.
- Historical document and movement references remain unchanged after hierarchy moves.
- A location with stock or active children cannot be deactivated.
- A location with stock or child locations cannot be deleted.
- A location with historical references cannot be hard-deleted; deactivation preserves it for history.
- Only a verified empty location with no children and no historical references may be deleted, after explicit confirmation.
- Deactivated locations remain visible for historical review but cannot be selected for new stock operations.
- Reactivation is explicit and does not change stock or history.
- Safety-critical actions are blocked when required state cannot be authoritatively verified.
- All actions respect capability and permission rules.

## 10. Open UX decisions

Dispositions for all four items are recorded in the [UX-06 open-items register](stage1-ux06-open-items-register.md); the two interaction-design items are drafted as §10.1/§10.2 below (Draft, pending owner review):

- Exact filters and row density for Inventory, Movements, and Documents, including any advanced filtering beyond the approved core filters. → **Drafted in §10.1 (B-2)**; no advanced filter beyond the approved core set is proposed.
- Precise metric definitions where the data model offers multiple valid interpretations. → **Engineering/data-contract dependency (register D-11)**; the candidate definitions stay as §3.2 records them.
- Overflow-menu actions and their confirmation rules. → **Closed by D-150 (C-6): no warehouse-level overflow in Stage 1.**
- Exact interaction details for the approved internal-location transfer form (field order, confirmation copy, and presentation of validation errors). → **Drafted in §10.2 (B-2)** on top of the approved §9.1 specification.

## 10.1 List presentation for Inventory, Movements, Documents and the Locations tree — approved (D-150)

**Status:** Approved under D-150 for structural presentation and behavior. It composes only approved §4 behaviors and D-146 shared patterns; no advanced filter beyond the approved core set is introduced. Visual UI remains Draft.

### Inventory tab (§4.2)

- Row (two-line density, default): line 1 = product name (max 2 lines at 320 dp) + internal code (single line, LTR-isolated, ellipsis); line 2 = variant chip when applicable, quantity with its own unit (tabular numerals), and the approved stock-warning badge (low = warning color + label, out = danger color + label; never color alone).
- Filters render in a bottom sheet with the approved core set only: all / in stock / low stock (only when a threshold is configured) / out of stock, plus the existing search (name, code, barcode). Active filters appear as removable chips under the app bar; clearing a chip never clears the search term or warehouse context.
- Selecting a row opens Product details and retains the warehouse return context (§4.2, unchanged). No inline quantity editing is shown.

### Locations tab — tree presentation (§4.3)

- Each tree row is a full-width ≥48 dp target: expand/collapse chevron (RTL-mirrored), location name, optional location code, and a count chip of distinct stock lines; heterogeneous quantities are never summed at parent nodes.
- Search reveals matching nodes with their ancestor path auto-expanded; the matched node shows its breadcrumb path, and a persistent «بازگشت به درخت کامل» affordance returns to the full tree without leaving the tab.
- Selecting a node shows its contents in the same tab with the breadcrumb path (approved §4.3, unchanged); the warehouse-level **unallocated stock** renders as a visually distinct special entry (labeled, bordered, not a normal child node) and remains selectable as a transfer endpoint.

### Movements tab (§4.4)

- Row (two-line): line 1 = Jalali date/time + movement-type icon and label + direction; line 2 = product/variant, quantity with unit, related document reference, and the other warehouse for transfers.
- Filters = the approved core set (inbound, outbound, transfer in/out, internal location movement where supported, stocktake/correction, returns) in the same bottom-sheet + active-chips pattern; date range uses the shared Jalali picker.
- Selecting a movement opens its source document read-only per §4.4; rows are never editable inline.

### Documents tab (§4.5)

- Row (two-line): line 1 = document-type icon + label + document number/reference (LTR-isolated); line 2 = Jalali date + status chip (draft / finalized / cancelled) using semantic colors with text, never color alone; draft and finalized remain visually and semantically distinct per §4.5.
- Filters = the approved core set: document type, status, date range, search by number/reference.
- Opening a document follows the document's own detail/edit permissions; finalized documents stay read-only.

**Acceptance criteria (§10.1):** every tab keeps its approved core filter set with no invented advanced filters; rows never aggregate unlike units; all rows are ≥48 dp targets; chips and tree rows preserve the tab's scroll/context on return; 320/360/400 dp and font-scaling behavior verified per the shared QA checklist (D-7) before any visual QA claim.

## 10.2 Internal-location transfer form — presentation details on the approved §9.1 workflow — Draft (2026-11-27)

**Status:** Draft produced under Issue #16 Phase 1 (register B-2). §9.1 semantics, validation, atomicity and lifecycle are approved and unchanged; this section specifies only field order, confirmation copy, and error presentation. Nothing here is approved until the owner reviews it.

### Field order (top to bottom)

1. Source select (active physical locations of the current warehouse + the unallocated-stock special entry).
2. Destination select (same list; the source entry is excluded from the destination list, and vice versa, so a same-endpoint draft cannot be built).
3. Product/variant lines: search by name/code/barcode → line rows showing identity, available transferable quantity at the selected source (with unit), quantity input with unit, remove affordance (draft only).
4. Optional note field.
5. Review screen: warehouse, source, destination, and every line with quantity and unit, with the common source→destination relationship stated once above the lines.
6. Actions: «ذخیره پیش‌نویس» and «نهایی‌سازی» — separated from destructive actions; «انصراف» uses the standard unsaved-change protection.

### Confirmation copy (finalization)

- Title: «نهایی‌سازی انتقال داخلی»
- Body: «موجودی مبدأ و مقصد همین حالا تغییر می‌کند و این سند پس از نهایی‌سازی قابل ویرایش یا حذف نیست. اصلاح فقط با سند انتقال معکوس مرتبط ممکن است.»
- Buttons: «نهایی‌سازی» (primary) / «بازگشت» (safe secondary); no nested confirmation layers per the Design System dialog pattern.

### Validation-error presentation

- Missing source or destination: the empty select is highlighted and the continuation affordance is disabled with the reason stated inline; both endpoints must exist before lines can be added.
- Zero availability at the source: the line shows «موجودی قابل انتقال در این مبدأ صفر است» with actions to change the source or remove the line.
- Insufficient quantity: the line-level error shows «مقدار واردشده بیش از موجودی قابل انتقال است؛ موجودی فعلی: X [واحد]» — the latest authoritative quantity is displayed, the entered value is preserved, and the user corrects it manually; the value is never silently reduced.
- Quantity/precision violation: field-level error naming the permitted precision for that unit.
- Same-endpoint conflict (defensive): both conflicting endpoints are named and the invalid select is highlighted.
- Stock changed after review or while a draft is open: finalization is blocked, availability refreshes, affected lines are flagged with the reason, and the user corrects before retrying — never finalize against stale availability.
- Save/finalization failure: no stock change, entered data preserved, recoverable retry path shown (§9.1, unchanged).

**Acceptance criteria (§10.2):** the form's stage order matches §9.1's logical stages; every error state of §9.1 has a concrete presentation with preserved input; confirmation copy states immutability and the reverse-transfer correction route; 320/360/400 dp keeps line identity, quantities and units unclipped; all targets ≥48 dp; RTL rendering verified per the shared QA checklist (D-7).

## 11. Out of scope

- Visual design tokens, colors, typography, icons, spacing, and pixel-level layout.
- Detailed receive, transfer, stocktake, adjustment, and internal-location movement forms.
- Costing/accounting calculations.
- Implementation code.


## Owner disposition — D-150 (2026-11-29)

B-2 / §§10.1–10.2 is approved for the specified list/tree presentation, approved-core filters, row density, and internal-location transfer-form field order/copy/error presentation. No warehouse-level overflow menu is included in Stage 1 (C-6). The summary-metric data contract remains open under D-11; receipt/transfer lifecycle and ledger dependencies remain governed by their existing gates. Visual UI remains Draft.


## 12. D-146 visual application — Approved under D-151 for §§12.1–12.3 (2026-11-29)

**Scope:** Inventory list, locations tree, and internal-location transfer form only. The warehouse overview metric layout remains visually unfinalized until D-11 defines the data contract. No warehouse-level overflow menu is added.

### 12.1 Inventory list
- Use the standard app bar and warehouse identity context; tabs retain the approved order from §3.4.
- Search occupies the first content row; approved core filters use the shared filter control and removable active-filter chips. Do not add advanced filters.
- Inventory rows use Surface/SurfaceSecondary separation, product identity first, then unit and authoritative available quantity. Status is icon + label, never color alone. Row density follows §10.1; no horizontal scrolling for core identity/quantity.
- Empty, loading, stale/offline and error states use the shared list patterns. A missing quantity is not zero.

### 12.2 Locations tree
- Tree rows use a consistent 16dp indentation step per hierarchy level, with explicit expand/collapse affordances and ≥48dp row targets. Location name and active/inactive state remain readable at 320dp.
- Current selection uses PrimaryContainer plus a non-color selection marker. Child rows are visually grouped without nested card shadows. Search and empty results follow §10.1; do not imply a location is a separate warehouse.

### 12.3 Internal-location transfer form
- Preserve §10.2 field order. Source and destination selectors are full-width fields; source→destination relationship is repeated once in the review header, not on every line.
- Product lines use a compact two-line layout: product identity and available quantity on the first line; quantity/unit and remove affordance on the second. Validation is inline and uses Danger + explicit Persian text.
- The review screen groups warehouse, source, destination and line quantities on a Surface card. Finalization uses the shared confirmation dialog; destructive-looking emphasis is reserved for the irreversible final action.
- Do not use a floating action button or warehouse-level overflow menu.

**Status:** Visual application Draft for the three rows above. D-11 still blocks the overview metrics; D-7 device/accessibility verification remains.
