# Stages

Approved by the owner (design section 6). Build only the current stage. Section numbers refer to `docs/product/design.md`.

## Cross-stage UI/UX work (starts now)

UI/UX definition is a parallel workstream, not work deferred until the technical core is complete. In addition to the module-level approval gate below, the complete Stage 1 design must pass the mandatory D-130 pre-implementation design audit before the main implementation assignment begins. This global gate does not retroactively invalidate existing database or infrastructure groundwork. Begin the Design System, information architecture, user-flow mapping and workflow validation now, alongside core technical work. Before implementing each UI module, its relevant flows, mobile wireframes and visual specification must be sufficiently defined and approved by the owner.

The approved principles and execution sequence are documented in [UI/UX roadmap](../product/ui-ux-roadmap.md), the [Stage 1 screen inventory](../ux/ui-screen-inventory.md), and the [pre-implementation design audit](../ux/pre-implementation-design-audit.md). Detailed Design System decisions will be maintained there and in the relevant product documents as they are approved. Do not treat unapproved concepts or draft navigation as requirements.

## Stage 1: first release for retail store and warehouse management
- Products and multiple warehouses (sections 10, 11, 12)
- Sales and invoices, including installment sales (section 9)
- Persons and accounts, cheques and installments (sections 14, 15)
- Purchases from suppliers (section 17)
- Basic reports: sales, stock, debtors (section 18)
- Receipt printing and barcode scanning (section 22)
- Manual backup and app lock (section 21)
- **Minimum expense-payment capability required by D-097:** record a simple, finalized cash expense paid from the available cashbox and atomically reflect the expense and cash outflow. This is not the comprehensive Expenses module.

**Stage boundary:** Stage 1 includes only the minimum expense/cashbox operation required by D-097; the full Expenses module (categories management, unpaid/partial/multi-stage expenses, recurring schedules, advanced filters and analytics) remains Stage 2 under D-048 and design section 16. Do not build the full module in Stage 1.

First-run onboarding and the optional, clearly separated demo-data path are approved by D-062 and D-063 and belong to the first-run experience. The demo path must remain optional; deleting demo data requires explicit confirmation and must not delete real store data. The setup wizard may be skipped and resumed later.

## Stage 2
- Product financial tab and interactive charts (section 11)
- Expenses (section 16)
- Full reports (section 18)
- Pricing formulas (section 20)
- **Stage 1 limited local assistant foundation** under D-132: lightweight offline rules and valid local data only; exact enabled capabilities remain subject to smart-assistant-stage1.md and UX approval. Advanced assistant capabilities and real AI remain later-stage work (Stage 3 for real AI).
- Sales contacts (section 23)
- Card reader reconciliation under Reports (section 22)

## Stage 3
- Real AI in the assistant, live POS connection, Windows, web, multi-user and server.
- Official invoice registration (tax system) comes after the first release (section 25).

## Implementation gates (must be resolved before the affected Stage 1 work)
- Policy is decided: backup encryption is optional per backup (AES-256-GCM + Argon2id); an unencrypted backup requires a clear warning before the file is created (D-113). Implement and test it independently of SQLite encryption: format header, KDF benchmark on target devices, restore validation, and password-loss behavior.
- Policy is decided: database encryption is optional and off by default; when enabled it uses SQLCipher with a key in OS secure storage (D-109, D-112). Before implementing, select and verify the Flutter SQLCipher package and test key creation, rotation and unavailable-key behavior.
- Validate representative real-world retail checkout, purchase, returns and stock workflows, plus required peripherals, before finalizing the Stage 1 screen sequence (D-042, design section 8). The selected store-industry profile may configure features and product attributes, but must not alter approved core accounting, money, stock or document-lifecycle decisions.
- Define and implement the balanced double-entry mappings and atomic transaction boundary for every Stage 1 financial event, including the minimum D-097 cash expense; do not introduce a parallel expenses workflow (D-114).
- Define closed-period close/reopen controls and linked correction postings before implementing finalized financial posting flows (D-115).
- Specify the accounting treatment, settlement/refund, reversal and audit behavior for both D-110 overpayment choices before implementing payment finalization.
- Implement and test both incoming-cheque settlement policies from D-006: store default plus per-cheque override selected before finalization; immutable effective-policy snapshot with source, actor and timestamp; default changes affecting new cheques only.
- Test incoming cheque lifecycle separately from customer-debt settlement: pending cheque is not cash/bank; Mode A reduces receivable on receipt and restores it on a valid bounce reversal; Mode B keeps receivable open until actual clearance and does not increase it again on a pre-clearance bounce; reversal of a previously recorded clearance reverses its settlement exactly once.
- Define and validate balanced D-114 mappings and D-123 chart accounts for both policies, including the pending-customer-settlement clearing account and the transferred-cheque asset account, receipt, full clearance, bounce, post-clearance reversal and transfer to supplier. Do not finalize a financial path without a valid mapping.
- Test allocation of one cheque across multiple invoices/installments, allocation caps, duplicate-event/idempotency protection, transferred-cheque event traceability under D-122, and the rule that transfer does not settle supplier payable; only confirmed clearance does (D-127). Allocation across multiple obligations must not be confused with partial clearance of the cheque itself; partial-clearance behavior requires a separate product decision.
- Test bounced transferred cheques: supplier payable remains open without being re-increased; record the actual holder/location; reverse the asset transfer only if the cheque is physically returned to the store.
- Test closed-period behavior under D-115: ordinary edits/postings blocked; corrections/reversals linked to the original cheque and posted in the first open period with audit trail.
- Define the foundational double-entry event mapping and closed-period correction rules before finalizing sales, purchase and payment posting flows (D-028, D-066).
- Negative stock is disabled in Stage 1, with no user-facing enable switch. Later enablement requires the subsequent-receipt allocation, weighted-average reprocessing and closed-period correction algorithm to be specified and tested (D-009, P-002, D-116).

## Open questions that only the store or the market can answer (design section 8)
How the store works today, its POS model, how the product is offered to other stores, and rules for advertising SMS.
