-- Generic Stage 1 chart and event-role mapping templates (D-123).
-- This is versioned reference data only; it does not create store ledgers or activate a mapping.
-- No tax rate or tax treatment is assumed.

INSERT INTO chart_account_templates
(template_version,account_code,parent_account_code,name_fa,name_en,account_type,normal_balance,is_required)
VALUES
(1,'1000',NULL,'نقد و معادل نقد','Cash and cash equivalents','asset','debit',1),
(1,'1010','1000','صندوق‌ها','Cashboxes','asset','debit',1),
(1,'1020','1000','بانک‌ها','Bank accounts','asset','debit',1),
(1,'1030','1000','وجوه در راه کارت‌خوان','Card clearing','asset','debit',1),
(1,'1040','1000','چک‌های دریافتنی','Cheques receivable','asset','debit',1),
(1,'1050',NULL,'موجودی کالا','Inventory','asset','debit',1),
(1,'1100',NULL,'حساب‌های دریافتنی اشخاص','Accounts receivable','asset','debit',1),
(1,'1200',NULL,'پیش‌پرداخت به تأمین‌کنندگان','Supplier advances','asset','debit',1),
(1,'2000',NULL,'حساب‌های پرداختنی اشخاص','Accounts payable','liability','credit',1),
(1,'2010','2000','چک‌های پرداختنی','Cheques payable','liability','credit',1),
(1,'2020','2000','اضافه‌دریافت در انتظار تسویه','Overpayment pending','liability','credit',1),
(1,'3000',NULL,'سرمایه مالک','Owner equity','equity','credit',1),
(1,'4000',NULL,'درآمد فروش','Sales revenue','revenue','credit',1),
(1,'4010',NULL,'برگشت از فروش','Sales returns','contra_revenue','debit',1),
(1,'5000',NULL,'بهای تمام‌شده کالای فروش‌رفته','Cost of goods sold','expense','debit',1),
(1,'5100',NULL,'هزینه‌های عملیاتی','Operating expenses','expense','debit',1),
(1,'5200',NULL,'کارمزد بانکی و کارت‌خوان','Bank and card fees','expense','debit',1),
(1,'5300',NULL,'تعدیلات افزایشی موجودی','Inventory adjustment offset','revenue','credit',1);

INSERT INTO chart_mapping_templates
(template_version,event_type,line_role,account_code,debit_credit,is_required)
VALUES
(1,'document_finalized','sales_receivable','1100','debit',0),
(1,'document_finalized','sales_revenue','4000','credit',0),
(1,'document_finalized','sales_return_contra_revenue','4010','debit',0),
(1,'document_finalized','sales_cogs','5000','debit',0),
(1,'document_finalized','sales_inventory','1050','credit',0),
(1,'document_finalized','purchase_inventory','1050','debit',0),
(1,'document_finalized','purchase_payable','2000','credit',0),
(1,'document_finalized','purchase_cashbox','1010','credit',0),
(1,'document_finalized','purchase_bank','1020','credit',0),
(1,'document_finalized','positive_adjustment_inventory','1050','debit',0),
(1,'document_finalized','positive_adjustment_offset','5300','credit',0),
(1,'document_finalized','cash_expense_expense','5100','debit',0),
(1,'document_finalized','cash_expense_cashbox','1010','credit',0),
(1,'payment_confirmed','customer_receipt_cashbox','1010','debit',0),
(1,'payment_confirmed','customer_receipt_bank','1020','debit',0),
(1,'payment_confirmed','customer_receipt_card_clearing','1030','debit',0),
(1,'payment_confirmed','customer_receipt_cheque','1040','debit',0),
(1,'payment_confirmed','customer_receivable','1100','credit',0),
(1,'payment_confirmed','supplier_payable','2000','debit',0),
(1,'payment_confirmed','supplier_payment_cashbox','1010','credit',0),
(1,'payment_confirmed','supplier_payment_bank','1020','credit',0),
(1,'payment_confirmed','supplier_payment_cheque','2010','credit',0),
(1,'financial_transfer','card_clearing_credit','1030','credit',0),
(1,'financial_transfer','bank_deposit','1020','debit',0),
(1,'financial_transfer','card_fee','5200','debit',0),
(1,'cheque_status_changed','cheque_receivable','1040','debit',0),
(1,'cheque_status_changed','cheque_payable','2010','credit',0);
