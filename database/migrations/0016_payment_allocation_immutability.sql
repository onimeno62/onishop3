-- Migration 0016: freeze all payment-component details once the parent payment is confirmed.
-- Payment allocations are already append-only (migration 0006); this closes remaining
-- mutation paths on confirmed components without changing the draft confirmation workflow.

DROP TRIGGER trg_payment_component_amount_immutable_after_confirmation;

CREATE TRIGGER trg_payment_component_details_immutable_after_confirmation
BEFORE UPDATE OF payment_id,line_no,instrument_type,financial_account_id,card_terminal_id,cheque_id,
                 amount_rial,instrument_reference ON payment_components
WHEN EXISTS (
  SELECT 1 FROM payments p
  WHERE p.store_id=OLD.store_id AND p.id=OLD.payment_id AND p.status='confirmed'
)
BEGIN
  SELECT RAISE(ABORT,'confirmed payment component details are immutable');
END;

CREATE TRIGGER trg_payment_component_delete_after_confirmation
BEFORE DELETE ON payment_components
WHEN EXISTS (
  SELECT 1 FROM payments p
  WHERE p.store_id=OLD.store_id AND p.id=OLD.payment_id AND p.status='confirmed'
)
BEGIN
  SELECT RAISE(ABORT,'confirmed payment components cannot be deleted');
END;
