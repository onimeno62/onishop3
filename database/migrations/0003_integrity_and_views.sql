-- Migration 0003: database-enforced lifecycle, ledger integrity, non-negative stock and derived views.

CREATE INDEX ix_documents_date ON documents(store_id,document_type,document_jy,document_jm,document_jd);
CREATE INDEX ix_documents_person ON documents(store_id,person_id,document_type,status);
CREATE INDEX ix_document_lines_document ON document_lines(store_id,document_id,line_no);
CREATE INDEX ix_business_events_document ON business_events(store_id,document_id,recorded_at_utc_us);
CREATE INDEX ix_stock_movements_balance ON stock_movements(store_id,product_id,warehouse_id);
CREATE INDEX ix_origin_allocations_layer ON inventory_origin_allocations(store_id,origin_layer_id,allocation_type);
CREATE INDEX ix_payments_person_date ON payments(store_id,person_id,payment_jy,payment_jm,payment_jd);
CREATE INDEX ix_obligations_person_status ON obligations(store_id,person_id,status);
CREATE INDEX ix_installments_due ON installments(store_id,due_jy,due_jm,due_jd);
CREATE INDEX ix_journal_lines_account ON journal_lines(store_id,ledger_account_id);
CREATE INDEX ix_financial_movements_account ON financial_account_movements(store_id,financial_account_id);
CREATE INDEX ix_person_ledger_person_date ON person_ledger_entries(store_id,person_id,effective_jy,effective_jm,effective_jd);

CREATE TRIGGER trg_document_finalize_requires_event
BEFORE UPDATE OF status ON documents
WHEN OLD.status='draft' AND NEW.status='finalized'
BEGIN
  SELECT CASE WHEN NEW.final_number IS NULL OR length(trim(NEW.final_number))=0
    THEN RAISE(ABORT,'finalized document requires final_number') END;
  SELECT CASE WHEN NEW.finalized_event_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM business_events e
    WHERE e.store_id=NEW.store_id AND e.id=NEW.finalized_event_id
      AND e.document_id=NEW.id AND e.event_type='document_finalized'
  ) THEN RAISE(ABORT,'finalized document requires matching business event') END;
END;

CREATE TRIGGER trg_document_finalized_immutable_update
BEFORE UPDATE ON documents
WHEN OLD.status='finalized'
BEGIN SELECT RAISE(ABORT,'finalized documents are immutable; use reversal/correction'); END;
CREATE TRIGGER trg_document_finalized_immutable_delete
BEFORE DELETE ON documents
WHEN OLD.status='finalized'
BEGIN SELECT RAISE(ABORT,'finalized documents cannot be deleted'); END;

CREATE TRIGGER trg_document_line_finalized_immutable_update
BEFORE UPDATE ON document_lines
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'lines of finalized documents are immutable'); END;
CREATE TRIGGER trg_document_line_finalized_immutable_delete
BEFORE DELETE ON document_lines
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'lines of finalized documents cannot be deleted'); END;

CREATE TRIGGER trg_business_events_append_only_update
BEFORE UPDATE ON business_events BEGIN SELECT RAISE(ABORT,'business events are append-only'); END;
CREATE TRIGGER trg_business_events_append_only_delete
BEFORE DELETE ON business_events BEGIN SELECT RAISE(ABORT,'business events are append-only'); END;

CREATE TRIGGER trg_stock_movement_event_finalized
BEFORE INSERT ON stock_movements
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e
    WHERE e.store_id=NEW.store_id AND e.id=NEW.business_event_id
      AND (e.document_id IS NULL OR EXISTS (
        SELECT 1 FROM documents d WHERE d.store_id=e.store_id AND d.id=e.document_id AND d.status='finalized'
      ))
  ) THEN RAISE(ABORT,'stock movement requires finalized business event') END;
  SELECT CASE WHEN (NEW.movement_type IN ('opening_in','purchase_in','sales_return_in','transfer_in','adjustment_in') AND NEW.quantity_delta<=0)
       OR (NEW.movement_type IN ('sale_out','supplier_return_out','transfer_out','adjustment_out') AND NEW.quantity_delta>=0)
    THEN RAISE(ABORT,'stock movement sign does not match movement_type') END;
  SELECT CASE WHEN (
    COALESCE((SELECT SUM(quantity_delta) FROM stock_movements
      WHERE store_id=NEW.store_id AND product_id=NEW.product_id AND warehouse_id=NEW.warehouse_id),0)
    + NEW.quantity_delta
  ) < 0 THEN RAISE(ABORT,'negative stock is disabled in Stage 1') END;
END;
CREATE TRIGGER trg_stock_movements_append_only_update
BEFORE UPDATE ON stock_movements BEGIN SELECT RAISE(ABORT,'stock movements are append-only'); END;
CREATE TRIGGER trg_stock_movements_append_only_delete
BEFORE DELETE ON stock_movements BEGIN SELECT RAISE(ABORT,'stock movements are append-only'); END;

CREATE TRIGGER trg_origin_layer_source_valid
BEFORE INSERT ON inventory_origin_layers
BEGIN
  SELECT CASE WHEN NEW.origin_kind='purchase' AND NOT EXISTS (
    SELECT 1 FROM document_lines dl JOIN documents d
      ON d.store_id=dl.store_id AND d.id=dl.document_id
    WHERE dl.store_id=NEW.store_id AND dl.id=NEW.purchase_document_line_id
      AND d.document_type='purchase' AND d.status='finalized'
  ) THEN RAISE(ABORT,'purchase origin must reference a finalized purchase line') END;
  SELECT CASE WHEN NEW.origin_kind<>'purchase' AND NEW.purchase_document_line_id IS NOT NULL
    THEN RAISE(ABORT,'non-purchase origin cannot be supplier-returnable') END;
END;

CREATE TRIGGER trg_origin_allocation_valid
BEFORE INSERT ON inventory_origin_allocations
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM inventory_origin_layers l JOIN stock_movements m
      ON m.store_id=l.store_id AND m.id=NEW.stock_movement_id
    WHERE l.store_id=NEW.store_id AND l.id=NEW.origin_layer_id
      AND l.product_id=m.product_id
  ) THEN RAISE(ABORT,'origin allocation product/store mismatch') END;
  SELECT CASE WHEN NEW.allocation_type='supplier_return' AND NOT EXISTS (
    SELECT 1 FROM inventory_origin_layers l
    WHERE l.store_id=NEW.store_id AND l.id=NEW.origin_layer_id
      AND l.origin_kind='purchase' AND l.purchase_document_line_id IS NOT NULL
  ) THEN RAISE(ABORT,'only original purchase quantities are supplier-returnable') END;
  SELECT CASE WHEN NEW.allocation_type='sales_return_restore' AND (
    NEW.related_allocation_id IS NULL OR NOT EXISTS (
      SELECT 1 FROM inventory_origin_allocations a
      WHERE a.store_id=NEW.store_id AND a.id=NEW.related_allocation_id
        AND a.origin_layer_id=NEW.origin_layer_id AND a.allocation_type='consumption'
    )
  ) THEN RAISE(ABORT,'sales return must restore an original consumption allocation') END;
  SELECT CASE WHEN NEW.allocation_type IN ('consumption','supplier_return') AND (
    COALESCE((SELECT SUM(CASE allocation_type
      WHEN 'consumption' THEN quantity
      WHEN 'supplier_return' THEN quantity
      WHEN 'sales_return_restore' THEN -quantity
      ELSE 0 END)
      FROM inventory_origin_allocations
      WHERE store_id=NEW.store_id AND origin_layer_id=NEW.origin_layer_id),0)
    + NEW.quantity
  ) > (SELECT received_quantity FROM inventory_origin_layers
       WHERE store_id=NEW.store_id AND id=NEW.origin_layer_id)
    THEN RAISE(ABORT,'origin layer quantity would be over-allocated') END;
  SELECT CASE WHEN NEW.allocation_type='sales_return_restore' AND (
    COALESCE((SELECT SUM(quantity) FROM inventory_origin_allocations
      WHERE store_id=NEW.store_id AND related_allocation_id=NEW.related_allocation_id
        AND allocation_type='sales_return_restore'),0) + NEW.quantity
    > (SELECT quantity FROM inventory_origin_allocations
       WHERE store_id=NEW.store_id AND id=NEW.related_allocation_id)
  ) THEN RAISE(ABORT,'sales return exceeds original consumed quantity') END;
END;
CREATE TRIGGER trg_origin_allocations_append_only_update
BEFORE UPDATE ON inventory_origin_allocations BEGIN SELECT RAISE(ABORT,'origin allocations are append-only'); END;
CREATE TRIGGER trg_origin_allocations_append_only_delete
BEFORE DELETE ON inventory_origin_allocations BEGIN SELECT RAISE(ABORT,'origin allocations are append-only'); END;

CREATE TRIGGER trg_origin_transfer_valid
BEFORE INSERT ON inventory_origin_transfers
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM stock_movements s JOIN stock_movements d
      ON d.store_id=s.store_id AND d.business_event_id=s.business_event_id
    WHERE s.store_id=NEW.store_id AND s.id=NEW.source_movement_id
      AND d.id=NEW.destination_movement_id AND s.business_event_id=NEW.business_event_id
      AND s.product_id=d.product_id
      AND s.warehouse_id=NEW.source_warehouse_id AND d.warehouse_id=NEW.destination_warehouse_id
      AND s.movement_type='transfer_out' AND d.movement_type='transfer_in'
      AND s.quantity_delta=-NEW.quantity AND d.quantity_delta=NEW.quantity
  ) THEN RAISE(ABORT,'origin transfer must match paired stock movements') END;
END;

CREATE TRIGGER trg_stock_cost_event_nonnegative
BEFORE INSERT ON stock_cost_events
BEGIN
  SELECT CASE WHEN COALESCE((SELECT SUM(quantity_delta) FROM stock_cost_events
    WHERE store_id=NEW.store_id AND cost_pool_id=NEW.cost_pool_id AND product_id=NEW.product_id),0)
    + NEW.quantity_delta < 0 THEN RAISE(ABORT,'WAC pool quantity cannot be negative') END;
  SELECT CASE WHEN COALESCE((SELECT SUM(value_delta_rial) FROM stock_cost_events
    WHERE store_id=NEW.store_id AND cost_pool_id=NEW.cost_pool_id AND product_id=NEW.product_id),0)
    + NEW.value_delta_rial < 0 THEN RAISE(ABORT,'WAC inventory value cannot be negative') END;
END;
CREATE TRIGGER trg_stock_cost_events_append_only_update
BEFORE UPDATE ON stock_cost_events BEGIN SELECT RAISE(ABORT,'WAC cost events are append-only'); END;
CREATE TRIGGER trg_stock_cost_events_append_only_delete
BEFORE DELETE ON stock_cost_events BEGIN SELECT RAISE(ABORT,'WAC cost events are append-only'); END;
CREATE TRIGGER trg_stock_cost_snapshots_append_only_update
BEFORE UPDATE ON stock_cost_snapshots BEGIN SELECT RAISE(ABORT,'cost snapshots are versioned; do not overwrite'); END;
CREATE TRIGGER trg_stock_cost_snapshots_append_only_delete
BEFORE DELETE ON stock_cost_snapshots BEGIN SELECT RAISE(ABORT,'cost snapshots are retained'); END;

CREATE TRIGGER trg_journal_post_requires_balance
BEFORE UPDATE OF status ON journal_entries
WHEN OLD.status='draft' AND NEW.status='posted'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM journal_lines jl WHERE jl.store_id=NEW.store_id AND jl.journal_entry_id=NEW.id
  ) THEN RAISE(ABORT,'posted journal requires lines') END;
  SELECT CASE WHEN (
    SELECT COALESCE(SUM(debit_rial),0)-COALESCE(SUM(credit_rial),0)
    FROM journal_lines WHERE store_id=NEW.store_id AND journal_entry_id=NEW.id
  ) <> 0 THEN RAISE(ABORT,'posted journal must balance') END;
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM account_mapping_versions mv
    WHERE mv.store_id=NEW.store_id AND mv.id=NEW.mapping_version_id AND mv.status='active'
  ) THEN RAISE(ABORT,'posted journal requires active approved mapping version') END;
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM financial_periods fp
    WHERE fp.store_id=NEW.store_id AND fp.id=NEW.financial_period_id AND fp.status='open'
  ) THEN RAISE(ABORT,'cannot post into closed financial period') END;
END;
CREATE TRIGGER trg_posted_journal_immutable_update
BEFORE UPDATE ON journal_entries WHEN OLD.status='posted'
BEGIN SELECT RAISE(ABORT,'posted journal is immutable; reverse with a new journal'); END;
CREATE TRIGGER trg_posted_journal_immutable_delete
BEFORE DELETE ON journal_entries WHEN OLD.status='posted'
BEGIN SELECT RAISE(ABORT,'posted journal cannot be deleted'); END;
CREATE TRIGGER trg_journal_line_insert_only_draft
BEFORE INSERT ON journal_lines
WHEN EXISTS(SELECT 1 FROM journal_entries je WHERE je.store_id=NEW.store_id AND je.id=NEW.journal_entry_id AND je.status<>'draft')
BEGIN SELECT RAISE(ABORT,'journal lines can only be added to draft journal'); END;
CREATE TRIGGER trg_journal_line_update_only_draft
BEFORE UPDATE ON journal_lines
WHEN EXISTS(SELECT 1 FROM journal_entries je WHERE je.store_id=OLD.store_id AND je.id=OLD.journal_entry_id AND je.status<>'draft')
BEGIN SELECT RAISE(ABORT,'posted journal lines are immutable'); END;
CREATE TRIGGER trg_journal_line_delete_only_draft
BEFORE DELETE ON journal_lines
WHEN EXISTS(SELECT 1 FROM journal_entries je WHERE je.store_id=OLD.store_id AND je.id=OLD.journal_entry_id AND je.status<>'draft')
BEGIN SELECT RAISE(ABORT,'posted journal lines cannot be deleted'); END;

CREATE TRIGGER trg_payment_confirm_requires_components
BEFORE UPDATE OF status ON payments
WHEN OLD.status='draft' AND NEW.status='confirmed'
BEGIN
  SELECT CASE WHEN COALESCE((SELECT SUM(amount_rial) FROM payment_components
    WHERE store_id=NEW.store_id AND payment_id=NEW.id),0) <> NEW.amount_rial
    THEN RAISE(ABORT,'payment components must exactly equal payment amount') END;
  SELECT CASE WHEN EXISTS (
    SELECT 1 FROM payment_components pc WHERE pc.store_id=NEW.store_id AND pc.payment_id=NEW.id AND pc.status<>'confirmed'
  ) THEN RAISE(ABORT,'all payment components must be confirmed') END;
  SELECT CASE WHEN NEW.confirmed_event_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id AND e.id=NEW.confirmed_event_id
      AND e.event_type='payment_confirmed'
  ) THEN RAISE(ABORT,'confirmed payment requires payment_confirmed event') END;
END;

CREATE TRIGGER trg_payment_component_account_kind
BEFORE INSERT ON payment_components
BEGIN
  SELECT CASE WHEN NEW.instrument_type='cash' AND NOT EXISTS (
    SELECT 1 FROM financial_accounts a WHERE a.store_id=NEW.store_id AND a.id=NEW.financial_account_id AND a.account_kind='cashbox'
  ) THEN RAISE(ABORT,'cash instrument requires cashbox account') END;
  SELECT CASE WHEN NEW.instrument_type='card_terminal' AND NOT EXISTS (
    SELECT 1 FROM financial_accounts a WHERE a.store_id=NEW.store_id AND a.id=NEW.financial_account_id AND a.account_kind='card_clearing'
  ) THEN RAISE(ABORT,'card terminal funds must enter clearing account') END;
  SELECT CASE WHEN NEW.instrument_type='bank_transfer' AND NOT EXISTS (
    SELECT 1 FROM financial_accounts a WHERE a.store_id=NEW.store_id AND a.id=NEW.financial_account_id AND a.account_kind='bank'
  ) THEN RAISE(ABORT,'bank transfer requires bank account') END;
  SELECT CASE WHEN NEW.instrument_type='cheque' AND NOT EXISTS (
    SELECT 1 FROM financial_accounts a WHERE a.store_id=NEW.store_id AND a.id=NEW.financial_account_id
      AND a.account_kind IN ('cheques_receivable','cheques_payable')
  ) THEN RAISE(ABORT,'cheque requires cheque custody account') END;
END;

CREATE TRIGGER trg_payment_allocation_limit
BEFORE INSERT ON payment_allocations
BEGIN
  SELECT CASE WHEN COALESCE((SELECT SUM(amount_rial) FROM payment_allocations
    WHERE store_id=NEW.store_id AND payment_component_id=NEW.payment_component_id),0) + NEW.amount_rial
    > (SELECT amount_rial FROM payment_components WHERE store_id=NEW.store_id AND id=NEW.payment_component_id)
    THEN RAISE(ABORT,'payment allocations exceed component amount') END;
  SELECT CASE WHEN NEW.installment_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM installments i WHERE i.store_id=NEW.store_id AND i.id=NEW.installment_id AND i.obligation_id=NEW.obligation_id
  ) THEN RAISE(ABORT,'installment must belong to selected obligation') END;
END;

CREATE TRIGGER trg_person_ledger_no_cash_customer
BEFORE INSERT ON person_ledger_entries
WHEN EXISTS(SELECT 1 FROM persons p WHERE p.store_id=NEW.store_id AND p.id=NEW.person_id AND p.person_kind='cash_customer')
BEGIN SELECT RAISE(ABORT,'cash customer cannot have a person account'); END;
CREATE TRIGGER trg_person_ledger_append_only_update
BEFORE UPDATE ON person_ledger_entries BEGIN SELECT RAISE(ABORT,'person ledger is append-only'); END;
CREATE TRIGGER trg_person_ledger_append_only_delete
BEFORE DELETE ON person_ledger_entries BEGIN SELECT RAISE(ABORT,'person ledger is append-only'); END;

CREATE TRIGGER trg_financial_account_movement_append_only_update
BEFORE UPDATE ON financial_account_movements BEGIN SELECT RAISE(ABORT,'financial account movements are append-only'); END;
CREATE TRIGGER trg_financial_account_movement_append_only_delete
BEFORE DELETE ON financial_account_movements BEGIN SELECT RAISE(ABORT,'financial account movements are append-only'); END;
CREATE TRIGGER trg_audit_events_append_only_update
BEFORE UPDATE ON audit_events BEGIN SELECT RAISE(ABORT,'audit events are append-only'); END;
CREATE TRIGGER trg_audit_events_append_only_delete
BEFORE DELETE ON audit_events BEGIN SELECT RAISE(ABORT,'audit events are append-only'); END;

CREATE TRIGGER trg_financial_period_no_overlap_insert
BEFORE INSERT ON financial_periods
BEGIN
  SELECT CASE WHEN EXISTS (
    SELECT 1 FROM financial_periods p
    WHERE p.store_id=NEW.store_id
      AND (NEW.start_jy,NEW.start_jm,NEW.start_jd) <= (p.end_jy,p.end_jm,p.end_jd)
      AND (p.start_jy,p.start_jm,p.start_jd) <= (NEW.end_jy,NEW.end_jm,NEW.end_jd)
  ) THEN RAISE(ABORT,'financial periods cannot overlap') END;
END;
CREATE TRIGGER trg_financial_period_no_overlap_update
BEFORE UPDATE OF start_jy,start_jm,start_jd,end_jy,end_jm,end_jd ON financial_periods
BEGIN
  SELECT CASE WHEN EXISTS (
    SELECT 1 FROM financial_periods p
    WHERE p.store_id=NEW.store_id AND p.id<>NEW.id
      AND (NEW.start_jy,NEW.start_jm,NEW.start_jd) <= (p.end_jy,p.end_jm,p.end_jd)
      AND (p.start_jy,p.start_jm,p.start_jd) <= (NEW.end_jy,NEW.end_jm,NEW.end_jd)
  ) THEN RAISE(ABORT,'financial periods cannot overlap') END;
END;

CREATE TRIGGER trg_cash_expense_cashbox_only
BEFORE INSERT ON expense_document_details
WHEN NEW.cashbox_financial_account_id IS NOT NULL
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM financial_accounts a WHERE a.store_id=NEW.store_id
      AND a.id=NEW.cashbox_financial_account_id AND a.account_kind='cashbox' AND a.is_active=1
  ) THEN RAISE(ABORT,'Stage 1 cash expense requires an active cashbox') END;
END;

CREATE TRIGGER trg_cheque_event_append_only_update
BEFORE UPDATE ON cheque_events BEGIN SELECT RAISE(ABORT,'cheque events are append-only'); END;
CREATE TRIGGER trg_cheque_event_append_only_delete
BEFORE DELETE ON cheque_events BEGIN SELECT RAISE(ABORT,'cheque events are append-only'); END;

CREATE TRIGGER trg_cheque_status_requires_event
BEFORE UPDATE OF status ON cheques
WHEN NEW.status<>OLD.status
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM cheque_events ce WHERE ce.store_id=NEW.store_id AND ce.cheque_id=NEW.id
      AND ce.event_type=NEW.status
  ) THEN RAISE(ABORT,'cheque status change requires matching cheque event') END;
END;

CREATE TRIGGER trg_document_attachment_valid
BEFORE INSERT ON document_attachments
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM attachments a WHERE a.store_id=NEW.store_id AND a.id=NEW.attachment_id
  ) THEN RAISE(ABORT,'document attachment must reference attachment in same store') END;
END;

CREATE VIEW v_stock_on_hand AS
SELECT store_id,product_id,warehouse_id,SUM(quantity_delta) AS quantity_on_hand_scaled
FROM stock_movements
GROUP BY store_id,product_id,warehouse_id;

CREATE VIEW v_inventory_origin_remaining AS
SELECT l.store_id,l.id AS origin_layer_id,l.product_id,
       l.received_quantity - COALESCE(SUM(CASE a.allocation_type
         WHEN 'consumption' THEN a.quantity
         WHEN 'supplier_return' THEN a.quantity
         WHEN 'sales_return_restore' THEN -a.quantity
         ELSE 0 END),0) AS remaining_origin_quantity
FROM inventory_origin_layers l
LEFT JOIN inventory_origin_allocations a
  ON a.store_id=l.store_id AND a.origin_layer_id=l.id
GROUP BY l.store_id,l.id,l.product_id,l.received_quantity;

CREATE VIEW v_person_balances AS
SELECT p.store_id,p.id AS person_id,
       COALESCE(SUM(e.debit_rial),0) AS debit_rial,
       COALESCE(SUM(e.credit_rial),0) AS credit_rial,
       COALESCE(SUM(e.debit_rial),0)-COALESCE(SUM(e.credit_rial),0) AS net_balance_rial
FROM persons p LEFT JOIN person_ledger_entries e
  ON e.store_id=p.store_id AND e.person_id=p.id
WHERE p.person_kind<>'cash_customer'
GROUP BY p.store_id,p.id;

CREATE VIEW v_financial_account_balances AS
SELECT a.store_id,a.id AS financial_account_id,
       COALESCE(SUM(m.amount_delta_rial),0) AS balance_rial
FROM financial_accounts a LEFT JOIN financial_account_movements m
  ON m.store_id=a.store_id AND m.financial_account_id=a.id
GROUP BY a.store_id,a.id;

CREATE VIEW v_obligation_balances AS
SELECT o.store_id,o.id AS obligation_id,o.person_id,o.original_amount_rial,
       COALESCE(SUM(pa.amount_rial),0) AS allocated_rial,
       o.original_amount_rial-COALESCE(SUM(pa.amount_rial),0) AS remaining_rial
FROM obligations o
LEFT JOIN payment_allocations pa ON pa.store_id=o.store_id AND pa.obligation_id=o.id
LEFT JOIN payment_components pc ON pc.store_id=pa.store_id AND pc.id=pa.payment_component_id
LEFT JOIN payments p ON p.store_id=pc.store_id AND p.id=pc.payment_id AND p.status='confirmed'
GROUP BY o.store_id,o.id,o.person_id,o.original_amount_rial;

CREATE VIEW v_product_cost_latest AS
SELECT s.store_id,s.product_id,s.quantity_on_hand,s.inventory_value_rial,
       s.average_cost_numerator,s.average_cost_denominator,s.algorithm_version
FROM stock_cost_snapshots s
WHERE s.id IN (
  SELECT s2.id FROM stock_cost_snapshots s2
  WHERE s2.store_id=s.store_id AND s2.product_id=s.product_id AND s2.cost_pool_id=s.cost_pool_id
  ORDER BY s2.created_at_utc_us DESC,s2.id DESC LIMIT 1
);
