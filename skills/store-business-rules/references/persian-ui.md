# Persian and RTL UI rules

Source: design sections 13, 19, 20, 27.

## Direction and text
- Persian is the default language and the whole app is **right-to-left**. When the user switches to English, use the appropriate left-to-right layout. Mirror directional icons (back arrows, chevrons, progress). Do not mirror logos, numbers, or media controls that are not directional.
- Use a font with full Persian support and bundle it in the app (no network fonts).
- **Direction gate (owner sign-off before UI implementation):** review and approve a representative RTL screen prototype covering navigation direction, typography/font, color palette and light/dark treatment, digit presentation, and the placement/behavior of directional icons. Until this review is approved, these visual choices are provisional; do not treat a proposed font, palette or screen composition as a product decision.
- Numbers inside RTL text must not be reordered; isolate numbers, codes and barcodes as left-to-right where needed.
- Persian text is usually longer than expected and wraps. No fixed-width labels; text must reflow, never clip, at large text sizes. Chips wrap or use a "+n" control.

## Digits and input
- Digit display is a setting: Persian digits or English digits.
- **Input accepts both** Persian and English digits (and Arabic-Indic) and normalizes them before saving. Search normalizes Arabic letters to Persian (ي to ی, ك to ک) so searches match.
- Phone numbers, barcodes, serials and codes are stored as ASCII.

## Dates
- All visible business-document dates, due dates, tax dates and financial periods are **Jalali by default** (D-106). The user may choose Gregorian calendar display where supported (D-056), but this must not alter the stored business date. Financial exports default to Jalali; optional Gregorian/destination formats are explicit conversions. Use a vetted Jalali package; do not write your own conversion. Test leap years and month ends.
- Date pickers are Jalali with Persian month names.
- Keep document dates separate from system event timestamps such as creation and update times. Timezone and timestamp persistence semantics are technical design details; do not let timezone conversion shift a stored document date.
- Financial exports default to Jalali dates. Gregorian equivalents or destination-specific date formats are optional export settings; preserve the original Jalali business date and make conversions explicit and testable.

## Money and quantity display
- Display defaults to Toman and may be switched to Rial (D-011); stored monetary values are always integer Rial (D-103). Convert exactly at the UI boundary (1 Toman = 10 Rial). D-103 supersedes the earlier storage-unit choice in D-013.
- Quantity precision is configured per product and unit. Reject excess fractional digits instead of silently rounding, and preserve historical quantities during migration (D-104).
- Thousands separator is applied live while typing; a button appends three zeros; optional amount in words under price fields. See `calculations.md`.

## Navigation (approved)
- Bottom navigation has five slots: Home, Sales, Products, a user-configurable fourth destination, and More (design section 19; `docs/ux/dashboard-and-navigation.md`).
- The configurable fourth slot can be any destination offered as an enterable option on the More page; once selected it moves to the bottom bar and is removed from More to avoid duplicate entries. Reports are an independent destination in main navigation, not a More-only submenu.
- More is the categorized access center for destinations outside the first four slots. Per D-131/D-132 the Backup Center and the Smart Assistant are independent More destinations; the exact Stage 1 destination list remains bounded by `more-menu-stage1.md` §8 and shows only capabilities that are actually available in the current stage (full Expenses and sales contacts are Stage 2; Stage 1 has only the D-097 simple cash expense).
- Home: greeting with the owner's address name (can be switched off), new-sale button, open invoices bar, today cards, interactive chart, needs-attention list, assistant suggestions, selectable shortcuts. Shortcuts catalog includes "new expense" and "new cheque".
- The add-to-invoice button in the product list uses a **cart icon**, not a plus, so it is not confused with adding stock. Its label is "to invoice".
- Product list has four display modes (compact, card, grid, table); the choice is remembered.

## First run (section 27)
- 3 to 4 short animated intro screens that describe only features of the installed version, each skippable.
- Then skippable setup steps: store info (name, owner, address name, store type), currency, default warehouse, product import from Excel, app lock.
- Skipped steps stay in a "finish setup" card on the home page. The intro can be replayed from settings.

## Quality checklist for every screen
- Touch targets large enough; visible focus; contrast; works with large system font.
- Real empty, loading and error states. No fake numbers.
- Wide screens (tablet, Windows) get a table layout where the design asks for it.
- Dark and light themes plus the chosen color palette; font size setting respected.
