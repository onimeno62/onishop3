-- Migration 0005: tighten payment, journal mapping, event linkage and reversal invariants.

DROP TRIGGER trg_cheque_status_requires_event;
DROP TRIGGER trg_cheque_status_event_mapping;
DROP TRIGGER trg_cheque_component_consistency;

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
BEFORE UPDATE OF cheque_id ON payment_components
WHEN NEW.instrument_type='cheque'
BEGIN
  SELECT CASE WHEN NEW.cheque_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM cheques c JOIN payments p ON p.store_id=c.store_id
    WHERE c.store_id=NEW.store_id AND c.id=NEW.cheque_id
      AND c.source_payment_component_id=NEW.id
      AND ((p.direction='in' AND c.direction='received') OR (p.direction='out' AND c.direction='issued'))
      AND p.id=NEW.payment_id
  ) THEN RAISE(ABORT,'cheque component requires a direction-matched cheque record') END;
END;

CREATE TRIGGER trg_payment_component_terminal_required
BEFORE INSERT ON payment_components
WHEN NEW.instrument_type='card_terminal'
BEGIN
  SELECT CASE WHEN NEW.card_terminal_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM card_terminals t WHERE t.store_id=NEW.store_id
      AND t.id=NEW.card_terminal_id AND t.clearing_financial_account_id=NEW.financial_account_id
      AND t.is_active=1
  ) THEN RAISE(ABORT,'card component requires an active terminal and its clearing account') END;
END;

CREATE TRIGGER trg_payment_component_credit_account
BEFORE INSERT ON payment_components
WHEN NEW.instrument_type='credit'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM financial_accounts a WHERE a.store_id=NEW.store_id AND a.id=NEW.financial_account_id
      AND a.account_kind IN ('person_credit','supplier_advance')
  ) THEN RAISE(ABORT,'credit component requires a person-credit or supplier-advance account') END;
END;

CREATE TRIGGER trg_payment_component_other_account
BEFORE INSERT ON payment_components
WHEN NEW.instrument_type='other'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM financial_accounts a WHERE a.store_id=NEW.store_id AND a.id=NEW.financial_account_id
      AND a.account_kind='other_clearing'
  ) THEN RAISE(ABORT,'other instrument requires an explicit clearing account') END;
END;

CREATE TRIGGER trg_payment_allocation_person_and_balance
BEFORE INSERT ON payment_allocations
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM payment_components pc
    JOIN payments p ON p.store_id=pc.store_id AND p.id=pc.payment_id
    JOIN obligations o ON o.store_id=NEW.store_id AND o.id=NEW.obligation_id
    WHERE pc.store_id=NEW.store_id AND pc.id=NEW.payment_component_id
      AND (p.person_id IS NULL OR p.person_id=o.person_id)
  ) THEN RAISE(ABORT,'payment and obligation must belong to the same person') END;
  SELECT CASE WHEN (
    COALESCE((SELECT SUM(pa.amount_rial)
      FROM payment_allocations pa
      JOIN payment_components pc ON pc.store_id=pa.store_id AND pc.id=pa.payment_component_id
      JOIN payments p ON p.store_id=pc.store_id AND p.id=pc.payment_id
      WHERE pa.store_id=NEW.store_id AND pa.obligation_id=NEW.obligation_id
        AND p.status='confirmed'),0)
    + COALESCE((SELECT SUM(pa.amount_rial)
      FROM payment_allocations pa
      JOIN payment_components pc ON pc.store_id=pa.store_id AND pc.id=pa.payment_component_id
      WHERE pa.store_id=NEW.store_id AND pa.obligation_id=NEW.obligation_id
        AND pc.payment_id=(SELECT payment_id FROM payment_components WHERE store_id=NEW.store_id AND id=NEW.payment_component_id)),0)
    + NEW.amount_rial
  ) > (SELECT original_amount_rial FROM obligations WHERE store_id=NEW.store_id AND id=NEW.obligation_id)
  THEN RAISE(ABORT,'allocations cannot exceed the obligation amount') END;
  SELECT CASE WHEN NEW.installment_id IS NOT NULL AND (
    COALESCE((SELECT SUM(pa.amount_rial) FROM payment_allocations pa
      JOIN payment_components pc ON pc.store_id=pa.store_id AND pc.id=pa.payment_component_id
      JOIN payments p ON p.store_id=pc.store_id AND p.id=pc.payment_id
      WHERE pa.store_id=NEW.store_id AND pa.installment_id=NEW.installment_id AND p.status='confirmed'),0)
    + NEW.amount_rial
    > (SELECT amount_rial FROM installments WHERE store_id=NEW.store_id AND id=NEW.installment_id)
  ) THEN RAISE(ABORT,'allocations cannot exceed installment amount') END;
END;

ALTER TABLE journal_lines ADD COLUMN mapping_role TEXT NOT NULL DEFAULT 'unmapped';

CREATE TRIGGER trg_journal_line_mapping_required
BEFORE INSERT ON journal_lines
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM journal_entries je
    JOIN business_events e ON e.store_id=je.store_id AND e.id=je.business_event_id
    JOIN account_mappings am ON am.store_id=je.store_id
      AND am.mapping_version_id=je.mapping_version_id
      AND am.event_type=e.event_type
      AND am.line_role=NEW.mapping_role
      AND am.ledger_account_id=NEW.ledger_account_id
      AND am.debit_credit=CASE WHEN NEW.debit_rial>0 THEN 'debit' ELSE 'credit' END
    WHERE je.store_id=NEW.store_id AND je.id=NEW.journal_entry_id
  ) THEN RAISE(ABORT,'journal line must match a versioned event/account mapping role') END;
END;

CREATE TRIGGER trg_document_line_event_consistency
BEFORE INSERT ON stock_movements
WHEN NEW.document_line_id IS NOT NULL
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM document_lines dl
    JOIN business_events e ON e.store_id=dl.store_id
    WHERE dl.store_id=NEW.store_id AND dl.id=NEW.document_line_id
      AND dl.product_id=NEW.product_id
      AND e.id=NEW.business_event_id AND e.document_id=dl.document_id
  ) THEN RAISE(ABORT,'stock movement line must belong to its business event document and product') END;
END;

CREATE UNIQUE INDEX ux_business_event_single_reversal
ON business_events(store_id,reverses_event_id)
WHERE reverses_event_id IS NOT NULL;

CREATE TRIGGER trg_document_attachments_update_valid
BEFORE UPDATE ON document_attachments
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM attachments a WHERE a.store_id=NEW.store_id AND a.id=NEW.attachment_id
  ) THEN RAISE(ABORT,'document attachment must reference attachment in same store') END;
END;
CREATE TRIGGER trg_document_attachment_restrict_delete
BEFORE DELETE ON attachments
WHEN EXISTS(SELECT 1 FROM document_attachments da WHERE da.store_id=OLD.store_id AND da.attachment_id=OLD.id)
BEGIN SELECT RAISE(ABORT,'attachment is still linked to a document'); END;

CREATE TRIGGER trg_cost_event_effective_date_matches_event
BEFORE INSERT ON stock_cost_events
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id AND e.id=NEW.business_event_id
      AND e.effective_jy=NEW.effective_jy AND e.effective_jm=NEW.effective_jm AND e.effective_jd=NEW.effective_jd
  ) THEN RAISE(ABORT,'cost event effective date must match source business event') END;
END;

CREATE TRIGGER trg_financial_account_movement_event_required
BEFORE INSERT ON financial_account_movements
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id AND e.id=NEW.business_event_id
  ) THEN RAISE(ABORT,'financial movement requires business event') END;
END;

CREATE TRIGGER trg_cheque_event_status_matches
BEFORE INSERT ON cheque_events
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id AND e.id=NEW.business_event_id
  ) THEN RAISE(ABORT,'cheque lifecycle event requires business event') END;
END;
