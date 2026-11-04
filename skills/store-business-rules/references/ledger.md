# Stock, accounts, cheques, lifecycle

Source: design sections 5, 10, 11, 12, 14, 15, 16, 17, 20.

## Warehouses
- A warehouse can be a "warehouse" or a "shop"; the store itself exists by default and is the default warehouse.
- Each has name, address, phone, notes, status (active or archived). One is the default for sales and purchases.
- Product location inside a warehouse is **free text** with tappable helper words (shelf, level, row, aisle); the helper list is editable per warehouse.
- Location is stored **per product per warehouse**.

## Stock
- `onHand(product, warehouse) = sum(movements)`. Movement types: initial entry, purchase in, sale out, sale return in, supplier return out, transfer out, transfer in, adjustment.
- A transfer creates a **pair** of movements (out of A, into B) in one transaction.
- Adjustment (stock count) requires a reason.
- Archived products cannot be added to invoices. A product with any history cannot be deleted, only archived.
- Low-stock alert: default threshold in settings for new products; overridable per product.

## Products
- Required: name, unit, first sale price. Optional: category, brand, multiple barcodes, purchase price, second and third sale price, minimum stock, images (up to 5, one main), notes, serial/warranty (only if the module is on), status (active or archived).
- **Internal code** is generated from a formula in settings (fixed text, category code, sequential number with N digits), with a live example.
- Categories: tree stored with parent links; the UI shows two levels (group and subgroup) at first. Defaults come from the store-type template; all are editable and new ones can be created. Template data, not code.
- Optional specs are defined **per category**, inherited by subcategories, chosen with chips (single or multi select), and new values can be added on the spot.
- Units have conversion factors (carton to piece).

## Persons (customers and suppliers)
- One concept "person"; one person can be both. A built-in **cash customer** cannot be deleted and has no account.
- Fields: name (required), role, phones (several), address, notes, default sale price (one of the three), credit limit, opening balance with direction, company name and national id (optional), status.
- Opening balance is recorded like an initial entry and is not editable afterwards.
- A person with history is archived, never deleted.
- Balance is derived from ledger entries (debit and credit with running balance). Customer debt is shown red, credit green.
- Receiving or paying: amount, method, date, note. By default settles the oldest debts first; a specific invoice or installment can be chosen. If payment exceeds the amount being settled, the user chooses at that moment whether the excess becomes a credit balance on the person's account or a separate overpayment pending later settlement/refund (D-110). Record the choice and link the excess to its source payment. Paying by cheque creates a cheque record.
- Debt aging buckets: up to 30, 31 to 60, 61 to 90, over 90 days.

## Cheques (module can be off)
- Direction: received or issued. Fields: amount, number, bank, Jalali due date, person.
- Statuses: pending, cashed, bounced, endorsed (a received cheque handed to a supplier).
- A **bounced** cheque returns the debt to the customer's account.
- Reminders before the due date; they also appear in the home "needs attention" list.
- Optional photo of the cheque.

## Expenses
- Required: amount and category. Optional: date (default today), payment method (cash, card reader, card-to-card, issued cheque, credit), counterparty (required for credit), note, receipt photo.
- Issued cheque creates a cheque record; credit adds a debt to that person.
- Categories are a single level, from the store-type template, editable. Recurring expenses (for example rent) create a **reminder**, never an automatic entry.
- Cancel with reason and history; never delete.

## Lifecycle of any document
1. Draft (autosaved) then 2. final. Proforma exists only for sales.
3. Cancel: status "cancelled", effects reversed, reason and history kept.
4. Edit after final: reverse previous effects, then register again; keep the change history.
5. Editing or cancelling a purchase whose goods were already sold shows a warning.
6. Several drafts can be open at once; one is the **default** that scanned items go to. Starting an add-to-invoice with no open invoice creates a new draft and makes it default.

## Sales contacts (stage 2)
- Optional phone number of a walk-in customer at checkout, kept in a **separate list** from persons, with an optional advertising-consent checkbox that is **off by default**.
- Invoice sending: SMS opens the phone's SMS app with a text summary; the PDF goes through the system share sheet to any messenger.
- An advertising text from settings is appended to messages and can be switched off per send.
- Bulk ads: only to contacts who consented; manual sending in stage 2.
