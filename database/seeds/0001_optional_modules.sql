-- Optional feature catalog. Store-specific enablement is recorded in store_modules.
INSERT OR IGNORE INTO modules(id,module_key,name_fa,stage) VALUES
 ('module-cheques','cheques','مدیریت چک',1),
 ('module-installments','installments','فروش اقساطی',1),
 ('module-full-expenses','full_expenses','مدیریت کامل هزینه‌ها',2),
 ('module-pricing-formulas','pricing_formulas','فرمول‌های قیمت‌گذاری',2),
 ('module-bank-reconciliation','bank_reconciliation','مغایرت‌گیری بانکی',2);
