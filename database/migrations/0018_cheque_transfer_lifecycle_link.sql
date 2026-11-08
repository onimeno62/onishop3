-- Migration 0018: connect received-cheque transfer history to its later lifecycle events (D-122).

ALTER TABLE cheque_events
  ADD COLUMN transfer_event_id TEXT
  REFERENCES cheque_transfer_events(id) ON DELETE RESTRICT;

-- A transfer's business event is the authoritative audit envelope: its actor and
-- effective Jalali date must match the transfer record.
CREATE TRIGGER trg_cheque_transfer_event_matches_business_event
BEFORE INSERT ON cheque_transfer_events
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e
    WHERE e.store_id=NEW.store_id
      AND e.id=NEW.business_event_id
      AND e.event_type='cheque_status_changed'
      AND e.effective_jy=NEW.transfer_jy
      AND e.effective_jm=NEW.transfer_jm
      AND e.effective_jd=NEW.transfer_jd
      AND e.actor_id=NEW.actor_id
  ) THEN RAISE(ABORT,'cheque transfer actor and Jalali date must match its audit business event') END;

  SELECT CASE WHEN EXISTS (
    SELECT 1 FROM cheque_transfer_events prior
    WHERE prior.store_id=NEW.store_id AND prior.cheque_id=NEW.cheque_id
      AND prior.transfer_sequence=NEW.transfer_sequence-1
      AND (NEW.transfer_jy,NEW.transfer_jm,NEW.transfer_jd)
        < (prior.transfer_jy,prior.transfer_jm,prior.transfer_jd)
  ) THEN RAISE(ABORT,'cheque transfer dates cannot move backwards in the holder chain') END;

  SELECT CASE WHEN EXISTS (
    SELECT 1 FROM cheque_events ce
    WHERE ce.store_id=NEW.store_id AND ce.cheque_id=NEW.cheque_id
      AND ce.event_type IN ('collected','bounced','returned','cancelled','replaced')
  ) THEN RAISE(ABORT,'received cheque cannot be transferred after a terminal lifecycle event') END;
END;

-- Collection, bounce or return after endorsement must point to the latest
-- transfer event. This makes the terminal event traceable to the holder chain.
CREATE TRIGGER trg_cheque_terminal_event_transfer_link
BEFORE INSERT ON cheque_events
WHEN NEW.event_type IN ('collected','bounced','returned')
BEGIN
  SELECT CASE WHEN EXISTS (
    SELECT 1 FROM cheque_transfer_events t
    WHERE t.store_id=NEW.store_id AND t.cheque_id=NEW.cheque_id
  ) AND NOT EXISTS (
    SELECT 1 FROM cheque_transfer_events t
    WHERE t.store_id=NEW.store_id
      AND t.cheque_id=NEW.cheque_id
      AND t.id=NEW.transfer_event_id
      AND t.transfer_sequence=(
        SELECT MAX(latest.transfer_sequence)
        FROM cheque_transfer_events latest
        WHERE latest.store_id=NEW.store_id AND latest.cheque_id=NEW.cheque_id
      )
  ) THEN RAISE(ABORT,'cheque collection, bounce or return must reference the latest transfer in its holder chain') END;

  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e
    WHERE e.store_id=NEW.store_id
      AND e.id=NEW.business_event_id
      AND e.event_type='cheque_status_changed'
      AND e.effective_jy=NEW.event_jy
      AND e.effective_jm=NEW.event_jm
      AND e.effective_jd=NEW.event_jd
  ) THEN RAISE(ABORT,'cheque terminal event date must match its audit business event') END;
END;

CREATE TRIGGER trg_cheque_event_transfer_reference_valid
BEFORE INSERT ON cheque_events
WHEN NEW.transfer_event_id IS NOT NULL
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM cheque_transfer_events t
    WHERE t.store_id=NEW.store_id
      AND t.cheque_id=NEW.cheque_id
      AND t.id=NEW.transfer_event_id
  ) THEN RAISE(ABORT,'cheque lifecycle transfer reference must belong to the same cheque and store') END;
END;
