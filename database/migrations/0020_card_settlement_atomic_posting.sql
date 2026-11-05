-- Migration 0020: fail-closed atomic card-settlement bundle verification (D-124).
-- The application inserts both custody movements and the posted journal in one
-- transaction, then inserts one confirmation row as its final operation.

CREATE UNIQUE INDEX ux_one_settlement_movement_per_account
ON financial_account_movements(store_id,settlement_event_id,financial_account_id)
WHERE settlement_event_id IS NOT NULL;

CREATE TRIGGER trg_settlement_movement_full_match
BEFORE INSERT ON financial_account_movements
WHEN NEW.settlement_event_id IS NOT NULL
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM payment_settlement_events s
    WHERE s.store_id=NEW.store_id AND s.id=NEW.settlement_event_id
      AND s.business_event_id=NEW.business_event_id
      AND s.payment_component_id=NEW.payment_component_id
      AND (
        (NEW.financial_account_id=s.from_financial_account_id AND NEW.amount_delta_rial=-s.gross_amount_rial)
        OR (NEW.financial_account_id=s.to_financial_account_id AND NEW.amount_delta_rial=s.net_amount_rial)
      )
  ) THEN RAISE(ABORT,'settlement movement must match its event, component, account and gross/net amount') END;
END;

CREATE TABLE payment_settlement_postings (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  settlement_event_id TEXT NOT NULL,
  clearing_movement_id TEXT NOT NULL,
  bank_movement_id TEXT NOT NULL,
  journal_entry_id TEXT NOT NULL,
  confirmed_at_utc_us INTEGER NOT NULL CHECK(typeof(confirmed_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,settlement_event_id),
  UNIQUE(store_id,clearing_movement_id),
  UNIQUE(store_id,bank_movement_id),
  UNIQUE(store_id,journal_entry_id),
  FOREIGN KEY(store_id,settlement_event_id) REFERENCES payment_settlement_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,clearing_movement_id) REFERENCES financial_account_movements(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,bank_movement_id) REFERENCES financial_account_movements(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,journal_entry_id) REFERENCES journal_entries(store_id,id) ON DELETE RESTRICT,
  CHECK(clearing_movement_id<>bank_movement_id)
);

CREATE TRIGGER trg_settlement_posting_requires_complete_bundle
BEFORE INSERT ON payment_settlement_postings
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1
    FROM payment_settlement_events s
    JOIN financial_account_movements cm ON cm.store_id=s.store_id AND cm.id=NEW.clearing_movement_id
    JOIN financial_account_movements bm ON bm.store_id=s.store_id AND bm.id=NEW.bank_movement_id
    WHERE s.store_id=NEW.store_id AND s.id=NEW.settlement_event_id
      AND cm.settlement_event_id=s.id AND cm.business_event_id=s.business_event_id
      AND cm.payment_component_id=s.payment_component_id
      AND cm.financial_account_id=s.from_financial_account_id
      AND cm.amount_delta_rial=-s.gross_amount_rial
      AND bm.settlement_event_id=s.id AND bm.business_event_id=s.business_event_id
      AND bm.payment_component_id=s.payment_component_id
      AND bm.financial_account_id=s.to_financial_account_id
      AND bm.amount_delta_rial=s.net_amount_rial
      AND cm.id<>bm.id
  ) THEN RAISE(ABORT,'settlement confirmation requires exact gross clearing outflow and net bank inflow') END;

  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM payment_settlement_events s
    JOIN journal_entries je ON je.store_id=s.store_id AND je.id=NEW.journal_entry_id
    WHERE s.store_id=NEW.store_id AND s.id=NEW.settlement_event_id
      AND je.business_event_id=s.business_event_id AND je.status='posted'
  ) THEN RAISE(ABORT,'settlement confirmation requires its posted journal entry') END;

  SELECT CASE WHEN EXISTS (
    SELECT 1 FROM payment_settlement_events s
    JOIN journal_entries je ON je.store_id=s.store_id AND je.id=NEW.journal_entry_id
    JOIN account_mappings am ON am.store_id=je.store_id AND am.mapping_version_id=je.mapping_version_id
      AND am.event_type='financial_transfer'
    WHERE s.store_id=NEW.store_id AND s.id=NEW.settlement_event_id
      AND (
        (am.line_role='card_clearing_credit' AND (
          am.debit_credit<>'credit' OR
          COALESCE((SELECT SUM(jl.credit_rial) FROM journal_lines jl
            WHERE jl.store_id=je.store_id AND jl.journal_entry_id=je.id
              AND jl.ledger_account_id=am.ledger_account_id AND jl.debit_rial=0),0)<>s.gross_amount_rial
        ))
        OR (am.line_role='bank_deposit' AND (
          am.debit_credit<>'debit' OR
          COALESCE((SELECT SUM(jl.debit_rial) FROM journal_lines jl
            WHERE jl.store_id=je.store_id AND jl.journal_entry_id=je.id
              AND jl.ledger_account_id=am.ledger_account_id AND jl.credit_rial=0),0)<>s.net_amount_rial
        ))
        OR (am.line_role='card_fee' AND (
          am.debit_credit<>'debit' OR
          COALESCE((SELECT SUM(jl.debit_rial) FROM journal_lines jl
            WHERE jl.store_id=je.store_id AND jl.journal_entry_id=je.id
              AND jl.ledger_account_id=am.ledger_account_id AND jl.credit_rial=0),0)<>s.fee_amount_rial
        ))
      )
  ) THEN RAISE(ABORT,'settlement journal must contain exact mapped gross clearing credit, net bank debit and fee debit') END;

  SELECT CASE WHEN (
    SELECT COUNT(*) FROM account_mappings am
    JOIN journal_entries je ON je.store_id=am.store_id AND je.mapping_version_id=am.mapping_version_id
    WHERE je.store_id=NEW.store_id AND je.id=NEW.journal_entry_id
      AND am.event_type='financial_transfer'
      AND am.line_role IN ('card_clearing_credit','bank_deposit','card_fee')
  )<>3 THEN RAISE(ABORT,'mapping must define all three card settlement journal roles') END;
END;

CREATE TRIGGER trg_settlement_posting_immutable_update
BEFORE UPDATE ON payment_settlement_postings
BEGIN SELECT RAISE(ABORT,'settlement posting confirmations are immutable'); END;
CREATE TRIGGER trg_settlement_posting_immutable_delete
BEFORE DELETE ON payment_settlement_postings
BEGIN SELECT RAISE(ABORT,'settlement posting confirmations cannot be deleted'); END;

CREATE VIEW v_card_settlement_posting_status AS
SELECT s.store_id,s.id AS settlement_event_id,s.business_event_id,
       s.gross_amount_rial,s.fee_amount_rial,s.net_amount_rial,
       CASE WHEN p.id IS NULL THEN 'pending' ELSE 'posted' END AS posting_status,
       p.confirmed_at_utc_us
FROM payment_settlement_events s
LEFT JOIN payment_settlement_postings p
  ON p.store_id=s.store_id AND p.settlement_event_id=s.id;
