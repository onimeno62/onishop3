-- Migration 0007: immutable master snapshots and complete payment allocation guards.

CREATE TRIGGER trg_origin_layers_append_only_update
BEFORE UPDATE ON inventory_origin_layers BEGIN SELECT RAISE(ABORT,'inventory origin layers are immutable'); END;
CREATE TRIGGER trg_origin_layers_append_only_delete
BEFORE DELETE ON inventory_origin_layers BEGIN SELECT RAISE(ABORT,'inventory origin layers cannot be deleted'); END;

CREATE TRIGGER trg_payment_allocation_requires_draft_payment
BEFORE INSERT ON payment_allocations
BEGIN
  SELECT CASE WHEN EXISTS (
    SELECT 1 FROM payment_components pc JOIN payments p
      ON p.store_id=pc.store_id AND p.id=pc.payment_id
    WHERE pc.store_id=NEW.store_id AND pc.id=NEW.payment_component_id AND p.status<>'draft'
  ) THEN RAISE(ABORT,'allocations must be completed before payment confirmation') END;
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM payment_components pc JOIN payments p
      ON p.store_id=pc.store_id AND p.id=pc.payment_id
    JOIN obligations o ON o.store_id=NEW.store_id AND o.id=NEW.obligation_id
    WHERE pc.store_id=NEW.store_id AND pc.id=NEW.payment_component_id
      AND p.person_id=o.person_id
  ) THEN RAISE(ABORT,'payment and obligation must belong to the same person') END;
END;

CREATE TRIGGER trg_account_mapping_active_version_immutable_update
BEFORE UPDATE ON account_mappings
WHEN EXISTS (
  SELECT 1 FROM account_mapping_versions mv
  WHERE mv.store_id=OLD.store_id AND mv.id=OLD.mapping_version_id AND mv.status IN ('active','retired')
)
BEGIN SELECT RAISE(ABORT,'mappings in active/retired versions are immutable; create a new version'); END;
CREATE TRIGGER trg_account_mapping_active_version_immutable_delete
BEFORE DELETE ON account_mappings
WHEN EXISTS (
  SELECT 1 FROM account_mapping_versions mv
  WHERE mv.store_id=OLD.store_id AND mv.id=OLD.mapping_version_id AND mv.status IN ('active','retired')
)
BEGIN SELECT RAISE(ABORT,'mappings in active/retired versions cannot be deleted'); END;

CREATE TRIGGER trg_account_mapping_version_transition
BEFORE UPDATE ON account_mapping_versions
WHEN NOT (OLD.status='draft' AND NEW.status='active')
 AND NOT (OLD.status='active' AND NEW.status='retired')
BEGIN SELECT RAISE(ABORT,'invalid or immutable account mapping version transition'); END;
CREATE TRIGGER trg_account_mapping_version_fields_immutable
BEFORE UPDATE OF version_no,effective_jy,effective_jm,effective_jd,created_at_utc_us ON account_mapping_versions
WHEN OLD.status IN ('active','retired')
BEGIN SELECT RAISE(ABORT,'approved account mapping version fields are immutable'); END;
CREATE TRIGGER trg_account_mapping_version_delete_restricted
BEFORE DELETE ON account_mapping_versions
WHEN OLD.status IN ('active','retired')
BEGIN SELECT RAISE(ABORT,'active or retired mapping versions cannot be deleted'); END;

CREATE TRIGGER trg_account_mapping_version_activation_requires_rows
BEFORE UPDATE OF status ON account_mapping_versions
WHEN OLD.status='draft' AND NEW.status='active'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM account_mappings am WHERE am.store_id=NEW.store_id AND am.mapping_version_id=NEW.id
  ) THEN RAISE(ABORT,'cannot activate an empty account mapping version') END;
END;

CREATE TRIGGER trg_document_revision_requires_finalized_document
BEFORE INSERT ON document_revisions
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM documents d WHERE d.store_id=NEW.store_id AND d.id=NEW.document_id AND d.status='finalized'
  ) THEN RAISE(ABORT,'document revision snapshots require a finalized document') END;
END;

CREATE TRIGGER trg_numbering_sequence_monotonic
BEFORE UPDATE OF next_number ON numbering_sequences
WHEN NEW.next_number<=OLD.next_number
BEGIN SELECT RAISE(ABORT,'document numbering sequence must only increase'); END;

CREATE TRIGGER trg_payment_component_amount_immutable_after_confirmation
BEFORE UPDATE OF amount_rial,instrument_type,financial_account_id,payment_id,line_no ON payment_components
WHEN EXISTS (
  SELECT 1 FROM payments p WHERE p.store_id=OLD.store_id AND p.id=OLD.payment_id AND p.status='confirmed'
)
BEGIN SELECT RAISE(ABORT,'confirmed payment component details are immutable'); END;
