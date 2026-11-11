-- Generic Stage 1 chart and event-role mapping templates, version 2 (D-006, D-007, D-114, D-123, D-127).
-- Complete immutable snapshot: do not combine rows from version 1 and version 2.
-- Version 1 remains in 0002_generic_chart_templates.sql for historical reproducibility.
-- No tax rate or tax treatment is assumed. Store bootstrap must review and activate its own mapping copy.

INSERT INTO chart_account_templates
(template_version,account_code,parent_account_code,name_fa,name_en,account_type,normal_balance,is_required)
VALUES
(2,'1000',NULL,'نقد و معادل نقد','Cash and cash equivalents','asset','debit',1),
(2,'1010','1000','صندوق‌ها','Cashboxes','asset','debit',1),
(2,'1020','1000','بانک‌ها','Bank accounts','asset','debit',1),
(2,'1030','1000','وجوه در راه کارت‌خوان','Card clearing','asset','debit',1),
(2,'1040','1000','چک‌های دریافتنی','Cheques receivable','asset','debit',1),
(2,'1050',NULL,'موجودی کالا','Inventory','asset','debit',1),
(2,'1060','1000','چک‌های واگذارشده در انتظار وصول','Transferred cheques awaiting collection','asset','debit',1),
(2,'1100',NULL,'حساب‌های دریافتنی اشخاص','Accounts receivable','asset','debit',1),
(2,'1200',NULL,'پیش‌پرداخت به تأمین‌کنندگان','Supplier advances','asset','debit',1),
(2,'2000',NULL,'حساب‌های پرداختنی اشخاص','Accounts payable','liability','credit',1),
(2,'2010','2000','چک‌های پرداختنی','Cheques payable','liability','credit',1),
(2,'2020','2000','اضافه‌دریافت در انتظار تسویه','Overpayment pending','liability','credit',1),
(2,'2030','2000','چک‌های دریافتی در انتظار تسویه مشتری','Received cheques pending customer settlement','liability','credit',1),
(2,'3000',NULL,'سرمایه مالک','Owner equity','equity','credit',1),
(2,'4000',NULL,'درآمد فروش','Sales revenue','revenue','credit',1),
(2,'4010',NULL,'برگشت از فروش','Sales returns','contra_revenue','debit',1),
(2,'5000',NULL,'بهای تمام‌شده کالای فروش‌رفته','Cost of goods sold','expense','debit',1),
(2,'5100',NULL,'هزینه‌های عملیاتی','Operating expenses','expense','debit',1),
(2,'5200',NULL,'کارمزد بانکی و کارت‌خوان','Bank and card fees','expense','debit',1),
(2,'5300',NULL,'تعدیلات افزایشی موجودی','Inventory adjustment offset','revenue','credit',1);

INSERT INTO chart_mapping_templates
(template_version,event_type,line_role,account_code,debit_credit,is_required)
VALUES
-- Ordinary sales, purchases, stock and cash expense roles.
(2,'document_finalized','sales_receivable','1100','debit',0),
(2,'document_finalized','sales_revenue','4000','credit',0),
(2,'document_finalized','sales_return_contra_revenue','4010','debit',0),
(2,'document_finalized','sales_cogs','5000','debit',0),
(2,'document_finalized','sales_inventory','1050','credit',0),
(2,'document_finalized','purchase_inventory','1050','debit',0),
(2,'document_finalized','purchase_payable','2000','credit',0),
(2,'document_finalized','purchase_cashbox','1010','credit',0),
(2,'document_finalized','purchase_bank','1020','credit',0),
(2,'document_finalized','positive_adjustment_inventory','1050','debit',0),
(2,'document_finalized','positive_adjustment_offset','5300','credit',0),
(2,'document_finalized','cash_expense_expense','5100','debit',0),
(2,'document_finalized','cash_expense_cashbox','1010','credit',0),

-- Non-cheque customer receipts and supplier payments.
(2,'payment_confirmed','customer_receipt_cashbox','1010','debit',0),
(2,'payment_confirmed','customer_receipt_bank','1020','debit',0),
(2,'payment_confirmed','customer_receipt_card_clearing','1030','debit',0),
(2,'payment_confirmed','customer_receivable','1100','credit',0),
(2,'payment_confirmed','supplier_payable','2000','debit',0),
(2,'payment_confirmed','supplier_payment_cashbox','1010','credit',0),
(2,'payment_confirmed','supplier_payment_bank','1020','credit',0),
(2,'payment_confirmed','supplier_payment_cheque','2010','credit',0),

-- Card-terminal settlement.
(2,'financial_transfer','card_clearing_credit','1030','credit',0),
(2,'financial_transfer','bank_deposit','1020','debit',0),
(2,'financial_transfer','card_fee','5200','debit',0),

-- D-006 policy A: customer receivable settles at cheque receipt.
(2,'cheque_received_policy_a','cheque_receivable','1040','debit',1),
(2,'cheque_received_policy_a','customer_receivable','1100','credit',1),

-- D-006 policy B: customer receivable remains open; use a credit-normal clearing liability.
(2,'cheque_received_policy_b','cheque_receivable','1040','debit',1),
(2,'cheque_received_policy_b','pending_customer_settlement','2030','credit',1),

-- Actual collection converts the cheque asset to bank; policy B also settles customer receivable.
(2,'cheque_collected','bank','1020','debit',1),
(2,'cheque_collected','cheque_receivable','1040','credit',1),
(2,'cheque_collected_policy_b','pending_customer_settlement','2030','debit',1),
(2,'cheque_collected_policy_b','customer_receivable','1100','credit',1),

-- Bounce before collection reverses only the entries previously posted under that policy.
(2,'cheque_bounced_pre_collection_policy_a','customer_receivable','1100','debit',1),
(2,'cheque_bounced_pre_collection_policy_a','cheque_receivable','1040','credit',1),
(2,'cheque_bounced_pre_collection_policy_b','pending_customer_settlement','2030','debit',1),
(2,'cheque_bounced_pre_collection_policy_b','cheque_receivable','1040','credit',1),

-- Reversal of an already recorded collection; policy-specific customer settlement reversal is separate.
(2,'cheque_collection_reversed','cheque_receivable','1040','debit',1),
(2,'cheque_collection_reversed','bank','1020','credit',1),
(2,'cheque_customer_settlement_reversed_policy_a','customer_receivable','1100','debit',1),
(2,'cheque_customer_settlement_reversed_policy_a','cheque_receivable','1040','credit',1),
(2,'cheque_customer_settlement_reversed_policy_b','customer_receivable','1100','debit',1),
(2,'cheque_customer_settlement_reversed_policy_b','pending_customer_settlement','2030','credit',1),

-- D-127: transfer is an asset reclassification, not a supplier payment.
(2,'cheque_transferred_to_supplier','transferred_cheque_asset','1060','debit',1),
(2,'cheque_transferred_to_supplier','cheque_receivable','1040','credit',1),
(2,'transferred_cheque_collected','supplier_payable','2000','debit',1),
(2,'transferred_cheque_collected','transferred_cheque_asset','1060','credit',1),
(2,'transferred_cheque_collected_policy_b','pending_customer_settlement','2030','debit',1),
(2,'transferred_cheque_collected_policy_b','customer_receivable','1100','credit',1),
(2,'transferred_cheque_returned_to_store','cheque_receivable','1040','debit',1),
(2,'transferred_cheque_returned_to_store','transferred_cheque_asset','1060','credit',1);

-- Deliberately no mapping is provided for a transferred cheque bouncing while still held by
-- the supplier: D-127 leaves the customer-receivable counter-account dependent on legal/recourse
-- status. Posting that event must remain fail-closed until an owner-approved mapping is added.
-- Partial cheque clearance is not included.
