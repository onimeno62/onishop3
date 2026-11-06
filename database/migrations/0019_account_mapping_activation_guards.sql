-- Migration 0019: make store mapping activation unambiguous, approved and date-effective.

-- A store has exactly one currently active mapping version. Retire the old
-- version before activating its replacement in the same application transaction.
CREATE UNIQUE INDEX ux_one_active_account_mapping_version_per_store
ON account_mapping_versions(store_id)
WHERE status='active';

CREATE TRIGGER trg_account_mapping_activation_requires_approval_timestamp
BEFORE UPDATE OF status ON account_mapping_versions
WHEN OLD.status='draft' AND NEW.status='active'
BEGIN
  SELECT CASE WHEN NEW.approved_at_utc_us IS NULL
    OR typeof(NEW.approved_at_utc_us)<>'integer'
    THEN RAISE(ABORT,'account mapping version activation requires an approval timestamp') END;

  SELECT CASE WHEN EXISTS (
    SELECT 1
    FROM account_mappings am
    JOIN ledger_accounts la
      ON la.store_id=am.store_id AND la.id=am.ledger_account_id
    WHERE am.store_id=NEW.store_id
      AND am.mapping_version_id=NEW.id
      AND la.is_active<>1
  ) THEN RAISE(ABORT,'active account mapping version cannot reference inactive ledger accounts') END;
END;

CREATE TRIGGER trg_active_mapping_approval_timestamp_immutable
BEFORE UPDATE OF approved_at_utc_us ON account_mapping_versions
WHEN OLD.status IN ('active','retired')
 AND NEW.approved_at_utc_us IS NOT OLD.approved_at_utc_us
BEGIN
  SELECT RAISE(ABORT,'approved mapping timestamp is immutable after activation');
END;

-- A mapping version cannot be used to post a journal before its Jalali
-- effective date, even if the version is already active today.
CREATE TRIGGER trg_journal_mapping_version_effective_date
BEFORE UPDATE OF status ON journal_entries
WHEN OLD.status='draft' AND NEW.status='posted'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1
    FROM account_mapping_versions mv
    JOIN business_events e ON e.store_id=mv.store_id
    WHERE mv.store_id=NEW.store_id
      AND mv.id=NEW.mapping_version_id
      AND mv.status='active'
      AND (mv.effective_jy,mv.effective_jm,mv.effective_jd)
        <= (e.effective_jy,e.effective_jm,e.effective_jd)
      AND e.id=NEW.business_event_id
  ) THEN RAISE(ABORT,'journal mapping version must be active and effective on or before the business event date') END;
END;
