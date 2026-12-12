# Stage 1 UX-06 Screen Compositions — Completion Package

**Status:** Screen-level package produced under the UX-06 delegated reconciliation task. Every composition below is derived strictly from the approved owning specifications cited in each section. Nothing in this package reopens, reinterprets, or changes any approved decision (D-001 through D-149), approved composition, or approved behavior. On 2026-11-25 the owner-delegated UX-06 review outcomes were applied to the original 22 screen surfaces (see §16 review matrix). The owner then explicitly approved the structural wireframes and behavior/state mappings for all 25 surfaces covered by §§2–12 and §17. Three purchase-order surfaces were added in §17 from the approved owning specification. No new product, financial, legal, accounting, or security policy is created here. Per-screen **visual application is reviewed page by page**. On 2026-11-25 the owner approved the visual direction of the sales-invoice list (§2.6), while its row-action trigger remains open; the owner also approved the visual specifications in §§2.7–2.8 and §§18.1–18.11. The approval is limited to those visual specifications; Android rendering/accessibility QA and all explicitly open domain decisions remain outstanding. On 2026-11-26 the owner additionally approved all 32 Class B visual drafts in the eligibility manifest and Product List §12 under D-149. Sales Invoice List's existing row-action presentation trigger remains open; no new action or gesture is introduced and the row is not marked visually complete. No row may claim Implementation-ready without its own evidence and approval.
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.
**Wireframe level:** Text/component-based structural wireframes per `docs/ux/design-workflow.md`.
**Visual level:** Application of the approved shared D-146 tokens in `docs/ux/design-system-stage1.md`; no second skin, no theme selector.
**Companion register:** Per-screen, per-dimension statuses are recorded in `docs/ux/ui-screen-inventory.md` §7; per-surface review dispositions are recorded in §16 of this package.

## 1. How to read this package

1. Each section covers one screen family whose owning artifact explicitly records a missing screen-level composition, behavior-to-screen mapping, or visual application (as listed in the screen inventory §2 and the completion backlog §3.2 UX-06).
2. "Approved sources" are the binding rules. This package only adds structural composition, state mapping, and visual application on top of them.
3. Open items cited by the owning sources are restated, never resolved here. Unresolved financial, legal, accounting, security, and engineering dependencies stay explicit.
4. Shared state patterns (`loading, empty, offline/stale, error, success, disabled/permission, duplicate-submission, unsaved-changes`) follow the design-system §6 patterns and the inventory §6.3 cross-cutting list; they are referenced as "DS-6 states" instead of being restated per screen.
5. Shared visual application rules are stated once in §15 and referenced as "VS-rules" per section.

---

## 2. Sales invoice — list, draft editor, details

**Approved sources:** `sales-and-purchase-invoices.md` §§1–9 (§9 ten decisions are the approved workflow baseline); product design §9; D-142/D-143 list patterns; D-144 summary-bar pattern; D-147 loading pattern.
**New content:** list composition, editor composition, detail composition, state mapping, visual application. **Status:** structure, behavior and visual specification owner-approved on 2026-11-25 for §§2.7–2.8; the §2.6 quick-action trigger remains open.

### 2.1 Structural wireframe — sales invoice list

- App bar: title «فاکتورهای فروش»; trailing: search toggle, filter toggle; FAB «فاکتور جدید» (creates a direct draft per §9.2).
- Summary strip (single line): filtered count + sum of finalized invoice amounts in the current filter, derived from domain data only (§6: no UI-improvised sums).
- Filter/sort panel (bottom sheet): Jalali date range (presets per design §18: today/yesterday/week/month/year/custom); **two separate status groups** (invoices spec §6): document-status chips (draft, finalized, cancelled/voided, corrected) and payment-status chips (unpaid, partially paid, settled); overdue is shown only where its calculation and authoritative source are supported and is never inserted into either group to fill it; customer filter; sort by date/amount/customer.
- List rows as cards, grouped by Jalali day with sticky day headers:
  - Line 1: invoice number (LTR-isolated) + document-status chip (icon + label, DS-6).
  - Line 2: customer name; linked-order badge when order-linked (§9.1: one source order per invoice).
  - Line 3 (trailing): total amount, tabular numerals, configured Toman/Rial unit.
  - Line 4: payment-status chip distinct from document status (§6), e.g. «پرداخت نشده / جزئی / تسویه‌شده».
- Incremental loading at 50 rows (D-147 pattern), load-more row.
- Empty states: first-use (illustration + «فاکتور فروش جدید» CTA), after-filter (message + «پاک‌کردن فیلترها»), loading skeleton, error with retry, offline/stale banner (DS-6).
- Row tap → detail (§2.4). Row quick actions: «ثبت دریافت» opens the approved receipt dialog with this invoice preselected; «ثبت مرجوعی» opens the sales-return entry; finalized rows expose «اصلاح» which routes to the linked-correction entry (never edit/delete, §9.5).

### 2.2 Structural wireframe — draft editor (direct create and order-derived)

Single scrollable column (stage-free), grouped cards:

1. **Header card:** document-type badge (sales); draft reference (system draft identifier, distinct from the finalized invoice number; the final invoice number is allocated only at finalization and, per D-029/D-125, is never reused after cancellation); customer selector — required before finalization (§3); Jalali document date (default today; editable per §9.7 within open policy bounds — exact backdating bounds stay open); linked-order selector (optional; single source order per §9.1) showing ordered/invoiced/remaining per eligible line; internal note.
2. **Lines card:** product search by name, internal code, or barcode (persian-ui normalization); per-line expandable row: product/variant selector (exact variant required), unit selector, quantity (configured precision, D-104), unit price (three-level model; customer default applied; manual edit allowed per design §9), line discount (amount or percent), line total (read-only, domain-derived); stock-managed vs non-stock badge (§3); duplicate selection focuses the existing line (merge rule, §3); archived products blocked for new lines (§7); for order-derived lines, ordered / previously invoiced / remaining columns shown where reliable (§3).
3. **Totals card:** subtotal after line discounts; invoice-level discount control (enabled only when approved financial rules allow it, §9.8); tax/fees row rendered only when the store has enabled the approved optional general tax setting (design §9 calculation order and design §20 settings: on/off, name, rate); by default the setting is off and the row is absent. No statutory tax field, legal rate, VAT rule, or compliance claim is built or inferred (invoices §9.6); rounding row (per D-014 order); final payable amount with explicit currency unit (persian-ui money rules).
4. **Draft state bar:** autosave indicator («ذخیره خودکار …») per design §9 and ledger lifecycle §8.

Bottom fixed action bar above bottom navigation: secondary «ذخیره پیش‌نویس» + primary «نهایی‌سازی» (disabled until validation passes). Nothing auto-finalizes (Enter/exit never finalizes — checkout-bar §6 rule applied to invoice context).

### 2.3 Structural wireframe — invoice details (finalized)

- Header card: reference, status chips (document status and payment status separate, §6), customer/supplier, Jalali document date, linked order link, note.
- Lines: read-only snapshots — exact name, code, variant, unit, quantity, unit price, discount, line total (§9.10); «قیمت به‌روزرسانی شد» never rewrites history.
- Totals card (same order as editor).
- Linked records card: payments (with allocation summary), fulfillments (sales) or receipts (purchase), linked returns/corrections — each row navigates to the source document.
- Actions: «ثبت دریافت/پرداخت» (payment workflow entry), «ثبت مرجوعی» (return entry), «اصلاح» → linked-correction entry with explanatory text that finalized invoices are immutable (§9.5). No edit/delete controls.

### 2.4 Behavior and states

- Draft: autosaved; no stock, account, or report effect (§4); multiple concurrent drafts allowed with one default draft per design §9.
- Finalization validation (§4, §7): empty draft blocked; missing party blocked (anonymous only where a channel explicitly allows it); archived-product additions blocked; order-linked quantity caps enforced (§9.4 — over-invoicing blocked); discount bounds per financial-domain rules (open, §9.8); quantity precision validated (D-104).
- Finalization: atomic; idempotent on repeated submission; failure preserves the draft with field-level errors naming the correction needed (§4).
- Price-changed-after-draft: show stored draft price + explicit «به‌روزرسانی قیمت» action; never silently change amounts (§7).
- Order changed/cancelled: revalidate source quantities/status before finalize (§7).
- Offline: drafts persist locally; finalization requires authoritative local validation; no fake success (§7).
- Cancelled/corrected presentation: status badge «ابطال‌شده/اصلاح‌شده» + reason + history link; reports exclude cancelled documents (design §18).

### 2.5 Visual application

VS-rules (§15). Specifics: finalize button Primary #596B45 (light) / #B8C99F (dark); destructive confirmations use Danger #B33F3F / #E58B83 with icon + label; status chips semantic palette with icon+label, never color alone; amounts in tabular numerals, LTR-isolated; Jalali dates with Persian month names; 16 dp gutters, 12–16 dp card radius, 48 dp targets; Vazirmatn hierarchy.

### 2.6 Visual UI — sales invoice list (Draft v1; first representative RTL screen)

**Review scope and owner disposition (2026-11-25):** The owner responded «خوبه ادامه بده» to the proposed visual direction. This is recorded as approval of the sales-invoice list visual direction and its representative RTL treatment under the already-approved D-146 system. It does not approve the invoice editor/details, other screens, or shared tokens again. The exact presentation trigger for row quick actions remains open, so the list's visual package is not yet marked fully complete in the Screen Inventory.

#### Light theme

- **Screen shell:** app background `#F3F0E8`; compact app bar on `#FFFEFA`; title «فاکتورهای فروش» aligned to the RTL start (right), 20–22 sp Vazirmatn semibold, `#343B30`. Search and filter icon actions sit on the opposite side, each with a 48×48 dp target and visible focus/pressed state. No decorative logo block or oversized header.
- **Search expansion:** when activated, reveal a full-width search field directly below the app bar; surface `#FFFEFA`, border `#DDD9CC`, control radius 10–12 dp, 14–16 sp text. Keep the search affordance and entered query directionally correct for Persian and Latin invoice references.
- **Summary strip:** one compact, full-width surface using `#EAE5D8`, 12 dp radius, no prominent shadow. Place filtered invoice count and finalized-invoice total in one horizontal row with clear labels; the amount uses tabular numerals and the configured currency unit. Do not visually imply that drafts or payments are included in the finalized total.
- **Date group headers:** sticky, low-emphasis bands using the page background or secondary surface; Jalali date in Persian month naming, 12–13 sp semibold `#686B60`. Do not render each date as a separate raised card.
- **Invoice row card:** surface `#FFFEFA`, 1 dp border `#DDD9CC`, 12–16 dp radius, level-0 or restrained level-1 elevation only, 12 dp internal spacing. Preserve a three-tier hierarchy:
  1. Top row: invoice reference on the RTL start, directionally isolated as LTR; document-status chip on the opposite side.
  2. Middle row: customer name in 14–16 sp semibold; optional linked-order marker is secondary and compact.
  3. Bottom row: total amount in 16–18 sp semibold/tabular numerals with explicit Toman/Rial unit; payment-status chip is separate from document status.
- **Status chips:** use semantic success/warning/danger/info/neutral tokens as applicable, with a small icon and explicit Persian label. Never use olive/gold as a substitute for document/payment meaning. Document status and payment status must remain visibly distinct.
- **Primary action:** «فاکتور جدید» uses the approved primary olive `#596B45`, 48 dp minimum target and 10–12 dp control radius. Keep its position clear of the persistent bottom navigation and the final list item.
- **Bottom navigation:** persistent surface `#FFFEFA`, thin top divider `#DDD9CC`; five approved destinations with icon and visible label. «فروش» is selected using primary olive and a restrained `#E5EBDD` selected container; do not add or reorder destinations.
- **Filter sheet:** surface `#FFFEFA`, rounded upper corners within the approved sheet token; use separate section headings for «وضعیت سند» and «وضعیت پرداخت». Selected chips use `#E5EBDD` with primary text; unselected chips use neutral surface/border. Date/customer/sort controls use the same field and selection components as the shared system.
- **Empty first-use:** a single neutral invoice/document icon in a small `#E5EBDD` container, short Persian explanation, and one «فاکتور جدید» primary action. Avoid decorative illustration, gradients or invented sample data.
- **Loading/error/offline:** skeleton rows use neutral surface/border tones and must not resemble zero-value invoices; retry uses a text/secondary action; offline/stale uses an info banner with explicit text and only appears when freshness is actually relevant.

#### Dark theme and responsive behavior

- Map the same hierarchy to D-146 dark tokens: background `#141A15`, cards/sheets `#1D261E`, secondary surfaces `#263127`, primary text `#F4F1E8`, secondary text `#B4B6A8`, borders `#3B493A`, primary action `#B8C99F`, selected container `#34432D`. Semantic status colors remain the approved dark values; no status is recolored to match the brand.
- System mode follows the operating-system appearance without changing layout or business meaning.
- At 320 dp, use the approved 12 dp constrained gutter; at 360/400 dp use 16 dp. Let customer names and linked-order labels wrap; do not truncate invoice reference, amount, currency, or status labels. If the amount is long, wrap the currency unit beneath/alongside it rather than shrinking below the approved type hierarchy.
- At larger font scales, cards grow vertically and date/action rows reflow; no fixed-height text containers. Keep all interactive targets at least 48×48 dp and maintain RTL focus order.
- No blur, glass effect, stacked shadows, continuous animation, decorative gradient, extra palette, or per-screen hardcoded color is introduced.

#### Approved direction and remaining open item

- Owner-approved on 2026-11-25: the visual hierarchy and application of D-146 tokens, including RTL navigation, typography, palette/light-dark treatment, digit presentation and directional icon placement. This completes the representative visual-direction review; it does not replace later Android font/rendering and accessibility verification.
- The exact presentation trigger for the three row quick actions («ثبت دریافت»، «ثبت مرجوعی»، «اصلاح») is not fully specified in the structural package. No swipe gesture or new action menu is assumed; placement/trigger remains open and must be resolved before this screen is marked visually complete.
- Vazirmatn packaging/licensing and Android shaping remain implementation verification items.

**Open items carried (not resolved here):** statutory fields/numbering/tax-VAT for the Iranian market (§9.6); finalized-correction document taxonomy (§9.5); date bounds/backdating policy (§9.7); discount limits/calculation order/tax interaction/rounding authority (§9.8); allocation edge cases (§9.9).

---

## 2.7 Visual UI — sales invoice draft editor (Owner-approved 2026-11-25)

**Review scope:** Screen-specific visual application of the approved §2.2 wireframe and §2.4 behavior. This section does not change invoice rules, add payment controls, resolve statutory/tax fields, or approve the invoice list/details screens. Apply the shared D-146 tokens and §13 VS-rules; no new palette or component family is introduced.

### Light theme

- **Screen shell and app bar:** app background #F3F0E8; compact surface app bar #FFFEFA; title «فاکتور فروش جدید» at RTL start, 20–22 sp semibold, #343B30. A back affordance is placed at the RTL end and mirrors correctly; do not add an unapproved close/discard shortcut. The screen remains one continuous scrollable form, not a multi-step wizard.
- **Header card:** one surface card (#FFFEFA, 1 dp #DDD9CC border, 12–16 dp radius, 12–16 dp internal spacing). Keep the sales document-type badge quiet and secondary. Show the draft reference as an LTR-isolated identifier with a neutral «پیش‌نویس» label; never style it like the final invoice number. Arrange customer selector first and visually prominent because it is required before finalization; show the Jalali date as a separate field. The optional linked-order selector and internal note follow in the same card, with a compact linked-order summary only after a source order is selected. Do not invent a due-date field, statutory number, tax identifier, or extra header metadata.
- **Customer and date controls:** use the shared 48–56 dp field treatment, label above value, clear focus/error border, and field-level helper/error text. Customer selection uses the approved searchable selector pattern. Jalali date uses Persian month naming and the configured digit preference. The allowed backdating range is not visually encoded as a policy because its bounds remain open.
- **Linked-order state:** when no order is selected, show a neutral optional-field affordance. When selected, show its reference and a compact, clearly labeled per-line ordered / previously invoiced / remaining summary where reliable. Do not show reserved quantity or imply that selecting an order reserves stock. If the source becomes unavailable/changed, use the approved stale/error feedback and preserve the draft values.
- **Lines card:** section heading «اقلام فاکتور» (16–18 sp semibold). Place product search at the top with a search icon and helper text for نام، کد داخلی یا بارکد. Search surface uses #FFFEFA, border #DDD9CC, 10–12 dp radius. Each selected product is a bordered, expandable line panel; collapsed state prioritizes product/variant name, stock/non-stock semantic badge, quantity × unit price summary, and line total. Expanded state exposes exact variant, unit, quantity, unit price and line discount controls in a vertical order suitable for narrow phones. Do not compress these into a dense spreadsheet row.
- **Line editing:** numeric fields use tabular numerals and the configured Persian/Latin digit mode; identifiers/barcodes remain LTR-isolated. Quantity and unit are visually paired. Unit price is editable and displays the selected price source only where the approved product pricing model supplies it; manual override must remain explicit. Line discount is labeled as amount or percent according to the user's selected input mode. Line total is read-only and visually differentiated as a calculated result, not an editable field. Duplicate product selection returns focus to the existing line rather than adding a second indistinguishable row. Archived products are not offered as selectable results.
- **Order-derived line state:** for an order-linked invoice, show ordered, previously invoiced and remaining quantities as compact supporting values on the relevant line; do not imply any reservation. A line that would exceed the allowed remaining quantity must show an inline validation state and block finalization; preserve the entered quantity for correction.
- **Totals card:** use a neutral secondary surface #EAE5D8 for the subtotal/discount/tax/rounding breakdown, with labels right-aligned and values in a consistent left-to-right numeric run. Keep the final payable amount in a distinct but restrained primary-container emphasis; use primary text and tabular numerals, with the configured currency unit explicit. Follow the approved calculation order: line discounts → subtotal → invoice-level discount → optional configured general tax row → rounding → final amount. The tax/fees row is absent when that optional setting is off; never show a placeholder statutory VAT row. Invoice-level discount control remains available only where the approved financial rules permit it; this visual draft does not decide unresolved discount limits or allocation rules.
- **Draft state bar:** show autosave state in a compact, low-emphasis row within the scrollable content (e.g. «ذخیره خودکار شد» / «در حال ذخیره…»). Use a small status icon and text; do not use a large success banner or let autosave feedback compete with the totals.
- **Fixed action bar:** persistent surface #FFFEFA above the five-slot bottom navigation, separated by a 1 dp top border. Secondary «ذخیره پیش‌نویس» uses an outlined/tonal treatment; primary «نهایی‌سازی» uses #596B45 with white text and 48 dp minimum height. Keep both controls visible without obscuring the last form field. Finalization is disabled until validation passes; never auto-finalize on back, exit, keyboard submit or save. On a validation failure, scroll to the first invalid field and retain all entered data.
- **Keyboard and focus:** when the numeric keyboard opens, the active field and its error/helper text remain visible; the fixed action bar moves/adjusts above the keyboard or is temporarily reduced according to the shared scaffold behavior, never overlapping the focused field. Focus traversal follows RTL reading order. Do not add a custom calculator or an unapproved keypad.

### Dark theme and responsive behavior

- Use the exact D-146 dark tokens: background #141A15; card/app-bar/action-bar surface #1D261E; grouped/secondary surface #263127; primary text #F4F1E8; secondary text #B4B6A8; border #3B493A; primary action #B8C99F; selected/total emphasis container #34432D. Semantic success/warning/danger/info colors retain their approved dark values and always pair with an icon and label.
- System mode follows OS appearance without changing field order, behavior, or business meaning.
- At 320 dp use 12 dp page gutters; at 360/400 dp use 16 dp. All cards remain single-column. Do not introduce a two-column financial form or horizontal scrolling for line fields.
- At large font scale, fields and line panels grow vertically; labels wrap; amounts and currency units may wrap as a unit but must not clip or be reduced below the shared type hierarchy. The fixed action bar may stack its two actions vertically only when required to preserve 48 dp targets and readable labels.
- Support empty line list with a clear «افزودن کالا» search affordance; loading search results with skeleton rows; no-result state with a concise message; search failure with retry; offline/stale source data with an explicit info state. Never present unavailable stock or order data as zero.
- Keep touch targets at least 48×48 dp, preserve visible focus/pressed/disabled states, and keep the scroll position and entered data when an inline validation or recoverable save/finalization error occurs.
- No blur/glass, gradient, stacked shadows, decorative animation, extra accent colors, fixed-height text fields, or screen-specific hardcoded colors.

### Open items preserved (not resolved by this visual draft)

- Invoice statutory fields, numbering/legal requirements, tax/VAT capability and correction-document taxonomy remain governed by sales-and-purchase-invoices.md §9; this draft does not add them.
- Exact invoice-date backdating bounds remain open; only the already-approved Jalali date control is styled.
- Invoice-level discount limits, calculation/rounding authority and tax interaction remain open in the owning domain specification. The visual hierarchy does not establish new enablement rules or calculations.
- Payment edge cases remain with payment-dialogs.md §9; no payment method, payment amount, due-date or installment editor is added to this draft invoice editor.
- The list's row quick-action trigger in §2.6 remains a separate open item and is not inherited by this editor.

**Owner approval (2026-11-25):** the editor's visual hierarchy, line-card density, totals emphasis, and fixed action-bar treatment are approved for Light/Dark/System. Android rendering, font shaping, keyboard behavior and accessibility remain verification tasks; open financial/legal policy remains unchanged.

---

## 2.8 Visual UI — finalized sales invoice details (Owner-approved 2026-11-25)

**Review scope:** Visual application of the approved §2.3 read-only details composition and §2.4 behavior. Finalized invoice data is immutable; this page must not resemble an editable form.

- **Header:** use the same app-bar and card language as §2.6, title «جزئیات فاکتور فروش». The first card groups invoice reference (LTR-isolated), Jalali date, customer and two independent status chips: document status and payment status. A linked-order reference is secondary. Cancelled/corrected state shows the approved reason and history link; do not use an active-success treatment for a cancelled document.
- **Read-only lines:** each line is a compact card with product/variant name, code, unit, quantity, unit price, discount and line total as immutable historical snapshots. Use tabular numerals for all quantities/amounts and isolate SKU/barcode. Do not display inline edit icons, editable fields, swipe-to-edit, or a price-refresh action on finalized values.
- **Totals:** use the same restrained summary hierarchy as §2.7, preserving the approved calculation order and recorded values. Keep any configured tax/rounding rows only where they exist on the source invoice; never add a placeholder statutory row or recalculate from current settings.
- **Linked records:** separate sections for payment allocations, sales fulfillment records, returns and linked corrections. Each row identifies its document type, reference, date and relevant amount/quantity, then opens the canonical source. Do not merge payment, delivery and return records into one generic activity list.
- **Actions:** «ثبت دریافت» opens the approved payment workflow; «ثبت مرجوعی» opens the linked return workflow; «اصلاح» opens the controlled linked-correction entry with a concise immutability explanation. Keep these as distinct secondary/tertiary actions, not an edit toolbar. The exact list-row quick-action trigger remains an independent open item in §2.6.
- **Themes/responsive:** D-146 Light/Dark/System tokens; on narrow screens the linked-record sections stack vertically and retain document references/status labels. All action targets remain at least 48×48 dp. Loading/error/offline states never make immutable values appear editable; missing linked records are shown as an empty section, not an error.

**Owner approval (2026-11-25):** this read-only details visual specification is approved. No edit/delete affordance or new correction-document taxonomy is introduced; Android rendering and accessibility verification remain outstanding.

---
## 3. Purchase invoice — list, draft editor, details

**Approved sources:** `sales-and-purchase-invoices.md` §§1–9 (shared structure); product design §17; orders §3 (receipt/invoice separation).
**New content:** purchase-side composition applying the shared §2 structure with the approved differences. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.1 on 2026-11-25.

Differences from §2:

- Entry points: purchase area, linked purchase order (eligible outstanding lines prefilled), supplier account (§2).
- List: title «فاکتورهای خرید»; rows show supplier; receipt-coverage badge (received/remaining) when linked receipts exist; same status separation (document vs payment).
- Editor header: supplier (required before finalization), Jalali document date, linked purchase order (optional), supplier invoice reference field for paper-invoice matching (design §17), destination warehouse display (read-only context; stock enters only via receipt documents, §5).
- Lines: may show supplier cost details (§3); landed-cost/transport allocation is not embedded as invoice total fields — it stays in the approved purchase-cost workflow (D-015/D-105: recorded on the supplier invoice, as a separate linked cost record, or for costing only), is never double-counted across documents, and a later cost change adjusts through the approved allocation flow instead of silently rewriting earlier postings; when a cost change differs from the previous cost, the approved three-price suggestion flow (design §17) is offered from the editor as a post-finalize suggestion entry — the editor itself does not recompute prices silently (SKILL non-negotiable 8).
- Details: linked receipts list with ordered/received/invoiced/outstanding shown as distinct measures (orders §3.3); «ثبت رسید» entry opens the inventory receipt flow with this purchase preselected (§2.2 of the receipt spec); supplier payment entry opens the approved supplier-payment dialog.
- Purchase return entry per the approved supplier-return workflow (§8 of returns spec).

**Open items carried:** same §9 clarifications as §2; receipt-side financial postings remain owned by the purchase/accounting workflow (receipt spec §2.1).

---

## 4. Sales order — list, create/edit, details

**Approved sources:** `purchase-and-sales-orders.md` §§2, 4–8 (§8 seven decisions approved); fulfillment spec §2–§9; D-142 list patterns.
**New content:** list/create/details compositions and route mapping. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.2 on 2026-11-25.

### 4.1 List

- Title «سفارش‌های فروش»; status filter chips may display the lifecycle labels listed in §4.3 only as **provisional labels from a proposed status set**. They are not an approved status taxonomy; do not treat the labels or transitions as owner-approved until separately approved.
- Rows: order reference, customer, Jalali creation date, fulfillment progress (fulfilled/total line quantity), outstanding-quantity badge; no financial totals implied (order is not a financial document, §6).
- Entry points per §4.1: sales module, customer details, product details/list add-to-draft-order.
- Tap → details; FAB «سفارش جدید».

### 4.2 Create/edit (draft)

- Header card: customer (optional only where anonymous orders are explicitly supported, §4.2 — Stage 1 keeps it required by default and the anonymous option stays out unless separately approved); order reference and creation timestamp (system); requested fulfillment/delivery date (optional); delivery method/address/contact (where supported); notes/internal memo.
- Lines card: product + exact variant; ordered quantity/unit; price selection with snapshot semantics (§2.4); allowed discount; current available quantity shown as informational, time-sensitive value with a stale-data warning — confirmation does not reserve stock (§8.1); ordered/fulfilled/cancelled/outstanding distinguished — Stage 1 displays and calculates no reserved quantity and has no reservation state anywhere in the order UI (orders §8.1; D-070's optional reservation is not in Stage 1 scope); only informational availability is shown.
- Actions: «تأیید سفارش» (confirm; explicit; draft→confirmed), «ذخیره پیش‌نویس».

### 4.3 Details and lifecycle

- Quantities matrix per line: ordered / fulfilled / invoiced / cancelled / outstanding — never conflated (§7).
- Linked documents card: fulfillment documents, linked invoices, amendments — each navigates to source.
- Actions: «ارسال/تحویل» → fulfillment form (§5 of this package); «ثبت فاکتور» → invoice editor with eligible outstanding lines prefilled (§9.3 of invoice spec: before/during/after fulfillment allowed); «اصلاحیه» → controlled amendment with required reason and preserved history (§8.4; cannot reduce ordered quantity below received/fulfilled); «لغو» → whole-order cancel only before any fulfillment (§8.5), otherwise only outstanding balance with explicit confirmation.
- Archived products: visible on the order; blocked for new additions (§5).

**Open items carried:** reservation remains unapproved (§8.1); anonymous customer orders not confirmed for Stage 1 (§4.2); deposits/advances ride the payment workflow (§8.7) — exact deposit UI scope stays with the payment domain.

---

## 5. Sales fulfillment — form and history

**Approved sources:** `sales-fulfillment-and-delivery.md` §§1–9 (§9 seven decisions approved); orders §4.
**New content:** fulfillment form composition, history presentation, route mapping. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.3 on 2026-11-25.

### 5.1 Form (create from order/invoice)

- Header card: fulfillment reference + system timestamp (read-only); linked sales order (required for order-based fulfillment, §9.1); linked sales invoice (optional per timing policy); customer snapshot (read-only; anonymous only if source sale was anonymous); handover method (in-store pickup / delivery); delivery address/contact (when delivery); stock-source context selector — exactly one source per document (§9.3); recipient name and note (optional, §9.5); no signature/photo/POD fields in Stage 1 (§9.5); no backdating (§9.6).
- Lines card (from source order/sale, stock-managed lines only): per-line expandable row showing ordered/sold quantity, previously fulfilled, cancelled, outstanding, current available (informational), and this-fulfillment quantity input (positive, unit precision D-104); exact variant+unit required; source location explicit when detailed locations are enabled (§3.2); non-stock lines excluded from movements.
- Review step: source document, customer, all lines with quantities and source, expected stock decrease.
- Bottom bar: «ذخیره پیش‌نویس» / «نهایی‌سازی و تحویل» (explicit only).

### 5.2 Behavior and states

- Validation per §4: positive quantities and precision; cumulative cap against outstanding; availability revalidated at finalization (stale display is informational); insufficient stock → reduce/remove/leave outstanding, never negative (§7); inactive source location blocked; source order cancelled → no new fulfillment; archived products not newly addable.
- Finalization: atomic across all lines; idempotent; failure posts nothing and preserves input (§4).
- POS boundary (§6/§9.4): checkout records whether goods are handed over immediately (coordinated invoice+stock issue) or delivered later (pending fulfillment created); a sale can never decrease stock twice.

### 5.3 History / partial-fulfillment presentation

- Order details lists linked fulfillment documents (reference, Jalali timestamp, quantities handed over, source); each opens a read-only fulfillment detail with line quantities and its stock source.
- Partially fulfilled order shows cumulative fulfilled vs outstanding per line; remaining quantity actions route to cancel-outstanding (approved order flow) — never a negative fulfillment (§5).
- Corrections route to the approved linked return/correction workflow (§9.7); the original document and movement are never edited.

**Open items carried:** none newly invented; carrier/GPS/POD remain out of scope (§10).

---

## 6. Customer sales return — create, review, result

**Approved sources:** `purchase-and-sales-returns.md` §§2, 4–8 (§8 six decisions approved).
**New content:** create/review/result compositions. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.4 on 2026-11-25.

### 6.1 Entry points

- Finalized sales invoice/details: «ثبت مرجوعی مشتری» (§4.1).
- Customer account transaction history: opens the original sale first, then the return (§4.1). No standalone return (§8.1).

### 6.2 Create form

- Header card: original invoice + customer (read-only; anonymous preserved as anonymous), system return date/time (read-only, §8.6), return reason (required) + optional note, receiving stock context (and optional inspection location).
- Lines card: only eligible sold stock-managed lines; per line: sold quantity, previously returned, remaining returnable, and this-return quantity; exact variant+unit preserved (§2.4); **physical received quantity entered separately** from disposition quantities (§4.2).
- Disposition selector per line (approved three dispositions, §8.3): «قابل فروش» (saleable → available stock), «آسیب‌دیده/غیرقابل فروش» (damaged → distinct pending-disposition state), «در انتظار بازرسی» (pending inspection → not available for sale/reservation). Helper text states that nothing is silently classified saleable (§4.2).
- Per-line validation: saleable + damaged + pending = physical received quantity (§4.3).

### 6.3 Review and result

- Review step: original invoice, customer, lines with quantities and dispositions, stock destination, expected saleable/non-saleable effects (§4.3).
- Finalization: atomic; revalidates returnable caps and original document state; only saleable quantity enters available stock (§4.3); idempotent; failure posts none and preserves input.
- Valuation: returned-goods cost follows the approved historical-cost rules (D-003 — the original invoice line's recorded cost basis; allocated line discount per D-004); the return never reprices historical costs or rewrites the original invoice.
- Result/detail screen: return reference, dispositions per line, source links (original invoice, customer), immutable finalized view; corrections route to the linked-correction model (§2.10).
- Financial boundary CTA: after finalization, a clearly separated «ثبت تسویه مالی» entry opens the approved payment/refund workflow — the return itself never refunds, reverses a payment, or alters the customer balance (§8.4, §5).

**Open items carried:** where Stage 1 cannot support a distinct pending/damaged balance, finalization for those dispositions is blocked rather than silently adding to available stock (§4.2 — presented as a bounded dependency for domain implementation).

---

## 7. Supplier return — create, review, result

**Approved sources:** `purchase-and-sales-returns.md` §§2–3, 5–8.
**New content:** create/review/result compositions mirroring §6 with approved differences. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.5 on 2026-11-25.

- Entry: finalized purchase details «مرجوعی به تأمین‌کننده»; purchase line history (§3.1).
- Header: original purchase reference + supplier (read-only), system date/time, reason (required) + note, source stock context from which goods leave (§3.2).
- Lines: only eligible physically received lines; original received / previously returned / remaining returnable / this-return quantities (§3.2); exact variant; per-line source location when detailed locations are enabled.
- Validation: returnable caps; current availability at the selected context/location — goods that were sold, transferred, or are otherwise no longer available block the affected quantity until recovered through a valid workflow (§3.3; Stage 1 has no reservation state, so no reserved-quantity case exists); no negative stock.
- Review: supplier, original purchase, lines, stock source, expected stock decrease.
- Finalization: atomically decreases stock and updates purchase returned/remaining (§3.3); immutable; corrections linked.
- Financial boundary CTA: separate «ثبت تسویه/اعتبار تأمین‌کننده» entry; no automatic supplier payment or cash-refund assumption (§3.3, §5, §8.4).

---

## 8. Category / tag / attribute / variant management surfaces

**Approved sources:** `product-categories-variants-warehouses.md` §§1–7 (rules approved; compositions not previously approved); product design §10 (two-level UI, chips, on-the-spot values); D-104/D-014 not relevant here.
**New content:** management-screen compositions and state mapping. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.6 on 2026-11-25.

### 8.1 Category management

- Entry: product list filter «مدیریت دسته‌ها»; product form category selector «مدیریت دسته‌ها»; settings «مدیریت دسته‌ها» (design §20.4).
- Composition: two-level list (group / subgroup) per design §10; expand/collapse; long lists scroll with sticky group headers.
- Row actions: rename, move (keeps subtree intact, §1), deactivate, add subgroup. Create: name field; parent selection limited to two levels in the UI (§1: tree is unrestricted in data; UI shows two levels in Stage 1).
- Safety states: moving a category never changes its identity (§1); moving a product between categories changes only the main category — tags/prices/barcodes/units/stock/history untouched (§1); applying a new category triggers the attribute-compatibility check with an explicit confirmation listing affected attributes (§1, §3); deletion blocked when products or subcategories depend on it, with a dependency list (§1). Default «دسته‌بندی‌نشده» exists and is never deletable (§1).

### 8.2 Tag management

- Flat list; create/edit/deactivate (§2). Inactive tags: not selectable for new products; existing associations and history preserved (§2). A tag attached to products shows «غیرفعال‌سازی» as the default action; hard delete requires resolving product associations first (§2) — presented as a guarded destructive action with the dependency count.

### 8.3 Category attributes

- Per-category attribute list showing inherited (from parent, §3) and own attributes, marked «ارث‌رسیده».
- Add/edit: type (text/number/select/date, §3), required/optional toggle, active toggle. Select-type attributes manage options as chips with on-the-spot value creation (design §10).
- Inheritance: subcategories may add attributes and may hide an inherited one (§3). Deactivation preserves existing data; type change or deletion that would corrupt recorded data is blocked with a dependency explanation (§3).
- Product form consumption: attribute fields render as chips (single/multi per definition) under the selected category (design §10).

### 8.4 Sellable variants (product-level)

- Product form/details: «تنوع» enable toggle (optional per product, §4).
- Setup: define variant attributes (e.g., color/size) for the product; combinations are created manually — no automatic full generation (§4).
- Variant list rows: identity, own barcode (optional, §4), stock (independently tracked, §4), price mode chip («قیمت مشترک» default / «قیمت مستقل»), status.
- Variant pricing: independent prices follow the same three-level structure; parent price changes never rewrite an independent variant price (§4).
- Deactivation stops selection in new sales; document history preserved (§4). Deletion/type-change of an attribute that has combinations/barcodes/stock/history first shows an impact screen and requires dependency resolution; deactivation is the safe default (§4).
- Sales-side selection: the exact variant selector in invoice/POS lines (§2/§11 of this package) — detailed scan-flow UX for variants remains the source's open item (§7).

### 8.5 States and acceptance mapping

- DS-6 states apply to every list/form here (empty category tree, empty tags, loading, error).
- Acceptance mapping: each bullet above traces to the source §; the six §7 open items (incompatible-attribute migration policy, attribute-value validation limits, deletion-with-history policy, variant selection/scanning in sales, location-based inventory reporting/reservation/picking, internal-location transfer history rules) remain open product/domain decisions and are not designed around.

---

## 9. People list and person create/edit form

**Approved sources:** `person-account.md` §2.1–2.2 (approved product requirements), product design §14–15; `person-account-ledger-and-reconciliation.md` §§2–4 (ledger rules closed).
**New content:** mobile list wireframe, form wireframe, field-level validation/state mapping. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.7 on 2026-11-25.

### 9.1 People list

- App bar: title «اشخاص»; search (name, phone — Arabic letters normalized to Persian per persian-ui); FAB «شخص جدید».
- Filter tabs (scrollable): همه، مشتری‌ها، تأمین‌کننده‌ها، بدهکاران، بستانکاران (§2.1).
- Summary line: total receivable from customers / total payable to suppliers (§2.1), domain-derived only.
- Rows: name; role chips; balance with direction (debit red / credit green — approved product rule, design §14; colors from D-146 Danger/Success with icon+label, never color alone); last transaction Jalali date; archived badge when archived.
- Sort control: name / balance / last transaction (§2.1).
- Row shortcuts: تماس، ثبت پرداخت (opens the approved receipt/payment dialog with this person preselected), ارسال یادآوری بدهی (design §14 approved shortcut; reminder mechanics follow approved scope — configurable reminders remain an open proposal §5.3 of the source).
- Empty/loading/error/offline states (DS-6). Archived persons remain findable via status filter; history accessible (source §9).

### 9.2 Person create/edit form

- Single scroll form grouped: identity (name required; role selector customer/supplier/both — chips), contact (multiple phones, add-row; address; note), commercial (default sale price — one of three; credit limit — money input with thousands separator per persian-ui), opening balance (amount + direction debtor/creditor; shown with a one-time notice: recorded like an initial entry, not editable afterwards — §2.2), company (company/store name, national id — optional, §2.2), status (active/archived; archive only via details when history exists).
- «از دفترچه تلفن» button (Android): requests contacts permission at tap (persian-ui/security D-030 scope); denial leaves manual entry fully usable; selected contact(s) fill name+phones; multi-select batch import supported; duplicate phone shows a warning (§2.2). Not present on Windows/web; file import replaces it there (§2.2).
- Field validation: name required; phones stored ASCII (persian-ui); credit limit and opening balance integer-Rial with exact Toman/Rial boundary conversion (persian-ui); all other fields optional.
- Save: success → person account page; validation errors inline with focus jump (DS-6); duplicate phone warning is non-blocking (source: warning, not prohibition).
- Archived person: form opens read-only with «فعال‌سازی» action where permitted; financial history never editable from profile (§4.7).

**Open items carried:** contact linking/sync and configurable reminders remain proposals (source §5) — not designed as Stage 1 commitments.

---

## 10. POS connected quick-sale flow — screen mapping

**Approved sources:** product design §9 (sales screen), §12 (product list add-to-invoice), §13 (home entry); D-142/D-143 (product list structure/behavior), D-144 (active-invoice summary bar); `collapsible-checkout-bar.md` §1–§9 (approved pattern); `payment-dialogs.md` shared patterns (§2–§8) with §9 open cases; `sales-fulfillment-and-delivery.md` §6/§9.4 (POS immediate-handover); `barcode-and-receipt-device-states-stage1.md` §§1–3 (scan states).
**New content:** the connected screen-to-screen sequence and its integrated state map. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.8 on 2026-11-25. No new payment rule, metric, or feature is introduced.

### 10.1 Connected sequence

1. **Entry:** bottom navigation «فروش» (or Home «فروش جدید» / product-list add) → product list in sale mode. The approved Product List composition applies unchanged; add-to-invoice uses the cart icon labeled «به فاکتور» (persian-ui); scan path per barcode states spec.
2. **Active cart:** D-144 fixed invoice-summary bar above bottom navigation shows item count + authoritative draft total; tap opens the active draft; hidden when no active draft; multiple drafts with one default (design §9; scanned items go to the default draft).
3. **Checkout screen (collapsible-checkout-bar pattern):** three regions — cart/lines area (max space), collapsible payment summary (collapsed by default), fixed bottom action bar with final amount + «ثبت نهایی فروش» above bottom navigation.
4. **Payment:** «افزودن روش پرداخت» lists enabled methods only (cash, card terminal, card-to-card, cheque, credit, installments — availability follows approved module rules; SKILL non-negotiable 9); selecting a method opens only that method's form; each recorded payment is an editable/deletable row; multiple same-type components allowed (checkout-bar §3).
5. **Discount:** independent discount control in the summary (not a payment method, §4); live totals from the authoritative calculation source; no hidden rounding.
6. **Handover choice (approved §9.4):** explicit control «تحویل فوری» / «تحویل بعدی» records whether goods leave now — immediate handover coordinates invoice finalization + stock issue in one atomic action; later delivery creates a pending fulfillment; double deduction is impossible.
7. **Finalization:** explicit button only; validation sequence: customer required for credit/installment (design §9), credit-limit warning (design §9), payment-vs-total balance check, D-110 overpayment choice (account credit vs separate overpayment — checkout-bar §5) shown only when an excess exists, then atomic commit.
8. **Result:** success screen with reference; entries: «چاپ رسید» (peripherals flow), «نمایش فاکتور» (invoice details), allocation summary for multi-obligation receipts.

### 10.2 Integrated states

- Keyboard: fixed bar never overlaps fields/keyboard (§6); layout adapts to visible space.
- Scan: hardware scanner/Enter never submits or finalizes (§7).
- Customer change with credit/installments attached: warning + explicit resolution (§7).
- Offline/error: input preserved, retry, no duplicate finalization (§7).
- Draft integrity: opening/closing the payment panel never resets the cart or scroll position (§2).

**Open items carried:** payment-dialogs §9 named cases — partial cheque collection, supplier advance/independent-overpayment naming and accounting mapping, insufficient-cashbox-balance for cash payment — remain open and are surfaced where applicable, never presented as approved.

---

## 11. Inventory receipt — screen composition

**Approved sources:** `inventory-receipt-and-warehouse-transfer.md` §2, §5.1 (six approved rules), §5.2 (recommended compact flow); entry points doc §2–§6.
**New content:** the screen-level structural wireframe for the approved staged flow. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.9 on 2026-11-25.

### 11.1 Wireframe (staged, compact mobile flow per §5.2)

- **Step 1 — context card:** destination warehouse or «موجودی فروشگاه» (prefilled from entry point; change is explicit and revalidates lines, §5.2); purchase selector (optional): shows supplier, purchase reference, Jalali purchase date, remaining receivable quantities as read-only context (§5.2.1). Without a purchase reference, the reason selector appears with supported domain reasons only — ordinary entry requires a purchase reference; the only no-reference path is the authorized guided opening-inventory flow (§5.1.5); backdating disabled (§5.1.6).
- **Step 2 — lines card:** product search scoped to outstanding purchase lines when linked (§5.2.2); per-line compact expandable card: collapsed shows product/variant, this-delivery quantity, validation status; expanded shows ordered / previously received / remaining / destination location / note (§5.2). Quantity input is empty/neutral with a clear unit — never prefilled with the remaining quantity (§5.2.3). Over-receipt above remaining is blocked (§5.1.3). Exact variant required; services/non-stock excluded (§2.4). Duplicate addition focuses the existing line. Lines removable in draft only.
- **Step 3 — placement (when locations enabled):** per-line active-location selector owned by the destination warehouse; without it, stock records to the warehouse-level unallocated bucket (§2.4).
- **Step 4 — review:** destination, purchase reference/reason, all lines with quantities/units, cumulative received after this receipt, remaining after this receipt, variance vs purchase expectations; explicit note that finalization posts stock (§2.5).
- **Bottom bar:** «ذخیره پیش‌نویس» (no stock effect) / «نهایی‌سازی رسید».

### 11.2 Behavior and states

- §2.6 list applies verbatim: missing/inactive destination, missing/unsupported reason, ineligible purchase reference (state shown, never assumed), service/non-stock blocked, missing variant, zero/negative/precision errors, duplicate lines, invalid location, purchase-quantity mismatch (partial allowed, over-receipt blocked), mid-session reference/stock change (refresh + revalidate), offline/partial-data failure (preserve draft; no finalize on incomplete checks), save/finalize failure (no partial stock, input retained), unsaved-changes confirmation.
- Success: reference + status screen, return to origin, refresh stock/movements/purchase received quantities/document lists (§5.2).
- Draft resume: refresh reference status, destination eligibility, purchase quantities (§2.5).

### 11.3 Visual application

VS-rules (§15); staged context uses section headers with semantic icons; line validation uses Danger/Warning tokens with icon+label; quantities tabular numerals; Jalali dates.

**Open items carried:** supported reason codes/audit metadata for opening-inventory setup (§5.5.2); partial-receipt-as-separate-documents vs quantities-against-purchase remains a product/domain decision (§2.1).

---

## 12. Inter-warehouse transfer — dispatch, destination receipt, discrepancy screens

**Approved sources:** `inventory-receipt-and-warehouse-transfer.md` §3, §5.3 (ten recommended ledger/discrepancy behaviors), §5.4 (form interaction detail); statuses §3.5 (labels/layout explicitly unapproved — presented as proposals).
**New content:** the three screen compositions for the approved two-step lifecycle. **Status:** structure/behavior approved 2026-11-25; visual specification approved in §18.10 on 2026-11-25.

### 12.1 Create/dispatch form

- Context card: source and destination warehouses selected first (must differ, §3.6); launched from a warehouse preselects that endpoint, never infers the other (§3.3); from product details both are required.
- Lines card: product search scoped to source availability (§5.4); per line: product/exact variant, available quantity at source, quantity to transfer + unit, one source location (or unallocated source bucket when supported) — a second source location for the same product requires a separate line (§5.4); optional destination location (omitted → destination unallocated, §3.3); line note.
- Revalidation on any change to source/product/variant/location/quantity; entered quantity never silently reduced (§3.3).
- Review card: totals by product/unit (never heterogeneous grand total, §5.4), source→destination, availability, warnings.
- Dispatch confirmation dialog: explicit; states that source available stock will decrease and dispatched quantity becomes unavailable while in transit (§5.4); atomic across all lines; failure posts none (§3.4).

### 12.2 Destination receipt screen

- Incoming-transfer card list (destination entry): source, transfer reference, dispatch time, expected lines, outstanding quantities (§5.4).
- Receipt entry per line: good quantity and damaged quantity entered separately; good + damaged + recorded shortage must not exceed dispatched quantity (§5.4); destination quantity above dispatched always blocked (§3.6); below dispatched records an explicit discrepancy — never silently closed (§3.6).
- Confirm receipt: atomic; moves confirmed good quantity from in-transit to destination stock (§5.3.2); partial receipt leaves the outstanding in transit and the transfer open (§5.3.3).
- Performed from the destination context only; the source operator cannot substitute it (§5.4).

### 12.3 Discrepancy resolution screen

- Separate action from ordinary receipt confirmation (§5.4); lists shortage/damaged quantities with current holder/state; shows the exact effect before confirmation (§5.4); requires the authorized resolution document/action before the in-transit balance can clear (§5.3.4); damaged goods stay pending-disposition until an authorized disposition (return to source / repair conversion / correction write-off) is recorded (§5.3.5); excess confirmation impossible (§5.3.6); cancellation after dispatch uses a linked reverse-transfer flow only (§5.3.7).

### 12.4 Status presentation (proposal — labels/layout unapproved per §3.5)

پیش‌نویس (editable/cancellable, no effect) → ارسال‌شده/در حال انتقال (in transit) → دریافت جزئی → دریافت‌شده → ابطال‌شده (pre-dispatch only) → اختلاف/استثنا (review state). Status banner never shows in-transit quantity as available stock (§3.7).

**Open items carried:** exact ledger representation for in-transit/damaged/discrepancy quantities, atomicity/idempotency identifiers, permission identifiers (§5.5.1/3/4) — engineering/domain clarifications.

---

## 13. Visual application rules shared by all package screens (VS-rules)

1. Tokens: use only the approved D-146 light/dark token sets (`design-system-stage1.md` §§2.1–2.2) through the semantic token map (§8.1 token table); no per-screen hardcoded colors.
2. Typography: Vazirmatn with system fallback; screen title 20–22 sp semibold; section title 16–18 sp; body 14–16 sp; supporting 12–13 sp; large metric 22–28 sp; tabular numerals for amounts/quantities; Latin SKU/barcode/phone directionally isolated.
3. Spacing/shape/touch: 4 dp base unit; scale 4/8/12/16/20/24/32; 16 dp gutters (12 dp constrained only); card radius 12–16 dp; control radius 10–12 dp; minimum target 48×48 dp.
4. Elevation: restrained only (level0–level2); borders/spacing before shadows; no stacked shadows/neumorphism.
5. Status: semantic Success/Warning/Danger/Info always paired with icon + label; color never the only cue; loading must not look like zero; missing data is not an error.
6. RTL/localization: Persian RTL default; mirror directional affordances only; Jalali dates with Persian month names; Persian/Latin digit setting respected; Toman/Rial display convention consistent (stored Rial); mixed-script amounts isolated.
7. Light/Dark/System parity; component states per DS-6; no continuous decorative animation; lazy-loaded long lists.

The visual specifications in §§18.1–18.11 are **owner-approved (2026-11-25)**. Shared token approval (D-146) alone did not constitute per-screen approval; this status change is based on the owner's explicit approval in this conversation. Cross-screen rendering/accessibility verification in §18.12 remains outstanding.

---

## 14. Items intentionally not closed by this package (explicit open register)

These remain open exactly as their owning sources list them; none may be resolved by the assistant without an owner decision:

| Open area | Source | Owner/dependency |
|---|---|---|
| Statutory invoice fields, numbering, tax/VAT, correction-document taxonomy | `sales-and-purchase-invoices.md` §9 | Domain/legal + owner |
| Invoice date bounds/backdating, discount limits, calculation order, rounding authority | `sales-and-purchase-invoices.md` §9 | Financial-domain + owner |
| Pricing §7 open rules (rule conflicts, temporary-price interaction, manual override, zero/negative validation) | `product-pricing.md` §7 | Owner |
| Categories §7 six open items (attribute migration, value validation, deletion-with-history, variant scan UX in sales, location-based reporting/reservation/picking, internal-location transfer/history rules) | `product-categories-variants-warehouses.md` §7 | Owner/domain |
| Payment-dialogs §9 named cases (partial cheque collection; supplier advance/independent-overpayment naming+accounting; insufficient cashbox for cash payment) | `payment-dialogs.md` §9 | Owner/financial |
| Receipt opening-inventory reason codes/audit metadata; partial-receipt document model | `inventory-receipt-and-warehouse-transfer.md` §5.5, §2.1 | Domain |
| Transfer ledger representation and discrepancy accounting | `inventory-receipt-and-warehouse-transfer.md` §5.5.1 | Domain |
| Purchase-order screen compositions (list/create/details) | `purchase-and-sales-orders.md` §§1–3, 5–7 | Structural wireframes and behavior/state mappings owner-approved on 2026-11-25; lifecycle labels in §3.3 remain Proposed; per-screen Visual UI remains Draft pending owner review |
| Warehouse overview metric definitions, overflow actions/confirmations, inventory row density/advanced filters, location-tree expand/search/node metadata, internal transfer field order/confirmation/error presentation | `warehouse-details.md` §10 | Owner review of bounded UX details |
| More menu: exact Stage 1 destination list, local search decision, offline help scope | `more-menu-stage1.md` §8 | Owner |
| Settings: Stage 1 module/dependency matrix, font/density scope and device checks, Settings-search v1 decision, detailed group wireframes, SKU custom-text limits, Assistant control scope, safe store-profile change flow | `settings-stage1.md` §13 | Owner |
| Home dashboard: card arrangement, secondary indicators, quick-action density | `home-dashboard-stage1.md` §8 | Owner |
| Reports landing: cash-flow report vs dashboard drill-down; recent/saved reports support | `reports-landing-stage1.md` §8 | Owner |
| Debtors report: historical balance source (financial/technical); definitive overdue buckets presentation after D-145 | `debtors-report-stage1.md`; D-145 | Financial/technical + owner |
| Backup/restore §10 security-engineering gates (format/versioning, Argon2id/AES-GCM, integrity, safe recovery) | `backup-restore-stage1.md` §10 | Engineering/security |
| App lock: failed-attempt/lockout and recovery policy, privacy-masking scope, extra-password for sensitive ops | `app-lock-stage1.md`; D-057 | Owner |
| Smart assistant Stage 1 capability scope and §8 states | `smart-assistant-stage1.md` §8 | Owner |
| D-097 expense §10 gates (available-cash definition, D-114 mapping, atomic posting, approved categories, attachment/backup handling, D-115 correction) | `simple-cash-expense-stage1.md` §10 | Financial/engineering |
| Peripherals §9 device validation (real scanner/printer/protocol tests, receipt content/layout, saved/default printer, unknown print result) | `barcode-and-receipt-device-states-stage1.md` §9 | Engineering/QA + owner |
| Contact linking/sync and configurable reminders | `person-account.md` §5 | Owner |
| Products §11.4 / §20.3–20.5 — closed under D-147/D-148; no open item remains | `product-list.md`, `product-details.md` | Closed (recorded only) |

---

## 15. Owner-review checklist for this package

1. Recorded (2026-11-25): the owner-delegated review outcomes for the original 22 surfaces are applied and traced in §16; no approved decision was reopened and no new decision identifier was required.
2. Recorded (2026-11-25): the owner explicitly approved structural wireframes and behavior/state mappings for all 25 surfaces in §§2–12 and §17.
3. Recorded (2026-11-25): the owner approved the visual specifications in §§2.7–2.8 and §§18.1–18.11 (16 Screen Inventory rows, Vis=Approved). The §2.6 list direction is approved with its quick-action trigger still open, so that row stays Draft. Remaining owner review: page-by-page visual review of the remaining Draft rows, §18.12 device QA, and §16 dispositions; structural/behavior approval does not approve other visual UI by itself.
4. Re-affirm that §14 open items stay open (or record new decisions with next IDs); purchase-order lifecycle labels remain Proposed in the owning specification.
5. After visual review and the bounded open items, rerun the bounded UX items list and the D-130 audit entry criteria.

---

## 16. Delegated UX-06 review outcomes — 22-row matrix (2026-11-25)

The product owner delegated resolution of the 22 UX-06 reviews to the assistant's recommendations. This section records, per surface, the applied disposition and the traceability mapping. Every disposition applies already-approved decisions and owning-spec rules; none creates a new product, financial, legal, accounting, or security policy. Per-screen visual application remains **Draft pending owner visual review**; no row is Approved or Implementation-ready.

| # | Package surface (§) | Inventory §7 row(s) | Disposition | Changes applied in this pass | Open items preserved |
|---|---|---|---|---|---|
| 1 | Sales invoice — list (§2.1) | Sales invoice list / search / filters | Reviewed — corrected | Document-status and payment-status filter groups separated; overdue bounded to supported calculations (invoices §6) | statutory/tax fields, correction taxonomy, backdating, discount limits (§9) |
| 2 | Sales invoice — draft editor (§2.2) | Sales invoice draft / create | Reviewed — corrected | Draft identifier distinct from the final number; D-029/D-125 numbering rule stated; tax-row rule aligned with the approved optional setting (design §9/§20.2; §9.6) | same as #1 |
| 3 | Sales invoice — details (§2.3) | Sales invoice details | Reviewed — no change needed | Status chips already separate; immutability and linked-correction wording preserved | correction document taxonomy (§9.5) |
| 4 | Purchase invoice — shared list/editor/details (§3) | Purchase invoice draft / create; Purchase invoice details / list | Reviewed — corrected | Cost-allocation boundary restated (D-015/D-105); no double-counting; silent price changes blocked; stock-via-receipt separation preserved | receipt-side postings (receipt spec §2.1); §9 clarifications |
| 5 | Sales order — list (§4.1) | Sales order list / create / details | Reviewed — clarified | Lifecycle labels are explicitly provisional because §4.3 marks the status set as proposed; no financial totals implied | reservation unapproved (§8.1); anonymous orders (§4.2); status taxonomy/labels remain proposed (§4.3) |
| 6 | Sales order — create/edit (§4.2) | Sales order list / create / details | Reviewed — corrected | All reservation wording removed; Stage 1 displays and calculates no reserved quantities (orders §8.1) | same |
| 7 | Sales order — details/lifecycle (§4.3) | Sales order list / create / details | Reviewed — no change needed | Quantities matrix without reservation; amendment reason/history and caps preserved | deposits/advances ride the payment workflow (§8.7) |
| 8 | Fulfillment — form (§5.1–5.2) | Fulfillment / delivery form | Reviewed — no change needed | Atomic/idempotent finalization, single stock source, no backdating preserved (§9 decisions) | carrier/GPS/POD out of scope (§10) |
| 9 | Fulfillment — history/partial (§5.3) | Partial fulfillment and history | Reviewed — no change needed | Partial delivery, cumulative caps, linked corrections preserved | none new |
| 10 | Customer sales return (§6) | Customer sales return | Reviewed — corrected | Physical-received vs disposition separation affirmed; only-saleable-enters-stock; finalization blocked for unsupported dispositions; historical-cost valuation bullet added (D-003/D-004); settlement CTA separated | disposition balance support (domain) |
| 11 | Supplier return (§7) | Supplier return | Reviewed — corrected | Reservation wording removed from the availability rule; no automatic payment/credit on finalization; caps and no-negative-stock preserved | none new |
| 12 | Category management (§8.1) | Category / tag / attribute management | Reviewed — no change needed | Two-level UI, safe move/deletion, compatibility check preserved; identity/history untouched | categories §7 items 1, 3 |
| 13 | Tag management (§8.2) | Category / tag / attribute management | Reviewed — no change needed | Deactivate-default and guarded hard delete preserved | none new |
| 14 | Category attributes (§8.3) | Category / tag / attribute management | Reviewed — no change needed | Inheritance, on-the-spot values, guarded type changes preserved | categories §7 item 2 |
| 15 | Sellable variants (§8.4) | Category / tag / attribute management | Reviewed — no change needed | Manual combinations only; no automatic generation; shared/independent pricing preserved | categories §7 items 4–6 |
| 16 | People list (§9.1) | People list / search / filters | Reviewed — no change needed | Shared-person model, filters, role chips, D-110-linked shortcuts preserved; sync/reminders remain proposals | person-account §5 proposals |
| 17 | Person form (§9.2) | Person create / edit form | Reviewed — no change needed | One-time opening balance, Android contact selection at tap-time, permission-denial fallback preserved | same |
| 18 | POS connected quick-sale flow (§10) | Sales entry / POS; POS cart and line editing | Reviewed — no change needed | Immediate vs later handover explicit; D-110 overpayment choice; enabled methods only; duplicate-resistant atomic commit preserved | payment-dialogs §9 three named cases |
| 19 | Inventory receipt (§11) | Inventory receipt form; Purchase receipt from invoice | Reviewed — no change needed | Finalization-only stock effect; purchase reference required; opening-inventory-only no-reference path; over-receipt blocked | reason codes/audit metadata (§5.5.2); partial-receipt model (§2.1) |
| 20 | Transfer — dispatch (§12.1) | Inter-warehouse transfer form; Transfer dispatch / destination receipt | Reviewed — no change needed | Dispatch atomicity, in-transit unavailability, one-source-per-line preserved | ledger representation (§5.5.1) |
| 21 | Transfer — destination receipt (§12.2) | Transfer dispatch / destination receipt | Reviewed — no change needed | Good/damaged/shortage separated; excess blocked; partial receipt keeps the transfer open | permission/idempotency identifiers (§5.5.3–4) |
| 22 | Transfer — discrepancy resolution (§12.3–12.4) | Transfer dispatch / destination receipt | Reviewed — no change needed | Discrepancy as a distinct auditable step; damaged stays pending-disposition; status labels remain proposals | in-transit/discrepancy accounting (§5.5.1) |

**Counting note:** the package covers 25 screen surfaces mapped to 20 inventory §7 rows. The original 22 surfaces map to 19 rows because several rows cover more than one surface (three sales-invoice surfaces ↔ three rows; the single shared purchase-invoice composition ↔ two rows; three sales-order surfaces ↔ one row; four category-family surfaces ↔ one row; the POS flow ↔ two rows; the receipt ↔ two rows; three transfer surfaces ↔ two rows). The three purchase-order surfaces in §17 map to the single purchase-order inventory row. The §16 delegated review matrix records the assistant's dispositions for the original 22 surfaces only; §17 was added separately, then the owner explicitly approved the structural wireframes and behavior/state mappings for all 25 surfaces (§§2–12 and §17) on 2026-11-25, as recorded in the package introduction and Screen Inventory. Visual approval status is tracked separately: the owner approved the visual specifications in §§2.7–2.8 and §§18.1–18.11 on 2026-11-25 (16 inventory rows), while the §2.6 list direction is approved with its quick-action trigger still open. The prior "Pkg §4" inventory label was corrected on 2026-11-25 and is now replaced with the accurate `Pkg §17` reference.

**Decision-log note:** no new decision identifiers were created in this pass. Every §4 delegated outcome is enforceable through already-approved sources: invoices §6 (status separation), design §9/§20.2 with invoices §9.6 (optional tax boundary), D-029/D-125 (draft vs final numbering; no number reuse after cancellation), orders §8.1 (no reservation), returns §8.3/§8.4 (dispositions; no automatic settlement), fulfillment §9.4 (handover), receipt §5.1 (reference rules), transfer §5.3 (lifecycle), D-110 (overpayment), payment-dialogs §9 (open cases). Verified 2026-11-25: `docs/decisions/decisions.md` records through D-148; its progress header still names D-143 as the latest recorded decision — the pending one-line correction is recorded in `docs/decisions/README.md`.

---

## 17. Purchase order — list, create/edit, details (Draft)

**Approved sources:** `purchase-and-sales-orders.md` §§1–3, 5–7 (the seven approved decisions in §8 govern shared order lifecycle where applicable); `product-inventory-entry-points.md` and the approved inventory receipt workflow for receipt entry points.
**New content:** purchase-order list, create/edit, and details compositions. **Status:** structural wireframe, behavior/state mapping and visual specification (§18.11) owner-approved on 2026-11-25. The proposed lifecycle labels in `purchase-and-sales-orders.md` §3.3 remain Proposed.

### 17.1 List

- Entry: Purchase module. Supplier details and reorder/low-stock suggestions may open a prefilled draft; a suggestion never submits or confirms an order automatically (§3.1).
- App bar: «سفارش‌های خرید»; primary action «سفارش جدید».
- Each row shows: order reference (LTR-isolated), supplier, Jalali creation date, expected delivery date only when entered, provisional lifecycle label, and compact quantity progress (ordered / received / outstanding). Invoiced quantity appears only when tracked by a linked supplier invoice and is shown as a separate measure; it is never merged with received quantity.
- No payable balance, settled amount, or financial-document total is implied by the order row. An order is not an invoice or payment document (§1, §6).
- Tapping a row opens order details. No new search, advanced-filter, sorting, or bulk-action contract is introduced by this draft; reuse an already-approved shared list control only where its behavior is defined by the owning screen specification.
- Empty state: explain that no purchase order exists and offer «سفارش خرید جدید». Loading, offline/stale, error/retry and no-result states follow the shared DS-6 patterns.

### 17.2 Create/edit draft

- Entry points: purchase module; supplier details with supplier preselected; reorder/low-stock suggestion with suggested lines in an editable draft only (§3.1).
- Header card:
  - Supplier selector — required before confirmation.
  - Draft reference and creation timestamp — system-generated; final order reference follows the existing order identity/numbering policy and is not conflated with a supplier's paper reference.
  - Expected delivery date — optional estimate, explicitly not a receipt date.
  - Supplier reference — optional, for matching the supplier's own reference.
  - Notes and internal memo.
- Lines card:
  - Search stock-managed products by name, internal code, or barcode; select the exact sellable variant where applicable.
  - Per line: product/variant, ordered quantity, unit, agreed purchase price snapshot, and previously received / cancelled / outstanding quantities.
  - Discount/tax values are shown or editable only where an already-approved financial rule supports that field. This draft creates no tax/legal field, rate, or calculation rule.
  - Optional per-line expected delivery date is omitted from the Stage 1 default composition to avoid unnecessary complexity; the owning spec makes it conditional, not mandatory.
- Summary: ordered line count and quantity progress only. Do not present the order as creating supplier payable, stock, or a finalized invoice total.
- Actions: «ذخیره پیش‌نویس» and explicit «تأیید سفارش». Confirmation is a deliberate action; saving or leaving the screen never confirms.
- Confirmation validates required supplier, line identity/variant, positive quantity and configured precision, and supported price/discount inputs. It preserves the line-level price snapshot. Failure keeps the draft and entered data; repeated confirmation is idempotent.
- Draft save has no stock or financial effect. Confirmation records the supplier commitment but still creates no stock movement, payable, supplier invoice, or payment (§1, §2, §6).
- Offline UI distinguishes a locally saved draft from a confirmed order; confirmation must validate against authoritative local data and must not display false success (§2.10).

### 17.3 Details and lifecycle

- Header: order reference, supplier, creation timestamp, optional expected delivery date, supplier reference, note, and a clearly marked provisional lifecycle label.
- Quantity matrix per line: ordered / received / invoiced (when tracked) / cancelled / outstanding. These are separate measures; no one-to-one assumption between order, receipts, supplier invoices, or payments (§3.3, §6).
- Linked documents:
  - Purchase receipts: each opens the canonical inventory receipt detail; one order may have multiple partial receipts.
  - Supplier invoices: each opens its financial-document detail; one order may have multiple linked invoices and invoice quantities must not be equated with physical receipt quantities.
  - Payments/advances: show only actual linked payment records, each opening its payment detail. The order itself never displays an inferred payable or treats confirmation as settlement (§6).
- Actions:
  - Draft: edit, save, confirm, or cancel draft.
  - Confirmed: controlled amendment with required reason and preserved before/after history; never silently rewrite confirmed lines.
  - Cancellation before any receipt: whole-order cancellation. After partial receipt: only outstanding quantity may be cancelled; received quantities and their stock movements remain intact (§5).
  - «ثبت رسید» opens the approved inventory-receipt workflow with this purchase order preselected; receipt finalization alone posts stock.
  - «مشاهده فاکتورهای تأمین‌کننده» opens linked financial documents; creating/finalizing an invoice remains a separate action.
  - No automatic supplier transmission, supplier portal, payment creation, or stock adjustment is included.
- Success/feedback states show the order reference and the resulting status from the canonical order model; errors preserve the current form/context and do not partially post receipt, invoice, stock, or payment effects.

### 17.4 Visual application and responsive constraints

Apply VS-rules (§13) without adding a new skin or changing D-146 tokens. Use a compact progress row for ordered/received/outstanding quantities; distinguish the provisional status label from approved document/payment status chips; keep supplier and order reference in the first visual hierarchy; use tabular numerals for quantities and prices; keep the receipt CTA visually separate from invoice/payment links. On 320/360/400 dp widths, allow supplier and product names to wrap, isolate order references LTR, and move secondary metadata below the primary quantity progress rather than truncating required quantities. All controls retain 48×48 dp minimum targets and Light/Dark/System parity.

### 17.5 Open items and acceptance

- The lifecycle status names and transitions in owning spec §3.3 are explicitly **Proposed**, not approved. This draft does not approve them or invent replacement labels; owner decision remains required before those labels become a committed UI contract.
- Financial discount/tax field availability remains conditional on the relevant approved financial rules; no new tax semantics are introduced.
- No per-line expected-delivery-date control is included in the default Stage 1 composition; add only if the owner later approves a concrete need.
- The owner approved the structural wireframe and behavior/state mapping for all 25 UX-06 surfaces (§§2–12 and §17) on 2026-11-25. Per-screen visual review remains outstanding; no screen is Implementation-ready.
- Acceptance: list/create/details keep purchase orders distinct from purchase invoices, physical receipts, stock movements, supplier balances and payments; draft/confirmation effects match §§1–6; quantities and links remain distinct and traceable; amendments/cancellations preserve history; partial receipt is supported through the canonical receipt flow; all open items above remain visible and no unsupported lifecycle/tax/financial behavior is implied.

## 18. Visual UI applications and cross-screen QA (2026-11-25)

**Scope and status:** This section applies the approved D-146 system to the remaining UX-06 surfaces whose structural wireframes and behavior/state mappings the owner approved on 2026-11-25. It is a screen-specific visual specification, not a new wireframe or behavior decision. **On 2026-11-25 the owner approved the visual specifications in §§18.1–18.11 together with the draft-editor and invoice-details visuals in §§2.7–2.8**; the matching 16 Screen Inventory rows record Vis=Approved. This approval covers the written visual specifications only: the §18.12 Android rendering/accessibility checks remain outstanding, no row is Implementation-ready, and the sales-invoice list quick-action trigger (§2.6) remains open. Shared token values are inherited from `design-system-stage1.md`; §13 VS-rules apply throughout.

### 18.1 Purchase invoice — list, editor and details (§3)

- **List:** reuse the sales-invoice list's app-bar, search, filter-sheet, date grouping, card radius and five-slot navigation grammar. Title «فاکتورهای خرید». Supplier name is the primary middle line; invoice reference and document status share the top line; amount and payment status remain separate. Show receipt coverage only when linked receipts exist, with received and remaining quantities clearly labeled. Do not imply that invoiced quantity equals received quantity. Empty/loading/error/offline states follow §2.6 without sample data.
- **Draft editor:** title «فاکتور خرید جدید». Header card prioritizes required supplier, Jalali date and optional linked purchase order; supplier's paper reference is a secondary field. Destination warehouse is a read-only context, not an editable stock-posting control. Product lines use the same expandable line cards as §2.7, with purchase unit cost and approved discount fields. Do not place landed-cost allocation or freight as an invoice-total widget; show the distinct cost workflow only as a clearly separate linked-cost entry where the source flow exposes it. Do not imply that invoice finalization itself receives stock.
- **Details:** top card groups supplier, reference, Jalali date and separate document/payment states. A quantity-progress block displays ordered / received / invoiced / outstanding as distinct measures. Linked receipts form a dedicated list with source references and dates; supplier payments/advances are a separate linked-financial section. «ثبت رسید» opens the canonical receipt flow; supplier payment opens the approved payment dialog; supplier return is a separate action. Never combine these actions into a generic finalize/payment button.
- **Themes/responsive:** exact D-146 Light/Dark/System tokens; on 320 dp use 12 dp gutters, otherwise 16 dp. Supplier names and long references wrap/isolate; quantity measures never collapse into one total. The editor action bar follows §2.7; details use secondary action styling for receipt/payment/return links.

### 18.2 Sales order — list, create/edit and details (§4)

- **List:** title «سفارش‌های فروش»; rows prioritize order reference, customer, Jalali creation date and ordered/fulfilled/outstanding progress. No invoice total, payable balance or payment chip appears. Proposed lifecycle labels, if shown, remain neutral provisional text—not approved semantic chips or color-coded states. Search/filter affordances appear only where the owning approved list pattern supports them; no new filter contract is introduced.
- **Create/edit:** a continuous single-column form. Header card: customer, optional requested date, supported delivery method/address/contact, and notes. Lines use expandable product cards with exact variant, ordered quantity/unit, approved price snapshot and discount fields. Available quantity is secondary informational data with a freshness label; never show reserved quantity or imply stock reservation. Summary emphasizes line count and quantity progress, not financial totals. «ذخیره پیش‌نویس» and explicit «تأیید سفارش» remain separate.
- **Details:** header/reference and customer first; a compact per-line quantity matrix keeps ordered, fulfilled, invoiced, cancelled and outstanding separate. Linked fulfillment, invoice and amendment documents appear as independent rows with source type and reference. Actions «ارسال/تحویل», «ثبت فاکتور», «اصلاحیه» and «لغو» are visually separated from linked-document navigation. Destructive cancellation uses the approved confirmation flow and shows the exact remaining scope; no reservation indicator is shown.
- **Themes/responsive:** D-146 tokens, tabular quantities, LTR-isolated references, vertically stacked line metrics on narrow screens. Provisional lifecycle labels remain visually neutral until the owner approves the status taxonomy in the owning specification.

### 18.3 Sales fulfillment — form and partial-fulfillment history (§5)

- **Fulfillment form:** title «ثبت تحویل». A compact source card identifies the order (required where order-based), optional invoice, customer snapshot and one selected stock source. Handover method and delivery address/contact appear only when relevant. Each expandable line shows source product/variant, ordered or sold, previously fulfilled, cancelled, outstanding and informational available quantity; the editable handover quantity is the most prominent control. Review state uses a distinct summary card with source, customer, lines and expected stock decrease. Fixed bottom actions are «ذخیره پیش‌نویس» and «نهایی‌سازی و تحویل».
- **History/detail:** order detail shows fulfillment records as a chronological, compact list: reference, Jalali timestamp, quantities handed over and stock source. Opening a record shows an immutable detail with source and per-line quantities. A partial-progress indicator is always paired with exact fulfilled/outstanding values. Corrections navigate to the linked correction/return flow; no edit affordance appears on finalized records.
- **Visual safeguards:** current availability is visually secondary and marked informational; insufficient stock is a blocking inline danger state with icon and label. No signature/photo/POD widgets, carrier tracking, GPS, or backdate control are introduced. On small screens, quantity pairs wrap vertically rather than becoming a dense table.

### 18.4 Customer sales return — create, review and result (§6)

- **Create:** title «مرجوعی مشتری». The original invoice/customer appear in a read-only source card. Return date/time is read-only; reason is required and note optional. Each eligible original invoice line appears as a card with sold, previously returned, remaining returnable and physical received quantities. The physical received quantity is visually distinct from its disposition breakdown. Use three explicit disposition controls per line: «قابل فروش», «آسیب‌دیده/غیرقابل فروش», «در انتظار بازرسی»; each has a short helper label and semantic icon. Never preselect saleable as an implicit default.
- **Review:** present the original invoice/customer, all return quantities, disposition split and stock destination in a read-only review. Use a restrained summary grouping saleable versus non-saleable/pending quantities; do not show refund or customer-balance effects as part of the return.
- **Result/detail:** immutable result header with return reference, date/time and outcome. Each line retains its disposition and quantity. Original invoice and customer are source links. A separate «ثبت تسویه مالی» action is visually detached from the return result and clearly opens the payment/refund workflow; do not style it as automatic or completed settlement.
- **Themes/responsive:** D-146 semantic colors paired with labels/icons; use warning/info rather than success for pending inspection and damaged goods. Quantity equality validation errors remain beside the line, with no loss of entered values. If the domain cannot represent a disposition, show a blocking state—not a visual fallback to saleable stock.

### 18.5 Supplier return — create, review and result (§7)

- **Create:** title «مرجوعی به تأمین‌کننده». Source purchase and supplier are fixed in a read-only card; system date/time and required reason follow. Each eligible physically received line shows original received, previously returned, remaining returnable and current available quantity separately. Quantity entry and source location are grouped; unavailable/sold/transferred quantities show a blocking reason inline.
- **Review:** a neutral review card presents supplier, original purchase, stock source and line quantities with expected stock decrease. No payable, cash refund or supplier credit is included in the visual total. Finalization action is distinct from any financial follow-up.
- **Result/detail:** immutable return reference, linked purchase, supplier, per-line returned quantity and source context. A separate «ثبت تسویه/اعتبار تأمین‌کننده» entry opens the financial workflow; no automatic settlement status is inferred from the stock return.
- **Themes/responsive:** same return-card language as §18.4 for consistency, but use supplier-specific labels and source context. Preserve all quantities at 320 dp by vertical stacking; no horizontal data grid.

### 18.6 Category, tag, attribute and sellable-variant management (§8)

- **Category management:** two-level visible hierarchy with clear group/subgroup indentation, compact expand/collapse affordances and sticky group headings. Each row shows name and a neutral active/inactive state. Row overflow contains only source-approved actions (rename, move, deactivate, add subgroup); deletion with dependencies opens a blocking dependency list. The built-in «دسته‌بندی‌نشده» row is visually protected and has no delete action.
- **Tag management:** flat searchable/scrollable list of tag chips/rows with name and active state. Inactive tags are visually muted but remain visible where existing associations matter. Deactivation is the primary safe action; hard delete is visually separated as destructive and shows associated-product dependencies before confirmation.
- **Category attributes:** inherited attributes are grouped first and marked «ارث‌رسیده»; own attributes follow. Attribute type, required/optional and active state use compact metadata rows. Add/edit uses a single-column form; select options are managed as chips with on-the-spot value entry. Type change/deletion with recorded dependencies is blocked with an explanatory state. Do not invent validation limits or migration behavior from the open register.
- **Sellable variants:** variant setup is a product-level subpage. Variant attribute definitions precede a manually created combinations list; no bulk auto-generation control. Rows show exact variant identity, optional barcode, independent stock, shared/independent price mode and active state. Parent/shared pricing and independent variant pricing are visually distinguished without recalculating values. Deactivation is the safe primary action where history/dependencies exist; never present destructive delete as routine.
- **Themes/responsive:** use D-146 list/form/card tokens; chips wrap to additional lines, hierarchy indentation remains legible in RTL, and overflow targets remain at least 48 dp. Empty states differ by surface (no categories, no tags, no attributes, no variants) and use one relevant icon plus one clear create action.

### 18.7 People list and person create/edit (§9)

- **People list:** title «اشخاص» with search and a horizontally scrollable filter-tab row (همه، مشتری‌ها، تأمین‌کننده‌ها، بدهکاران، بستانکاران). The receivable/payable summary is a compact secondary strip, not a large dashboard card. Rows prioritize name and role chips, then balance with explicit debit/credit label and semantic icon, last transaction Jalali date and archived indicator. Call and payment shortcuts are compact secondary actions; debt reminder appears only within the approved shortcut scope and must not imply configurable reminder scheduling.
- **Person form:** title «شخص جدید» / «ویرایش شخص». A continuous form groups identity, role, contact, commercial settings, one-time opening balance and optional company details. Multiple phones use repeatable phone rows. Credit limit and opening balance use tabular money fields with explicit direction/unit; the one-time opening-balance notice appears adjacent to that field. «از دفترچه تلفن» is a secondary contact action; permission is requested only after tap and manual entry remains fully available on denial. No contact sync/linking or reminder scheduler is shown.
- **Themes/responsive:** D-146 semantic debit/credit colors always include labels/icons. Phone values are LTR-isolated, Persian labels RTL, and long addresses/company names wrap. Form errors remain field-local; saving preserves values on failure.

### 18.8 POS connected quick-sale flow (§10)

- **Product search/scan:** keep the approved product-search behavior and scanner states; the search surface occupies the top of the sales flow, with results as compact product rows/cards. Scanner permission, unavailable hardware and manual-search fallback use explicit state banners/inline messages; no scanner-only dead end.
- **Cart:** selected products appear in an editable line list with product/variant, quantity, unit price source and line total. Quantity/price editing opens the approved line interaction; duplicate additions follow existing cart behavior. The cart is the persistent working context and survives opening/closing the payment summary.
- **Checkout summary:** apply the approved collapsible summary pattern exactly. Expanded state shows the approved totals and discounts; collapsed state preserves the visible amount due and line count only as already defined by the owning checkout component. No second payment calculation is introduced in POS.
- **Payment and completion:** payment methods shown are only those enabled and approved by the payment domain. Mixed settlement uses the existing payment dialog; do not add controls for the three open payment-dialog cases. Fixed primary action remains above bottom navigation and is clearly separated from the collapsible summary. Success feedback reports the canonical document reference and handover outcome (immediate handover vs later fulfillment) without implying duplicate stock posting.
- **Themes/responsive:** D-146 surfaces and shared checkout tokens; keep total/amount due legible above the keyboard. On narrow screens, collapse secondary product metadata before shrinking price/quantity controls. No decorative dashboard metrics or extra POS navigation destinations.

### 18.9 Inventory receipt — staged receipt flow (§11)

- **Step/context header:** a compact step indicator names the current stage without introducing a new wizard model. First card identifies source type and purchase reference (or the approved opening-inventory context), then destination warehouse. Keep source and destination visually distinct.
- **Lines:** each receipt line is a bordered expandable card with product/variant, ordered/previously received/remaining quantities where purchase-linked, received quantity, unit, condition and optional destination location. Quantity fields use tabular numerals; service/non-stock or unsupported items show a blocking state rather than a selectable normal row.
- **Review:** a read-only summary groups destination, source/reason, all lines, cumulative received and remaining quantities, and variance against purchase expectations. Use an explicit warning when partial receipt is being saved; over-receipt is a blocking danger state. The final action «نهایی‌سازی رسید» is the only point that visually communicates stock posting.
- **Themes/responsive:** D-146 tokens, section headers with semantic icons, vertically stacked line metadata on 320 dp. Draft-save and finalize remain distinct; no partial success banner or optimistic stock update.

### 18.10 Inter-warehouse transfer — dispatch, destination receipt and discrepancy (§12)

- **Dispatch form:** title «انتقال بین انبارها». A prominent paired context card shows source → destination, with equal visual weight and a clear distinction; the two warehouses must never appear as one ambiguous selector. Lines are expandable cards scoped to source availability, with exact variant, source location, optional destination location, available quantity and entered transfer quantity. Review shows source, destination and totals grouped by product/unit only; no heterogeneous grand total. Dispatch confirmation is a distinct confirmation surface that explains the in-transit effect.
- **Destination receipt:** incoming transfers are compact cards showing source warehouse, transfer reference, dispatch date and outstanding quantities. Opening one shows per-line dispatched quantity and separate editable good/damaged quantities; shortage is calculated/shown distinctly and excess is blocked. Partial receipt remains visibly open with outstanding in-transit quantities.
- **Discrepancy resolution:** separate from normal receipt. Header identifies transfer and discrepancy state; each affected line shows shortage/damaged amount, current holder/state and the allowed resolution choices from the approved workflow. Before confirmation, a neutral impact summary explains the exact stock/in-transit effect. Do not offer an unsupported one-tap close or imply damaged goods are available stock.
- **Status treatment:** because §12.4 labels/layout remain proposals, any status is shown as a neutral provisional text label, not a committed semantic chip or approved transition. Never use a success color to imply the transfer is complete while any in-transit/discrepancy balance remains.
- **Themes/responsive:** D-146 tokens; warehouse names wrap; references are LTR-isolated; source/destination remain readable on 320 dp by stacking vertically with a clear arrow/direction label. Quantities never truncate.

### 18.11 Purchase order — list, create/edit and details (§17)

- **List:** title «سفارش‌های خرید». Each row prioritizes supplier, order reference and ordered/received/outstanding quantity progress; expected delivery date and supplier reference are secondary. Invoiced quantity appears only when tracked and stays separate from received. No supplier payable, settled amount or invoice total appears. Proposed lifecycle status remains neutral provisional text, never a semantic status chip.
- **Create/edit:** header card with required supplier, system draft reference/timestamp, optional expected delivery date, optional supplier reference and notes. Lines use expandable product/variant cards with ordered quantity/unit, agreed purchase price snapshot and received/cancelled/outstanding quantities. Discount/tax fields appear only if an already-approved financial rule supports them. Summary shows line count and quantity progress only. Bottom actions «ذخیره پیش‌نویس» and explicit «تأیید سفارش» remain separate.
- **Details:** header supplier/reference and optional dates; quantity matrix keeps ordered, received, invoiced, cancelled and outstanding distinct. Linked receipts, supplier invoices and actual payment/advance records appear in separate sections and open their canonical details. «ثبت رسید» is the primary operational action; supplier invoices and payment links are secondary and clearly distinct. Confirmation/amendment/cancellation use the exact approved scope and preserve history.
- **Themes/responsive:** D-146 tokens and §17.4 constraints. Provisional lifecycle label stays neutral until approved in the owning spec; long supplier/product names wrap; references are LTR-isolated; all quantity measures remain visible. No automatic supplier transmission, stock adjustment, payable or payment action is implied.

### 18.12 Cross-screen visual QA checklist

- Verify Light, Dark and System parity for every screen; no color or component state may communicate a different business meaning across themes.
- Verify 320/360/400 dp and large-font layouts; no required amount, unit, document state, quantity dimension or action label is clipped or hidden.
- Verify RTL reading/focus order, mirrored directional icons only, LTR isolation for identifiers/barcodes/phone values, Jalali date display and configured digit preference.
- Verify 48×48 dp minimum touch targets, visible focus/pressed/disabled/loading/error states, and semantic icon+label pairs.
- Verify empty, no-result, loading, offline/stale, permission-denied, validation-blocked, save-failure and finalization-failure states wherever the owning behavior specifies them.
- Verify no visual implication of stock, payable, refund, reservation, payment, tax/legal status or document finalization beyond the owning approved rules.
- Verify all finalized documents are visually immutable and corrections/history remain linked; no edit/delete affordance may contradict source rules.
- Visual specifications in §§18.1–18.11 were owner-approved on 2026-11-25. Execute the §18.12 rendering/accessibility checks against actual Android targets before claiming visual QA complete. No implementation handoff is created by this section.

---
