-- Migration 0008: replace remaining logical links with enforceable composite foreign keys.

DROP TRIGGER IF EXISTS trg_document_attachment_valid;
DROP TRIGGER IF EXISTS trg_document_attachments_update_valid;
DROP TRIGGER IF EXISTS trg_document_attachment_restrict_delete;

ALTER TABLE document_attachments RENAME TO document_attachments_legacy;
CREATE TABLE document_attachments (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_id TEXT NOT NULL,
  attachment_id TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  UNIQUE(store_id,id),
  UNIQUE(store_id,document_id,attachment_id),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,attachment_id) REFERENCES attachments(store_id,id) ON DELETE RESTRICT
);
INSERT INTO document_attachments(id,store_id,document_id,attachment_id,sort_order)
SELECT id,store_id,document_id,attachment_id,sort_order FROM document_attachments_legacy;
DROP TABLE document_attachments_legacy;

CREATE TABLE document_finalization_links (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,document_id),
  UNIQUE(store_id,business_event_id),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT
);

CREATE TRIGGER trg_document_finalization_link_valid
BEFORE INSERT ON document_finalization_links
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id
      AND e.id=NEW.business_event_id AND e.document_id=NEW.document_id
      AND e.event_type='document_finalized'
  ) THEN RAISE(ABORT,'document finalization link must connect its matching finalized event') END;
END;

DROP TRIGGER trg_document_finalize_requires_event;
CREATE TRIGGER trg_document_finalize_requires_event
BEFORE UPDATE OF status ON documents
WHEN OLD.status='draft' AND NEW.status='finalized'
BEGIN
  SELECT CASE WHEN NEW.final_number IS NULL OR length(trim(NEW.final_number))=0
    THEN RAISE(ABORT,'finalized document requires final_number') END;
  SELECT CASE WHEN NEW.finalized_event_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM document_finalization_links l
    WHERE l.store_id=NEW.store_id AND l.document_id=NEW.id
      AND l.business_event_id=NEW.finalized_event_id
  ) THEN RAISE(ABORT,'finalized document requires FK-backed finalization link') END;
END;

CREATE TABLE payment_confirmation_links (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  payment_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,payment_id),
  UNIQUE(store_id,business_event_id),
  FOREIGN KEY(store_id,payment_id) REFERENCES payments(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT
);
CREATE TRIGGER trg_payment_confirmation_link_valid
BEFORE INSERT ON payment_confirmation_links
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM payments p JOIN business_events e ON e.store_id=p.store_id
    WHERE p.store_id=NEW.store_id AND p.id=NEW.payment_id
      AND e.id=NEW.business_event_id AND e.event_type='payment_confirmed'
      AND (e.document_id=p.document_id OR (e.document_id IS NULL AND p.document_id IS NULL))
  ) THEN RAISE(ABORT,'payment confirmation link must match its payment event') END;
END;

DROP TRIGGER trg_payment_confirm_requires_components;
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
    SELECT 1 FROM payment_confirmation_links l WHERE l.store_id=NEW.store_id
      AND l.payment_id=NEW.id AND l.business_event_id=NEW.confirmed_event_id
  ) THEN RAISE(ABORT,'confirmed payment requires FK-backed confirmation link') END;
END;

CREATE TABLE payment_component_cheque_links (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  payment_component_id TEXT NOT NULL,
  cheque_id TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,payment_component_id),
  UNIQUE(store_id,cheque_id),
  FOREIGN KEY(store_id,payment_component_id) REFERENCES payment_components(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,cheque_id) REFERENCES cheques(store_id,id) ON DELETE RESTRICT
);
CREATE TRIGGER trg_payment_component_cheque_link_valid
BEFORE INSERT ON payment_component_cheque_links
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM payment_components pc
    JOIN payments p ON p.store_id=pc.store_id AND p.id=pc.payment_id
    JOIN cheques c ON c.store_id=pc.store_id
    WHERE pc.store_id=NEW.store_id AND pc.id=NEW.payment_component_id
      AND c.id=NEW.cheque_id AND c.source_payment_component_id=pc.id
      AND pc.instrument_type='cheque'
      AND ((p.direction='in' AND c.direction='received') OR (p.direction='out' AND c.direction='issued'))
  ) THEN RAISE(ABORT,'cheque link must match payment component and direction') END;
END;

DROP TRIGGER trg_cheque_component_consistency;
CREATE TRIGGER trg_cheque_component_consistency
BEFORE UPDATE OF cheque_id ON payment_components
WHEN NEW.instrument_type='cheque'
BEGIN
  SELECT CASE WHEN NEW.cheque_id IS NULL OR NOT EXISTS (
    SELECT 1 FROM payment_component_cheque_links l
    WHERE l.store_id=NEW.store_id AND l.payment_component_id=NEW.id AND l.cheque_id=NEW.cheque_id
  ) THEN RAISE(ABORT,'cheque component requires FK-backed cheque link') END;
END;

CREATE TABLE expense_cashbox_links (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_id TEXT NOT NULL,
  financial_account_id TEXT NOT NULL,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,document_id),
  FOREIGN KEY(store_id,document_id) REFERENCES expense_document_details(store_id,document_id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,financial_account_id) REFERENCES financial_accounts(store_id,id) ON DELETE RESTRICT
);
CREATE TRIGGER trg_expense_cashbox_link_kind
BEFORE INSERT ON expense_cashbox_links
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM financial_accounts fa WHERE fa.store_id=NEW.store_id
      AND fa.id=NEW.financial_account_id AND fa.account_kind='cashbox' AND fa.is_active=1
  ) THEN RAISE(ABORT,'expense cashbox link must target an active cashbox') END;
END;

DROP TRIGGER trg_cash_expense_requires_cashbox_on_finalize;
CREATE TRIGGER trg_cash_expense_requires_cashbox_on_finalize
BEFORE UPDATE OF status ON documents
WHEN OLD.status='draft' AND NEW.status='finalized' AND NEW.document_type='cash_expense'
BEGIN
  SELECT CASE WHEN NEW.status<>'finalized' OR NOT EXISTS (
    SELECT 1 FROM expense_cashbox_links l
    JOIN expense_document_details ed ON ed.store_id=l.store_id AND ed.document_id=l.document_id
    WHERE l.store_id=NEW.store_id AND l.document_id=NEW.id
      AND l.financial_account_id=ed.cashbox_financial_account_id
  ) THEN RAISE(ABORT,'Stage 1 cash expense requires FK-backed selected cashbox') END;
END;
