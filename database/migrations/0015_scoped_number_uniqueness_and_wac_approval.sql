-- Migration 0015: scope document display-number uniqueness correctly and lock approved WAC previews.
-- D-125 scope is store + document type + Jalali year, not a store-global display number.

DROP TRIGGER trg_document_number_allocation_matches_scope;
DROP TRIGGER trg_document_number_allocation_append_only_update;
DROP TRIGGER trg_document_number_allocation_append_only_delete;
DROP TRIGGER trg_document_finalization_requires_number_allocation;

ALTER TABLE document_number_allocations RENAME TO document_number_allocations_v11;

CREATE TABLE document_number_allocations (
  id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL,
  document_id TEXT NOT NULL,
  numbering_sequence_id TEXT NOT NULL,
  document_type TEXT NOT NULL,
  jalali_year INTEGER NOT NULL CHECK(typeof(jalali_year)='integer' AND jalali_year>0),
  sequence_number INTEGER NOT NULL CHECK(typeof(sequence_number)='integer' AND sequence_number>0),
  final_number TEXT NOT NULL CHECK(length(trim(final_number))>0),
  allocated_at_utc_us INTEGER NOT NULL CHECK(typeof(allocated_at_utc_us)='integer'),
  UNIQUE(store_id,id),
  UNIQUE(store_id,document_id),
  UNIQUE(store_id,document_type,jalali_year,sequence_number),
  UNIQUE(store_id,document_type,jalali_year,final_number),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,numbering_sequence_id) REFERENCES numbering_sequences(store_id,id) ON DELETE RESTRICT
);

INSERT INTO document_number_allocations
(id,store_id,document_id,numbering_sequence_id,document_type,jalali_year,sequence_number,final_number,allocated_at_utc_us)
SELECT id,store_id,document_id,numbering_sequence_id,document_type,jalali_year,sequence_number,final_number,allocated_at_utc_us
FROM document_number_allocations_v11;

DROP TABLE document_number_allocations_v11;

CREATE TRIGGER trg_document_number_allocation_matches_scope
BEFORE INSERT ON document_number_allocations
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM documents d
    JOIN numbering_sequences ns ON ns.store_id=d.store_id
    WHERE d.store_id=NEW.store_id AND d.id=NEW.document_id AND d.status='draft'
      AND d.document_type=NEW.document_type AND d.document_jy=NEW.jalali_year
      AND ns.id=NEW.numbering_sequence_id AND ns.document_type=NEW.document_type
      AND ns.jalali_year=NEW.jalali_year AND ns.next_number=NEW.sequence_number+1
  ) THEN RAISE(ABORT,'number allocation must match draft document and atomically consumed annual sequence') END;
END;

CREATE TRIGGER trg_document_number_allocation_append_only_update
BEFORE UPDATE ON document_number_allocations
BEGIN SELECT RAISE(ABORT,'document number allocations are immutable'); END;
CREATE TRIGGER trg_document_number_allocation_append_only_delete
BEFORE DELETE ON document_number_allocations
BEGIN SELECT RAISE(ABORT,'document number allocations cannot be deleted or reused'); END;

CREATE TRIGGER trg_document_finalization_requires_number_allocation
BEFORE UPDATE OF status ON documents
WHEN OLD.status='draft' AND NEW.status='finalized'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM document_number_allocations a
    WHERE a.store_id=NEW.store_id AND a.document_id=NEW.id
      AND a.document_type=NEW.document_type AND a.jalali_year=NEW.document_jy
      AND a.final_number=NEW.final_number
  ) THEN RAISE(ABORT,'finalized document requires immutable annual Jalali number allocation') END;
END;

CREATE TRIGGER trg_cost_recalculation_must_start_staging
BEFORE INSERT ON cost_recalculation_runs
WHEN NEW.status<>'staging'
BEGIN SELECT RAISE(ABORT,'WAC recalculation must start in staging before preview and approval'); END;

CREATE TRIGGER trg_cost_recalculation_approved_inputs_immutable
BEFORE UPDATE ON cost_recalculation_runs
WHEN OLD.status='approved' AND (
  NEW.cost_pool_id IS NOT OLD.cost_pool_id OR NEW.product_id IS NOT OLD.product_id
  OR NEW.from_effective_jy IS NOT OLD.from_effective_jy
  OR NEW.from_effective_jm IS NOT OLD.from_effective_jm
  OR NEW.from_effective_jd IS NOT OLD.from_effective_jd
  OR NEW.input_checksum IS NOT OLD.input_checksum
  OR NEW.algorithm_version IS NOT OLD.algorithm_version
  OR NEW.preview_json IS NOT OLD.preview_json
)
BEGIN SELECT RAISE(ABORT,'approved WAC preview inputs are immutable; create a new recalculation run'); END;
