-- Migration 0009: require posted double-entry journals for finalized financial operations.

CREATE TRIGGER trg_financial_document_requires_posted_journal
BEFORE UPDATE OF status ON documents
WHEN OLD.status='draft' AND NEW.status='finalized'
  AND NEW.document_type IN ('sale','purchase','sales_return','supplier_return','cash_expense','receipt','payment','opening_balance','stock_adjustment')
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM journal_entries je
    WHERE je.store_id=NEW.store_id AND je.business_event_id=NEW.finalized_event_id AND je.status='posted'
  ) THEN RAISE(ABORT,'financial document cannot finalize without its balanced posted journal') END;
END;

CREATE TRIGGER trg_payment_confirm_requires_posted_journal
BEFORE UPDATE OF status ON payments
WHEN OLD.status='draft' AND NEW.status='confirmed'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM journal_entries je
    WHERE je.store_id=NEW.store_id AND je.business_event_id=NEW.confirmed_event_id AND je.status='posted'
  ) THEN RAISE(ABORT,'payment cannot be confirmed without its balanced posted journal') END;
END;

CREATE TRIGGER trg_payment_component_cashbox_active
BEFORE INSERT ON payment_components
WHEN NEW.instrument_type='cash'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM cashboxes cb JOIN financial_accounts fa
      ON fa.store_id=cb.store_id AND fa.id=cb.financial_account_id
    WHERE cb.store_id=NEW.store_id AND cb.financial_account_id=NEW.financial_account_id
      AND cb.is_active=1 AND fa.is_active=1
  ) THEN RAISE(ABORT,'cash payment requires an active configured cashbox') END;
END;

CREATE TRIGGER trg_payment_component_bank_active
BEFORE INSERT ON payment_components
WHEN NEW.instrument_type='bank_transfer'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM bank_accounts ba JOIN financial_accounts fa
      ON fa.store_id=ba.store_id AND fa.id=ba.financial_account_id
    WHERE ba.store_id=NEW.store_id AND ba.financial_account_id=NEW.financial_account_id
      AND ba.is_active=1 AND fa.is_active=1
  ) THEN RAISE(ABORT,'bank transfer requires an active configured bank account') END;
END;
