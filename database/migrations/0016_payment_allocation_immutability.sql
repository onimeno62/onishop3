-- Migration 0016: keep draft allocation edits explicit and freeze confirmed payment details.
-- D-126 permits manual allocation changes before confirmation; finalized allocations are historical facts.

CREATE TRIGGER trg_payment_allocations_no_in_place_update
BEFORE UPDATE ON payment_allocations
BEGIN
  SELECT RAISE(ABORT,'payment allocations cannot be edited in place; replace them while the payment is draft');
END;

CREATE TRIGGER trg_payment_allocations_delete_draft_only
BEFORE DELETE ON payment_allocations
WHEN NOT EXISTS (
  SELECT 1
  FROM payment_components pc
  JOIN payments p ON p.store_id=pc.store_id AND p.id=pc.payment_id
  WHERE pc.store_id=OLD.store_id AND pc.id=OLD.payment_component_id
    AND p.status='draft'
)
BEGIN
  SELECT RAISE(ABORT,'payment allocations can only be replaced while the parent payment is draft');
END;

DROP TRIGGER trg_payment_component_amount_immutable_after_confirmation;

CREATE TRIGGER trg_payment_component_details_immutable_after_confirmation
BEFORE UPDATE OF payment_id,line_no,instrument_type,financial_account_id,card_terminal_id,cheque_id,
                 amount_rial,instrument_reference ON payment_components
WHEN EXISTS (
  SELECT 1 FROM payments p
  WHERE p.store_id=OLD.store_id AND p.id=OLD.payment_id AND p.status<>'draft'
)
BEGIN
  SELECT RAISE(ABORT,'confirmed payment component details are immutable');
END;

CREATE TRIGGER trg_payment_component_delete_draft_only
BEFORE DELETE ON payment_components
WHEN NOT EXISTS (
  SELECT 1 FROM payments p
  WHERE p.store_id=OLD.store_id AND p.id=OLD.payment_id AND p.status='draft'
)
BEGIN
  SELECT RAISE(ABORT,'payment components cannot be deleted after payment confirmation');
END;
