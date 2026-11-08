-- Migration 0002: WAC valuation, payment instruments, custody accounts and double-entry ledger.
CREATE TABLE stock_cost_pools (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  pool_key TEXT NOT NULL DEFAULT 'store-wide',
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,pool_key),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX ux_one_active_store_cost_pool ON stock_cost_pools(store_id) WHERE is_active=1;

CREATE TABLE stock_cost_events (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  cost_pool_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  event_type TEXT NOT NULL CHECK(event_type IN ('purchase_receipt','sale_issue','sales_return','supplier_return','positive_adjustment','negative_adjustment','landed_cost_adjustment','reversal','opening_value','controlled_adjustment')),
  quantity_delta INTEGER NOT NULL CHECK(typeof(quantity_delta)='integer'),
  value_delta_rial INTEGER NOT NULL CHECK(typeof(value_delta_rial)='integer'),
  effective_jy INTEGER NOT NULL CHECK(effective_jy>0),
  effective_jm INTEGER NOT NULL CHECK(effective_jm BETWEEN 1 AND 12),
  effective_jd INTEGER NOT NULL CHECK(effective_jd BETWEEN 1 AND 31),
  stable_posting_sequence INTEGER NOT NULL CHECK(typeof(stable_posting_sequence)='integer' AND stable_posting_sequence>0),
  algorithm_version TEXT NOT NULL,
  reverses_cost_event_id TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,cost_pool_id,product_id,stable_posting_sequence),
  FOREIGN KEY(store_id,cost_pool_id) REFERENCES stock_cost_pools(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,reverses_cost_event_id) REFERENCES stock_cost_events(store_id,id) ON DELETE RESTRICT
);
CREATE INDEX ix_stock_cost_events_replay ON stock_cost_events(store_id,cost_pool_id,product_id,effective_jy,effective_jm,effective_jd,stable_posting_sequence);

CREATE TABLE cost_recalculation_runs (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  cost_pool_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  status TEXT NOT NULL CHECK(status IN ('staging','previewed','approved','published','rejected','stale','failed')),
  from_effective_jy INTEGER NOT NULL,
  from_effective_jm INTEGER NOT NULL CHECK(from_effective_jm BETWEEN 1 AND 12),
  from_effective_jd INTEGER NOT NULL CHECK(from_effective_jd BETWEEN 1 AND 31),
  input_checksum TEXT NOT NULL,
  algorithm_version TEXT NOT NULL,
  preview_json TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  completed_at_utc_us INTEGER,
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,cost_pool_id) REFERENCES stock_cost_pools(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE stock_cost_snapshots (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  cost_pool_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  through_cost_event_id TEXT NOT NULL,
  recalculation_run_id TEXT,
  quantity_on_hand INTEGER NOT NULL CHECK(typeof(quantity_on_hand)='integer' AND quantity_on_hand>=0),
  inventory_value_rial INTEGER NOT NULL CHECK(typeof(inventory_value_rial)='integer' AND inventory_value_rial>=0),
  average_cost_numerator INTEGER NOT NULL CHECK(typeof(average_cost_numerator)='integer' AND average_cost_numerator>=0),
  average_cost_denominator INTEGER NOT NULL CHECK(typeof(average_cost_denominator)='integer' AND average_cost_denominator>0),
  algorithm_version TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,cost_pool_id) REFERENCES stock_cost_pools(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,through_cost_event_id) REFERENCES stock_cost_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,recalculation_run_id) REFERENCES cost_recalculation_runs(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE ledger_accounts (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  parent_account_id TEXT,
  account_code TEXT NOT NULL,
  name TEXT NOT NULL,
  account_type TEXT NOT NULL CHECK(account_type IN ('asset','liability','equity','revenue','expense','contra_asset','contra_revenue')),
  normal_balance TEXT NOT NULL CHECK(normal_balance IN ('debit','credit')),
  is_system INTEGER NOT NULL DEFAULT 0 CHECK(is_system IN (0,1)),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  version INTEGER NOT NULL DEFAULT 1 CHECK(version>0),
  UNIQUE(store_id,id),
  UNIQUE(store_id,account_code),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,parent_account_id) REFERENCES ledger_accounts(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE account_mapping_versions (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  version_no INTEGER NOT NULL CHECK(version_no>0),
  effective_jy INTEGER NOT NULL CHECK(effective_jy>0),
  effective_jm INTEGER NOT NULL CHECK(effective_jm BETWEEN 1 AND 12),
  effective_jd INTEGER NOT NULL CHECK(effective_jd BETWEEN 1 AND 31),
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','active','retired')),
  approved_at_utc_us INTEGER,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,version_no),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);

CREATE TABLE account_mappings (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  mapping_version_id TEXT NOT NULL,
  event_type TEXT NOT NULL,
  line_role TEXT NOT NULL,
  ledger_account_id TEXT NOT NULL,
  debit_credit TEXT NOT NULL CHECK(debit_credit IN ('debit','credit')),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,mapping_version_id,event_type,line_role),
  FOREIGN KEY(store_id,mapping_version_id) REFERENCES account_mapping_versions(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,ledger_account_id) REFERENCES ledger_accounts(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE financial_accounts (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  ledger_account_id TEXT,
  account_code TEXT NOT NULL,
  display_name TEXT NOT NULL,
  account_kind TEXT NOT NULL CHECK(account_kind IN ('cashbox','bank','card_clearing','cheques_receivable','cheques_payable','in_transit','person_credit','supplier_advance','overpayment_liability','other_clearing')),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  updated_at_utc_us INTEGER NOT NULL CHECK(typeof(updated_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,account_code),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,ledger_account_id) REFERENCES ledger_accounts(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE cashboxes (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  financial_account_id TEXT NOT NULL,
  name TEXT NOT NULL,
  is_default INTEGER NOT NULL DEFAULT 0 CHECK(is_default IN (0,1)),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,financial_account_id),
  FOREIGN KEY(store_id,financial_account_id) REFERENCES financial_accounts(store_id,id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX ux_cashbox_default ON cashboxes(store_id) WHERE is_default=1 AND is_active=1;

CREATE TABLE bank_accounts (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  financial_account_id TEXT NOT NULL,
  bank_name TEXT NOT NULL,
  account_holder TEXT,
  account_reference_ciphertext TEXT,
  iban_ciphertext TEXT,
  last_four TEXT CHECK(last_four IS NULL OR length(last_four)<=4),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,financial_account_id),
  FOREIGN KEY(store_id,financial_account_id) REFERENCES financial_accounts(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE card_terminals (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  clearing_financial_account_id TEXT NOT NULL,
  destination_bank_account_id TEXT,
  terminal_name TEXT NOT NULL,
  terminal_reference TEXT,
  merchant_reference TEXT,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0,1)),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,clearing_financial_account_id) REFERENCES financial_accounts(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,destination_bank_account_id) REFERENCES bank_accounts(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE obligations (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  person_id TEXT NOT NULL,
  document_id TEXT,
  obligation_kind TEXT NOT NULL CHECK(obligation_kind IN ('receivable','payable','installment','person_credit','supplier_advance','overpayment_pending')),
  direction TEXT NOT NULL CHECK(direction IN ('person_owes_store','store_owes_person')),
  original_amount_rial INTEGER NOT NULL CHECK(typeof(original_amount_rial)='integer' AND original_amount_rial>=0),
  due_jy INTEGER,
  due_jm INTEGER,
  due_jd INTEGER,
  status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open','settled','reversed','cancelled')),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  CHECK((due_jy IS NULL AND due_jm IS NULL AND due_jd IS NULL) OR (due_jy>0 AND due_jm BETWEEN 1 AND 12 AND due_jd BETWEEN 1 AND 31))
);

CREATE TABLE installments (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  obligation_id TEXT NOT NULL,
  installment_no INTEGER NOT NULL CHECK(installment_no>0),
  due_jy INTEGER NOT NULL CHECK(due_jy>0),
  due_jm INTEGER NOT NULL CHECK(due_jm BETWEEN 1 AND 12),
  due_jd INTEGER NOT NULL CHECK(due_jd BETWEEN 1 AND 31),
  amount_rial INTEGER NOT NULL CHECK(typeof(amount_rial)='integer' AND amount_rial>=0),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,obligation_id,installment_no),
  FOREIGN KEY(store_id,obligation_id) REFERENCES obligations(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE payments (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_id TEXT,
  person_id TEXT,
  direction TEXT NOT NULL CHECK(direction IN ('in','out')),
  payment_jy INTEGER NOT NULL CHECK(payment_jy>0),
  payment_jm INTEGER NOT NULL CHECK(payment_jm BETWEEN 1 AND 12),
  payment_jd INTEGER NOT NULL CHECK(payment_jd BETWEEN 1 AND 31),
  amount_rial INTEGER NOT NULL CHECK(typeof(amount_rial)='integer' AND amount_rial>0),
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','confirmed','reversed')),
  idempotency_key TEXT NOT NULL,
  payload_hash TEXT NOT NULL,
  confirmed_event_id TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,idempotency_key),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE payment_components (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  payment_id TEXT NOT NULL,
  line_no INTEGER NOT NULL CHECK(line_no>0),
  instrument_type TEXT NOT NULL CHECK(instrument_type IN ('cash','card_terminal','bank_transfer','cheque','credit','other')),
  financial_account_id TEXT NOT NULL,
  card_terminal_id TEXT,
  cheque_id TEXT,
  amount_rial INTEGER NOT NULL CHECK(typeof(amount_rial)='integer' AND amount_rial>0),
  instrument_reference TEXT,
  status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','confirmed','reversed')),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,payment_id,line_no),
  FOREIGN KEY(store_id,payment_id) REFERENCES payments(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,financial_account_id) REFERENCES financial_accounts(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,card_terminal_id) REFERENCES card_terminals(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE cheques (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  direction TEXT NOT NULL CHECK(direction IN ('received','issued')),
  person_id TEXT NOT NULL,
  source_payment_component_id TEXT,
  cheque_number TEXT NOT NULL,
  bank_name TEXT NOT NULL,
  amount_rial INTEGER NOT NULL CHECK(typeof(amount_rial)='integer' AND amount_rial>0),
  issue_jy INTEGER,
  issue_jm INTEGER,
  issue_jd INTEGER,
  due_jy INTEGER NOT NULL CHECK(due_jy>0),
  due_jm INTEGER NOT NULL CHECK(due_jm BETWEEN 1 AND 12),
  due_jd INTEGER NOT NULL CHECK(due_jd BETWEEN 1 AND 31),
  status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','issued','delivered','deposited','collected','bounced','returned','cancelled','replaced')),
  replacement_for_cheque_id TEXT,
  notes TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,direction,cheque_number,bank_name),
  FOREIGN KEY(store_id,person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,source_payment_component_id) REFERENCES payment_components(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,replacement_for_cheque_id) REFERENCES cheques(store_id,id) ON DELETE RESTRICT,
  CHECK((issue_jy IS NULL AND issue_jm IS NULL AND issue_jd IS NULL) OR (issue_jy>0 AND issue_jm BETWEEN 1 AND 12 AND issue_jd BETWEEN 1 AND 31))
);

CREATE TABLE cheque_events (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  cheque_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  event_type TEXT NOT NULL CHECK(event_type IN ('created','delivered','deposited','collected','bounced','returned','cancelled','replaced')),
  event_jy INTEGER NOT NULL CHECK(event_jy>0),
  event_jm INTEGER NOT NULL CHECK(event_jm BETWEEN 1 AND 12),
  event_jd INTEGER NOT NULL CHECK(event_jd BETWEEN 1 AND 31),
  reason TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,cheque_id) REFERENCES cheques(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE payment_allocations (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  payment_component_id TEXT NOT NULL,
  obligation_id TEXT NOT NULL,
  installment_id TEXT,
  amount_rial INTEGER NOT NULL CHECK(typeof(amount_rial)='integer' AND amount_rial>0),
  allocation_order INTEGER NOT NULL CHECK(allocation_order>0),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,payment_component_id,obligation_id,installment_id),
  FOREIGN KEY(store_id,payment_component_id) REFERENCES payment_components(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,obligation_id) REFERENCES obligations(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,installment_id) REFERENCES installments(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE payment_settlement_events (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  payment_component_id TEXT NOT NULL,
  from_financial_account_id TEXT NOT NULL,
  to_financial_account_id TEXT NOT NULL,
  amount_rial INTEGER NOT NULL CHECK(typeof(amount_rial)='integer' AND amount_rial>0),
  settlement_jy INTEGER NOT NULL CHECK(settlement_jy>0),
  settlement_jm INTEGER NOT NULL CHECK(settlement_jm BETWEEN 1 AND 12),
  settlement_jd INTEGER NOT NULL CHECK(settlement_jd BETWEEN 1 AND 31),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,payment_component_id) REFERENCES payment_components(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,from_financial_account_id) REFERENCES financial_accounts(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,to_financial_account_id) REFERENCES financial_accounts(store_id,id) ON DELETE RESTRICT,
  CHECK(from_financial_account_id<>to_financial_account_id)
);

CREATE TABLE financial_account_movements (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  financial_account_id TEXT NOT NULL,
  payment_component_id TEXT,
  settlement_event_id TEXT,
  amount_delta_rial INTEGER NOT NULL CHECK(typeof(amount_delta_rial)='integer' AND amount_delta_rial<>0),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,financial_account_id) REFERENCES financial_accounts(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,payment_component_id) REFERENCES payment_components(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,settlement_event_id) REFERENCES payment_settlement_events(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE person_ledger_entries (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  person_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  obligation_id TEXT,
  debit_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(debit_rial)='integer' AND debit_rial>=0),
  credit_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(credit_rial)='integer' AND credit_rial>=0),
  effective_jy INTEGER NOT NULL CHECK(effective_jy>0),
  effective_jm INTEGER NOT NULL CHECK(effective_jm BETWEEN 1 AND 12),
  effective_jd INTEGER NOT NULL CHECK(effective_jd BETWEEN 1 AND 31),
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,obligation_id) REFERENCES obligations(store_id,id) ON DELETE RESTRICT,
  CHECK((debit_rial>0 AND credit_rial=0) OR (credit_rial>0 AND debit_rial=0))
);

CREATE TABLE journal_entries (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  financial_period_id TEXT NOT NULL,
  mapping_version_id TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','posted','reversed')),
  posted_at_utc_us INTEGER,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,business_event_id),
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,financial_period_id) REFERENCES financial_periods(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,mapping_version_id) REFERENCES account_mapping_versions(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE journal_lines (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  journal_entry_id TEXT NOT NULL,
  line_no INTEGER NOT NULL CHECK(line_no>0),
  ledger_account_id TEXT NOT NULL,
  financial_account_id TEXT,
  person_id TEXT,
  obligation_id TEXT,
  debit_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(debit_rial)='integer' AND debit_rial>=0),
  credit_rial INTEGER NOT NULL DEFAULT 0 CHECK(typeof(credit_rial)='integer' AND credit_rial>=0),
  memo TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,journal_entry_id,line_no),
  FOREIGN KEY(store_id,journal_entry_id) REFERENCES journal_entries(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,ledger_account_id) REFERENCES ledger_accounts(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,financial_account_id) REFERENCES financial_accounts(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,obligation_id) REFERENCES obligations(store_id,id) ON DELETE RESTRICT,
  CHECK((debit_rial>0 AND credit_rial=0) OR (credit_rial>0 AND debit_rial=0))
);

CREATE TABLE audit_events (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  action TEXT NOT NULL,
  actor_id TEXT,
  reason TEXT,
  before_json TEXT,
  after_json TEXT,
  recorded_at_utc_us INTEGER NOT NULL CHECK(typeof(recorded_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT
);

CREATE TABLE document_attachments (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_id TEXT NOT NULL,
  attachment_id TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  UNIQUE(store_id,id),
  UNIQUE(store_id,document_id,attachment_id),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT
);
CREATE TABLE attachments (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  storage_key TEXT NOT NULL,
  media_type TEXT NOT NULL,
  byte_size INTEGER NOT NULL CHECK(typeof(byte_size)='integer' AND byte_size>=0),
  sha256 TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,storage_key),
  FOREIGN KEY(store_id) REFERENCES stores(id) ON DELETE RESTRICT
);
CREATE TABLE product_attachments (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  product_id TEXT NOT NULL,
  attachment_id TEXT NOT NULL,
  is_primary INTEGER NOT NULL DEFAULT 0 CHECK(is_primary IN (0,1)),
  sort_order INTEGER NOT NULL DEFAULT 0,
  UNIQUE(store_id,id),
  UNIQUE(store_id,product_id,attachment_id),
  FOREIGN KEY(store_id,product_id) REFERENCES products(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,attachment_id) REFERENCES attachments(store_id,id) ON DELETE RESTRICT
);
CREATE TABLE person_attachments (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  person_id TEXT NOT NULL,
  attachment_id TEXT NOT NULL,
  UNIQUE(store_id,id),
  UNIQUE(store_id,person_id,attachment_id),
  FOREIGN KEY(store_id,person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,attachment_id) REFERENCES attachments(store_id,id) ON DELETE RESTRICT
);
CREATE TABLE cheque_attachments (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  cheque_id TEXT NOT NULL,
  attachment_id TEXT NOT NULL,
  UNIQUE(store_id,id),
  UNIQUE(store_id,cheque_id,attachment_id),
  FOREIGN KEY(store_id,cheque_id) REFERENCES cheques(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,attachment_id) REFERENCES attachments(store_id,id) ON DELETE RESTRICT
);
