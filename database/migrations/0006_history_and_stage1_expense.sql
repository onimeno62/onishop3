-- Migration 0006: append-only financial history and Stage 1 expense safeguards.

CREATE TRIGGER trg_document_revisions_append_only_update
BEFORE UPDATE ON document_revisions BEGIN SELECT RAISE(ABORT,'document revisions are append-only'); END;
CREATE TRIGGER trg_document_revisions_append_only_delete
BEFORE DELETE ON document_revisions BEGIN SELECT RAISE(ABORT,'document revisions are append-only'); END;

CREATE TRIGGER trg_origin_layer_receipts_append_only_update
BEFORE UPDATE ON inventory_origin_layer_receipts BEGIN SELECT RAISE(ABORT,'origin receipt links are append-only'); END;
CREATE TRIGGER trg_origin_layer_receipts_append_only_delete
BEFORE DELETE ON inventory_origin_layer_receipts BEGIN SELECT RAISE(ABORT,'origin receipt links are append-only'); END;

CREATE TRIGGER trg_payment_confirmed_immutable_update
BEFORE UPDATE ON payments WHEN OLD.status='confirmed'
BEGIN SELECT RAISE(ABORT,'confirmed payments are immutable; record a reversal event'); END;
CREATE TRIGGER trg_payment_confirmed_immutable_delete
BEFORE DELETE ON payments WHEN OLD.status='confirmed'
BEGIN SELECT RAISE(ABORT,'confirmed payments cannot be deleted'); END;

CREATE TRIGGER trg_payment_component_confirmed_immutable_update
BEFORE UPDATE ON payment_components
WHEN EXISTS(SELECT 1 FROM payments p WHERE p.store_id=OLD.store_id AND p.id=OLD.payment_id AND p.status='confirmed')
BEGIN SELECT RAISE(ABORT,'components of confirmed payments are immutable'); END;
CREATE TRIGGER trg_payment_component_confirmed_immutable_delete
BEFORE DELETE ON payment_components
WHEN EXISTS(SELECT 1 FROM payments p WHERE p.store_id=OLD.store_id AND p.id=OLD.payment_id AND p.status='confirmed')
BEGIN SELECT RAISE(ABORT,'components of confirmed payments cannot be deleted'); END;

CREATE TRIGGER trg_payment_allocations_append_only_update
BEFORE UPDATE ON payment_allocations BEGIN SELECT RAISE(ABORT,'payment allocations are append-only'); END;
CREATE TRIGGER trg_payment_allocations_append_only_delete
BEFORE DELETE ON payment_allocations BEGIN SELECT RAISE(ABORT,'payment allocations are append-only'); END;
CREATE TRIGGER trg_payment_settlements_append_only_update
BEFORE UPDATE ON payment_settlement_events BEGIN SELECT RAISE(ABORT,'settlement events are append-only'); END;
CREATE TRIGGER trg_payment_settlements_append_only_delete
BEFORE DELETE ON payment_settlement_events BEGIN SELECT RAISE(ABORT,'settlement events are append-only'); END;

CREATE TRIGGER trg_cheque_identity_immutable
BEFORE UPDATE OF direction,person_id,source_payment_component_id,cheque_number,bank_name,amount_rial,issue_jy,issue_jm,issue_jd,due_jy,due_jm,due_jd ON cheques
BEGIN SELECT RAISE(ABORT,'cheque identity and principal are immutable; use linked lifecycle events'); END;
CREATE TRIGGER trg_cheque_delete_restricted
BEFORE DELETE ON cheques
WHEN EXISTS(SELECT 1 FROM cheque_events ce WHERE ce.store_id=OLD.store_id AND ce.cheque_id=OLD.id)
  OR EXISTS(SELECT 1 FROM payment_components pc WHERE pc.store_id=OLD.store_id AND pc.cheque_id=OLD.id)
BEGIN SELECT RAISE(ABORT,'cheques with history cannot be deleted'); END;

CREATE TRIGGER trg_cash_expense_requires_cashbox_on_finalize
BEFORE UPDATE OF status ON documents
WHEN OLD.status='draft' AND NEW.status='finalized' AND NEW.document_type='cash_expense'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM expense_document_details ed
    JOIN financial_accounts fa ON fa.store_id=ed.store_id AND fa.id=ed.cashbox_financial_account_id
    WHERE ed.store_id=NEW.store_id AND ed.document_id=NEW.id
      AND fa.account_kind='cashbox' AND fa.is_active=1
  ) THEN RAISE(ABORT,'Stage 1 cash expense requires an explicitly selected active cashbox') END;
END;

CREATE TRIGGER trg_product_prices_append_only_update
BEFORE UPDATE ON product_prices BEGIN SELECT RAISE(ABORT,'price history is append-only; insert a new effective price'); END;
CREATE TRIGGER trg_product_prices_append_only_delete
BEFORE DELETE ON product_prices BEGIN SELECT RAISE(ABORT,'price history cannot be deleted'); END;

CREATE TRIGGER trg_cost_recalculation_state_transition
BEFORE UPDATE OF status ON cost_recalculation_runs
WHEN NOT (
  (OLD.status='staging' AND NEW.status IN ('previewed','failed','stale')) OR
  (OLD.status='previewed' AND NEW.status IN ('approved','rejected','stale','failed')) OR
  (OLD.status='approved' AND NEW.status IN ('published','stale','failed'))
)
BEGIN SELECT RAISE(ABORT,'invalid cost recalculation state transition'); END;

CREATE TRIGGER trg_financial_period_close_event_date
BEFORE UPDATE OF status ON financial_periods
WHEN NEW.status='closed'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id AND e.id=NEW.closed_event_id
      AND (e.effective_jy,e.effective_jm,e.effective_jd)>=(NEW.start_jy,NEW.start_jm,NEW.start_jd)
      AND (e.effective_jy,e.effective_jm,e.effective_jd)<=(NEW.end_jy,NEW.end_jm,NEW.end_jd)
  ) THEN RAISE(ABORT,'period close event must fall inside the period') END;
END;
