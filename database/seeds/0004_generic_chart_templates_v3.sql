-- Generic Stage 1 chart and event-role mapping templates, version 3
-- (D-006, D-007, D-114, D-123, D-127, D-165).
-- Complete immutable snapshot: do not combine rows from different template
-- versions. Version 2 remains in 0003_generic_chart_templates_v2.sql and
-- version 1 in 0002_generic_chart_templates.sql for historical reproducibility.
-- Version 3 preserves every valid version-2 row and adds, per D-165:
--   * account 3010 «مانده افتتاحیه» — dedicated opening-balance equity account,
--     separate from owner equity 3000 (equity, credit normal balance);
--   * the two opening_balance event mappings with their required line roles:
--       customer opening receivable: debit 1100 / credit 3010;
--       supplier opening payable:    debit 3010 / credit 2000;
--   * the linked, auditable reversal roles for the D-115 correction path
--     (document_reversed), required to reverse a posted opening balance
--     without ever mutating the original posting.
-- No tax rate or tax treatment is assumed. Store bootstrap copies the latest
-- template version into its own rows; activation stays an explicit, audited
-- store-specific action (D-123, migration 0019 guards).

INSERT INTO chart_account_templates
(template_version,account_code,parent_account_code,name_fa,name_en,account_type,normal_balance,is_required)
VALUES
(3,'1000',NULL,'نقد و معادل نقد','Cash and cash equivalents','asset','debit',1),
(3,'1010','1000','صندوق‌ها','Cashboxes','asset','debit',1),
(3,'1020','1000','بانک‌ها','Bank accounts','asset','debit',1),
(3,'1030','1000','وجوه در راه کارت‌خوان','Card clearing','asset','debit',1),
(3,'1040','1000','چک‌های دریافتنی','Cheques receivable','asset','debit',1),
(3,'1050',NULL,'موجودی کالا','Inventory','asset','debit',1),
(3,'1060','1000','چک‌های واگذارشده در انتظار وصول','Transferred cheques awaiting collection','asset','debit',1),
(3,'1100',NULL,'حساب‌های دریافتنی اشخاص','Accounts receivable','asset','debit',1),
(3,'1200',NULL,'پیش‌پرداخت به تأمین‌کنندگان','Supplier advances','asset','debit',1),
(3,'2000',NULL,'حساب‌های پرداختنی اشخاص','Accounts payable','liability','credit',1),
(3,'2010','2000','چک‌های پرداختنی','Cheques payable','liability','credit',1),
(3,'2020','2000','اضافه‌دریافت در انتظار تسویه','Overpayment pending','liability','credit',1),
(3,'2030','2000','چک‌های دریافتی در انتظار تسویه مشتری','Received cheques pending customer settlement','liability','credit',1),
(3,'3000',NULL,'سرمایه مالک','Owner equity','equity','credit',1),
(3,'3010',NULL,'مانده افتتاحیه','Opening balance','equity','credit',1),
(3,'4000',NULL,'درآمد فروش','Sales revenue','revenue','credit',1),
(3,'4010',NULL,'برگشت از فروش','Sales returns','contra_revenue','debit',1),
(3,'5000',NULL,'بهای تمام‌شده کالای فروش‌رفته','Cost of goods sold','expense','debit',1),
(3,'5100',NULL,'هزینه‌های عملیاتی','Operating expenses','expense','debit',1),
(3,'5200',NULL,'کارمزد بانکی و کارت‌خوان','Bank and card fees','expense','debit',1),
(3,'5300',NULL,'تعدیلات افزایشی موجودی','Inventory adjustment offset','revenue','credit',1);

INSERT INTO chart_mapping_templates
(template_version,event_type,line_role,account_code,debit_credit,is_required)
VALUES
-- Ordinary sales, purchases, stock and cash expense roles.
(3,'document_finalized','sales_receivable','1100','debit',0),
(3,'document_finalized','sales_revenue','4000','credit',0),
(3,'document_finalized','sales_return_contra_revenue','4010','debit',0),
(3,'document_finalized','sales_cogs','5000','debit',0),
(3,'document_finalized','sales_inventory','1050','credit',0),
(3,'document_finalized','purchase_inventory','1050','debit',0),
(3,'document_finalized','purchase_payable','2000','credit',0),
(3,'document_finalized','purchase_cashbox','1010','credit',0),
(3,'document_finalized','purchase_bank','1020','credit',0),
(3,'document_finalized','positive_adjustment_inventory','1050','debit',0),
(3,'document_finalized','positive_adjustment_offset','5300','credit',0),
(3,'document_finalized','cash_expense_expense','5100','debit',0),
(3,'document_finalized','cash_expense_cashbox','1010','credit',0),
-- D-165: the line roles an opening_balance document's FINALIZATION journal
-- uses (the source event is business_events.event_type 'opening_balance';
-- the posted journal attaches to the document_finalized event per the
-- migration 0008/0009 finalization-link guards).
(3,'document_finalized','customer_opening_receivable','1100','debit',0),
(3,'document_finalized','opening_balance_equity_credit','3010','credit',0),
(3,'document_finalized','opening_balance_equity_debit','3010','debit',0),
(3,'document_finalized','supplier_opening_payable','2000','credit',0),

-- Non-cheque customer receipts and supplier payments.
(3,'payment_confirmed','customer_receipt_cashbox','1010','debit',0),
(3,'payment_confirmed','customer_receipt_bank','1020','debit',0),
(3,'payment_confirmed','customer_receipt_card_clearing','1030','debit',0),
(3,'payment_confirmed','customer_receivable','1100','credit',0),
(3,'payment_confirmed','supplier_payable','2000','debit',0),
(3,'payment_confirmed','supplier_payment_cashbox','1010','credit',0),
(3,'payment_confirmed','supplier_payment_bank','1020','credit',0),
(3,'payment_confirmed','supplier_payment_cheque','2010','credit',0),

-- Card-terminal settlement.
(3,'financial_transfer','card_clearing_credit','1030','credit',0),
(3,'financial_transfer','bank_deposit','1020','debit',0),
(3,'financial_transfer','card_fee','5200','debit',0),

-- D-006 policy A: customer receivable settles at cheque receipt.
(3,'cheque_received_policy_a','cheque_receivable','1040','debit',1),
(3,'cheque_received_policy_a','customer_receivable','1100','credit',1),

-- D-006 policy B: customer receivable remains open; use a credit-normal clearing liability.
(3,'cheque_received_policy_b','cheque_receivable','1040','debit',1),
(3,'cheque_received_policy_b','pending_customer_settlement','2030','credit',1),

-- Actual collection converts the cheque asset to bank; policy B also settles customer receivable.
(3,'cheque_collected','bank','1020','debit',1),
(3,'cheque_collected','cheque_receivable','1040','credit',1),
(3,'cheque_collected_policy_b','pending_customer_settlement','2030','debit',1),
(3,'cheque_collected_policy_b','customer_receivable','1100','credit',1),

-- Bounce before collection reverses only the entries previously posted under that policy.
(3,'cheque_bounced_pre_collection_policy_a','customer_receivable','1100','debit',1),
(3,'cheque_bounced_pre_collection_policy_a','cheque_receivable','1040','credit',1),
(3,'cheque_bounced_pre_collection_policy_b','pending_customer_settlement','2030','debit',1),
(3,'cheque_bounced_pre_collection_policy_b','cheque_receivable','1040','credit',1),

-- Reversal of an already recorded collection; policy-specific customer settlement reversal is separate.
(3,'cheque_collection_reversed','cheque_receivable','1040','debit',1),
(3,'cheque_collection_reversed','bank','1020','credit',1),
(3,'cheque_customer_settlement_reversed_policy_a','customer_receivable','1100','debit',1),
(3,'cheque_customer_settlement_reversed_policy_a','cheque_receivable','1040','credit',1),
(3,'cheque_customer_settlement_reversed_policy_b','customer_receivable','1100','debit',1),
(3,'cheque_customer_settlement_reversed_policy_b','pending_customer_settlement','2030','credit',1),

-- D-127: transfer is an asset reclassification, not a supplier payment.
(3,'cheque_transferred_to_supplier','transferred_cheque_asset','1060','debit',1),
(3,'cheque_transferred_to_supplier','cheque_receivable','1040','credit',1),
(3,'transferred_cheque_collected','supplier_payable','2000','debit',1),
(3,'transferred_cheque_collected','transferred_cheque_asset','1060','credit',1),
(3,'transferred_cheque_collected_policy_b','pending_customer_settlement','2030','debit',1),
(3,'transferred_cheque_collected_policy_b','customer_receivable','1100','credit',1),
(3,'transferred_cheque_returned_to_store','cheque_receivable','1040','debit',1),
(3,'transferred_cheque_returned_to_store','transferred_cheque_asset','1060','credit',1),

-- D-165: the two opening_balance mappings and their required line roles.
-- A customer opening receivable debits 1100 and credits the dedicated
-- opening-balance equity account 3010; a supplier opening payable debits 3010
-- and credits 2000. The equity role has one variant per side because the two
-- postings sit on opposite sides of the same account; a journal uses exactly
-- one direction pair per person-role.
(3,'opening_balance','customer_opening_receivable','1100','debit',1),
(3,'opening_balance','opening_balance_equity_credit','3010','credit',1),
(3,'opening_balance','opening_balance_equity_debit','3010','debit',1),
(3,'opening_balance','supplier_opening_payable','2000','credit',1),

-- D-165 clause 13 / D-115: a posted opening balance is corrected only through
-- a linked, auditable reversal event (business_events.event_type
-- 'document_reversed' with reverses_event_id set) that posts the exact
-- opposite lines in a valid open period. is_required=0 because a
-- document_reversed journal for other event kinds does not use these roles.
(3,'document_reversed','customer_opening_receivable_reversal','1100','credit',0),
(3,'document_reversed','opening_balance_equity_reversal_debit','3010','debit',0),
(3,'document_reversed','opening_balance_equity_reversal_credit','3010','credit',0),
(3,'document_reversed','supplier_opening_payable_reversal','2000','debit',0);

-- Deliberately no mapping is provided for a transferred cheque bouncing while still held by
-- the supplier: D-127 leaves the customer-receivable counter-account dependent on legal/recourse
-- status. Posting that event must remain fail-closed until an owner-approved mapping is added.
-- Partial cheque clearance is not included.
