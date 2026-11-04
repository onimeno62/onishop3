-- Migration 0013: generic chart templates, card settlement detail and cheque transfer chain (D-122..D-124).
-- Templates are global reference data. A store bootstrap copies them into its own versioned chart/mapping rows.

CREATE TABLE chart_account_templates (
  template_version INTEGER NOT NULL CHECK(template_version>0),
  account_code TEXT NOT NULL,
  parent_account_code TEXT,
  name_fa TEXT NOT NULL CHECK(length(trim(name_fa))>0),
  name_en TEXT NOT NULL CHECK(length(trim(name_en))>0),
  account_type TEXT NOT NULL CHECK(account_type IN ('asset','liability','equity','revenue','expense','contra_asset','contra_revenue')),
  normal_balance TEXT NOT NULL CHECK(normal_balance IN ('debit','credit')),
  is_required INTEGER NOT NULL DEFAULT 1 CHECK(is_required IN (0,1)),
  tax_treatment TEXT NOT NULL DEFAULT 'not_configured' CHECK(tax_treatment='not_configured'),
  PRIMARY KEY(template_version,account_code),
  FOREIGN KEY(template_version,parent_account_code)
    REFERENCES chart_account_templates(template_version,account_code) ON DELETE RESTRICT
);

CREATE TABLE chart_mapping_templates (
  template_version INTEGER NOT NULL CHECK(template_version>0),
  event_type TEXT NOT NULL,
  line_role TEXT NOT NULL,
  account_code TEXT NOT NULL,
  debit_credit TEXT NOT NULL CHECK(debit_credit IN ('debit','credit')),
  is_required INTEGER NOT NULL DEFAULT 1 CHECK(is_required IN (0,1)),
  PRIMARY KEY(template_version,event_type,line_role),
  FOREIGN KEY(template_version,account_code)
    REFERENCES chart_account_templates(template_version,account_code) ON DELETE RESTRICT
);

ALTER TABLE payment_settlement_events
  ADD COLUMN gross_amount_rial INTEGER CHECK(gross_amount_rial IS NULL OR (typeof(gross_amount_rial)='integer' AND gross_amount_rial>0));
ALTER TABLE payment_settlement_events
  ADD COLUMN fee_amount_rial INTEGER CHECK(fee_amount_rial IS NULL OR (typeof(fee_amount_rial)='integer' AND fee_amount_rial>=0));
ALTER TABLE payment_settlement_events
  ADD COLUMN net_amount_rial INTEGER CHECK(net_amount_rial IS NULL OR (typeof(net_amount_rial)='integer' AND net_amount_rial>0));

CREATE TRIGGER trg_card_settlement_component_and_bank_match
BEFORE INSERT ON payment_settlement_events
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1
    FROM payment_components pc
    JOIN card_terminals t ON t.store_id=pc.store_id AND t.id=pc.card_terminal_id
    JOIN bank_accounts b ON b.store_id=t.store_id AND b.id=t.destination_bank_account_id
    WHERE pc.store_id=NEW.store_id AND pc.id=NEW.payment_component_id
      AND pc.instrument_type='card_terminal'
      AND pc.financial_account_id=NEW.from_financial_account_id
      AND b.financial_account_id=NEW.to_financial_account_id
      AND t.is_active=1 AND b.is_active=1
  ) THEN RAISE(ABORT,'card settlement must move funds from its terminal clearing account to its configured destination bank') END;

  SELECT CASE WHEN NEW.gross_amount_rial IS NULL OR NEW.fee_amount_rial IS NULL OR NEW.net_amount_rial IS NULL
    OR NEW.amount_rial<>NEW.gross_amount_rial
    OR NEW.gross_amount_rial-NEW.fee_amount_rial<>NEW.net_amount_rial
    THEN RAISE(ABORT,'card settlement must record matching gross, fee and net amounts') END;

  SELECT CASE WHEN (
    COALESCE((SELECT SUM(s.gross_amount_rial) FROM payment_settlement_events s
      WHERE s.store_id=NEW.store_id AND s.payment_component_id=NEW.payment_component_id),0)
    + NEW.gross_amount_rial
  ) > (SELECT amount_rial FROM payment_components WHERE store_id=NEW.store_id AND id=NEW.payment_component_id)
  THEN RAISE(ABORT,'partial and aggregated card settlements cannot exceed the original card receipt') END;
END;

CREATE TRIGGER trg_card_settlement_amounts_immutable
BEFORE UPDATE ON payment_settlement_events
BEGIN SELECT RAISE(ABORT,'card settlement events are immutable; corrections require linked events'); END;
CREATE TRIGGER trg_card_settlement_delete_restricted
BEFORE DELETE ON payment_settlement_events
BEGIN SELECT RAISE(ABORT,'card settlement events cannot be deleted'); END;

CREATE TRIGGER trg_settlement_movement_matches_gross_and_net
BEFORE INSERT ON financial_account_movements
WHEN NEW.settlement_event_id IS NOT NULL
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM payment_settlement_events s
    WHERE s.store_id=NEW.store_id AND s.id=NEW.settlement_event_id
      AND ((NEW.financial_account_id=s.from_financial_account_id AND NEW.amount_delta_rial=-s.gross_amount_rial)
        OR (NEW.financial_account_id=s.to_financial_account_id AND NEW.amount_delta_rial=s.net_amount_rial))
  ) THEN RAISE(ABORT,'settlement movements must record gross clearing outflow and net bank inflow') END;
END;

CREATE TABLE cheque_transfer_events (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  cheque_id TEXT NOT NULL,
  business_event_id TEXT NOT NULL,
  transfer_sequence INTEGER NOT NULL CHECK(typeof(transfer_sequence)='integer' AND transfer_sequence>0),
  transfer_type TEXT NOT NULL CHECK(transfer_type IN ('transfer','endorsement')),
  from_holder_person_id TEXT NOT NULL,
  to_holder_person_id TEXT NOT NULL,
  transfer_jy INTEGER NOT NULL CHECK(transfer_jy>0),
  transfer_jm INTEGER NOT NULL CHECK(transfer_jm BETWEEN 1 AND 12),
  transfer_jd INTEGER NOT NULL CHECK(transfer_jd BETWEEN 1 AND 31),
  amount_rial INTEGER NOT NULL CHECK(typeof(amount_rial)='integer' AND amount_rial>0),
  actor_id TEXT NOT NULL CHECK(length(trim(actor_id))>0),
  reference TEXT,
  created_at_utc_us INTEGER NOT NULL CHECK(typeof(created_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,cheque_id,transfer_sequence),
  FOREIGN KEY(store_id,cheque_id) REFERENCES cheques(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,business_event_id) REFERENCES business_events(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,from_holder_person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,to_holder_person_id) REFERENCES persons(store_id,id) ON DELETE RESTRICT,
  CHECK(from_holder_person_id<>to_holder_person_id)
);

CREATE TRIGGER trg_cheque_transfer_chain_valid
BEFORE INSERT ON cheque_transfer_events
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM cheques c
    WHERE c.store_id=NEW.store_id AND c.id=NEW.cheque_id
      AND c.direction='received' AND c.amount_rial=NEW.amount_rial
      AND ((NEW.transfer_sequence=1 AND c.person_id=NEW.from_holder_person_id)
        OR (NEW.transfer_sequence>1 AND EXISTS (
          SELECT 1 FROM cheque_transfer_events prior
          WHERE prior.store_id=NEW.store_id AND prior.cheque_id=NEW.cheque_id
            AND prior.transfer_sequence=NEW.transfer_sequence-1
            AND prior.to_holder_person_id=NEW.from_holder_person_id
        )))
      AND NEW.transfer_sequence=COALESCE((
        SELECT MAX(prior.transfer_sequence)+1 FROM cheque_transfer_events prior
        WHERE prior.store_id=NEW.store_id AND prior.cheque_id=NEW.cheque_id
      ),1)
  ) THEN RAISE(ABORT,'cheque transfer must continue the received-cheque holder chain in sequence') END;
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e WHERE e.store_id=NEW.store_id AND e.id=NEW.business_event_id
      AND e.event_type='cheque_status_changed'
  ) THEN RAISE(ABORT,'cheque transfer requires a cheque lifecycle business event') END;
END;

CREATE TRIGGER trg_cheque_transfer_append_only_update
BEFORE UPDATE ON cheque_transfer_events
BEGIN SELECT RAISE(ABORT,'cheque transfer history is immutable'); END;
CREATE TRIGGER trg_cheque_transfer_append_only_delete
BEFORE DELETE ON cheque_transfer_events
BEGIN SELECT RAISE(ABORT,'cheque transfer history cannot be deleted'); END;
