-- Migration 0004: close remaining local integrity gaps without changing prior migration files.

-- Explicit link from each origin layer to the stock receipt/creation movement.
CREATE TABLE inventory_origin_layer_receipts (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  origin_layer_id TEXT NOT NULL,
  stock_movement_id TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,origin_layer_id),
  UNIQUE(store_id,stock_movement_id),
  FOREIGN KEY(store_id,origin_layer_id) REFERENCES inventory_origin_layers(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,stock_movement_id) REFERENCES stock_movements(store_id,id) ON DELETE RESTRICT
);

CREATE TRIGGER trg_origin_layer_receipt_matches
BEFORE INSERT ON inventory_origin_layer_receipts
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM inventory_origin_layers l
    JOIN stock_movements m ON m.store_id=l.store_id AND m.id=NEW.stock_movement_id
    WHERE l.store_id=NEW.store_id AND l.id=NEW.origin_layer_id
      AND l.product_id=m.product_id AND l.initial_warehouse_id=m.warehouse_id
      AND l.created_by_event_id=m.business_event_id
      AND m.quantity_delta=l.received_quantity
      AND m.movement_type IN ('opening_in','purchase_in','sales_return_in','adjustment_in')
  ) THEN RAISE(ABORT,'origin layer must link to its matching positive stock movement') END;
END;

CREATE TRIGGER trg_origin_allocation_movement_kind
BEFORE INSERT ON inventory_origin_allocations
BEGIN
  SELECT CASE WHEN NEW.allocation_type='consumption' AND NOT EXISTS (
    SELECT 1 FROM stock_movements m WHERE m.store_id=NEW.store_id AND m.id=NEW.stock_movement_id
      AND m.movement_type IN ('sale_out','adjustment_out')
  ) THEN RAISE(ABORT,'consumption allocation requires an outbound movement') END;
  SELECT CASE WHEN NEW.allocation_type='sales_return_restore' AND NOT EXISTS (
    SELECT 1 FROM stock_movements m WHERE m.store_id=NEW.store_id AND m.id=NEW.stock_movement_id
      AND m.movement_type='sales_return_in'
  ) THEN RAISE(ABORT,'sales return allocation requires a sales_return_in movement') END;
  SELECT CASE WHEN NEW.allocation_type='supplier_return' AND NOT EXISTS (
    SELECT 1 FROM stock_movements m WHERE m.store_id=NEW.store_id AND m.id=NEW.stock_movement_id
      AND m.movement_type='supplier_return_out'
  ) THEN RAISE(ABORT,'supplier return allocation requires a supplier_return_out movement') END;
END;

CREATE TRIGGER trg_origin_transfers_append_only_update
BEFORE UPDATE ON inventory_origin_transfers BEGIN SELECT RAISE(ABORT,'origin transfers are append-only'); END;
CREATE TRIGGER trg_origin_transfers_append_only_delete
BEFORE DELETE ON inventory_origin_transfers BEGIN SELECT RAISE(ABORT,'origin transfers are append-only'); END;

CREATE TRIGGER trg_document_line_insert_only_draft
BEFORE INSERT ON document_lines
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=NEW.store_id AND d.id=NEW.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'cannot add lines to finalized document'); END;

CREATE TRIGGER trg_sales_detail_immutable_update
BEFORE UPDATE ON sales_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized sales details are immutable'); END;
CREATE TRIGGER trg_sales_detail_immutable_delete
BEFORE DELETE ON sales_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized sales details cannot be deleted'); END;

CREATE TRIGGER trg_purchase_detail_immutable_update
BEFORE UPDATE ON purchase_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized purchase details are immutable'); END;
CREATE TRIGGER trg_purchase_detail_immutable_delete
BEFORE DELETE ON purchase_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized purchase details cannot be deleted'); END;

CREATE TRIGGER trg_return_detail_immutable_update
BEFORE UPDATE ON return_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized return details are immutable'); END;
CREATE TRIGGER trg_return_detail_immutable_delete
BEFORE DELETE ON return_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized return details cannot be deleted'); END;

CREATE TRIGGER trg_transfer_detail_immutable_update
BEFORE UPDATE ON transfer_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized transfer details are immutable'); END;
CREATE TRIGGER trg_transfer_detail_immutable_delete
BEFORE DELETE ON transfer_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized transfer details cannot be deleted'); END;

CREATE TRIGGER trg_expense_detail_immutable_update
BEFORE UPDATE ON expense_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized expense details are immutable'); END;
CREATE TRIGGER trg_expense_detail_immutable_delete
BEFORE DELETE ON expense_document_details
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'finalized expense details cannot be deleted'); END;

CREATE TRIGGER trg_cheque_status_event_mapping
BEFORE UPDATE OF status ON cheques
WHEN NEW.status<>OLD.status
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM cheque_events ce WHERE ce.store_id=NEW.store_id AND ce.cheque_id=NEW.id
      AND ce.event_type=CASE NEW.status WHEN 'issued' THEN 'created' ELSE NEW.status END
  ) THEN RAISE(ABORT,'cheque status change requires matching cheque lifecycle event') END;
END;

CREATE TRIGGER trg_cheque_component_consistency
BEFORE INSERT ON payment_components
WHEN NEW.instrument_type='cheque'
BEGIN
  SELECT CASE WHEN NEW.cheque_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM cheques c JOIN payments p ON p.store_id=c.store_id
    WHERE c.store_id=NEW.store_id AND c.id=NEW.cheque_id
      AND c.source_payment_component_id=NEW.id
      AND ((p.direction='in' AND c.direction='received') OR (p.direction='out' AND c.direction='issued'))
      AND p.id=(SELECT payment_id FROM payment_components WHERE store_id=NEW.store_id AND id=NEW.id)
  ) THEN RAISE(ABORT,'cheque component requires a direction-matched cheque record') END;
END;

CREATE TRIGGER trg_cashbox_movement_nonnegative
BEFORE INSERT ON financial_account_movements
WHEN EXISTS (
  SELECT 1 FROM financial_accounts a WHERE a.store_id=NEW.store_id
    AND a.id=NEW.financial_account_id AND a.account_kind='cashbox'
)
BEGIN
  SELECT CASE WHEN COALESCE((SELECT SUM(amount_delta_rial) FROM financial_account_movements
    WHERE store_id=NEW.store_id AND financial_account_id=NEW.financial_account_id),0)
    + NEW.amount_delta_rial < 0 THEN RAISE(ABORT,'cashbox balance cannot become negative') END;
END;

CREATE TRIGGER trg_financial_period_status_event
BEFORE UPDATE OF status ON financial_periods
WHEN NEW.status<>OLD.status
BEGIN
  SELECT CASE WHEN NEW.status='closed' AND (NEW.closed_event_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id AND e.id=NEW.closed_event_id AND e.event_type='period_closed'
  )) THEN RAISE(ABORT,'closing a period requires period_closed event') END;
  SELECT CASE WHEN NEW.status='open' AND OLD.status='closed' AND (NEW.reopened_event_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id AND e.id=NEW.reopened_event_id AND e.event_type='period_reopened'
  )) THEN RAISE(ABORT,'reopening a period requires period_reopened event') END;
END;

CREATE TRIGGER trg_closed_period_range_immutable
BEFORE UPDATE OF start_jy,start_jm,start_jd,end_jy,end_jm,end_jd ON financial_periods
WHEN OLD.status='closed'
BEGIN SELECT RAISE(ABORT,'closed financial period range is immutable'); END;

CREATE TRIGGER trg_journal_period_contains_event
BEFORE UPDATE OF status ON journal_entries
WHEN OLD.status='draft' AND NEW.status='posted'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM financial_periods fp JOIN business_events e
      ON e.store_id=fp.store_id
    WHERE fp.store_id=NEW.store_id AND fp.id=NEW.financial_period_id
      AND e.store_id=NEW.store_id AND e.id=NEW.business_event_id
      AND (e.effective_jy,e.effective_jm,e.effective_jd)>=(fp.start_jy,fp.start_jm,fp.start_jd)
      AND (e.effective_jy,e.effective_jm,e.effective_jd)<=(fp.end_jy,fp.end_jm,fp.end_jd)
  ) THEN RAISE(ABORT,'journal period must contain the business event effective date') END;
END;

CREATE TRIGGER trg_payment_confirmed_event_store_link
BEFORE UPDATE OF status ON payments
WHEN OLD.status='draft' AND NEW.status='confirmed'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id
      AND e.id=NEW.confirmed_event_id
      AND (e.document_id=NEW.document_id OR (e.document_id IS NULL AND NEW.document_id IS NULL))
  ) THEN RAISE(ABORT,'payment confirmation event must match payment document context') END;
END;

CREATE TRIGGER trg_stock_movement_event_type
BEFORE INSERT ON stock_movements
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e
    WHERE e.store_id=NEW.store_id AND e.id=NEW.business_event_id
      AND (
        (NEW.movement_type IN ('purchase_in','opening_in','sale_out','sales_return_in','supplier_return_out','transfer_out','transfer_in','adjustment_in','adjustment_out')
          AND e.event_type IN ('document_finalized','document_reversed','system_adjustment','cost_recalculation_adjustment'))
      )
  ) THEN RAISE(ABORT,'stock movement event type is not a recognized posting event') END;
END;

DROP VIEW v_obligation_balances;
CREATE VIEW v_obligation_balances AS
SELECT o.store_id,o.id AS obligation_id,o.person_id,o.original_amount_rial,
       COALESCE(SUM(CASE WHEN p.status='confirmed' THEN pa.amount_rial ELSE 0 END),0) AS allocated_rial,
       o.original_amount_rial-COALESCE(SUM(CASE WHEN p.status='confirmed' THEN pa.amount_rial ELSE 0 END),0) AS remaining_rial
FROM obligations o
LEFT JOIN payment_allocations pa ON pa.store_id=o.store_id AND pa.obligation_id=o.id
LEFT JOIN payment_components pc ON pc.store_id=pa.store_id AND pc.id=pa.payment_component_id
LEFT JOIN payments p ON p.store_id=pc.store_id AND p.id=pc.payment_id
GROUP BY o.store_id,o.id,o.person_id,o.original_amount_rial;
