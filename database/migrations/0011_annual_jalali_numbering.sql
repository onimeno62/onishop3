-- Migration 0011: annual Jalali document numbering and immutable number allocations (D-125).
-- The caller must reserve/increment a sequence and insert its allocation in one BEGIN IMMEDIATE transaction.

ALTER TABLE numbering_sequences
  ADD COLUMN jalali_year INTEGER
  CHECK(jalali_year IS NULL OR (typeof(jalali_year)='integer' AND jalali_year>0));

CREATE UNIQUE INDEX ux_numbering_sequences_annual_scope
ON numbering_sequences(store_id,document_type,jalali_year)
WHERE jalali_year IS NOT NULL;

CREATE TRIGGER trg_numbering_sequence_requires_annual_scope
BEFORE INSERT ON numbering_sequences
BEGIN
  SELECT CASE WHEN NEW.jalali_year IS NULL OR NEW.scope_key<>'jalali:'||NEW.jalali_year
    THEN RAISE(ABORT,'numbering sequence requires its Jalali year scope') END;
END;

CREATE TRIGGER trg_numbering_sequence_identity_immutable
BEFORE UPDATE OF store_id,document_type,scope_key,jalali_year ON numbering_sequences
WHEN NEW.store_id<>OLD.store_id OR NEW.document_type<>OLD.document_type
  OR NEW.scope_key<>OLD.scope_key OR NEW.jalali_year IS NOT OLD.jalali_year
BEGIN SELECT RAISE(ABORT,'numbering sequence scope is immutable'); END;

CREATE TRIGGER trg_numbering_sequence_monotonic
BEFORE UPDATE OF next_number ON numbering_sequences
WHEN NEW.next_number<=OLD.next_number
BEGIN SELECT RAISE(ABORT,'annual document numbering cannot be reset or reused'); END;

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
  UNIQUE(store_id,final_number),
  FOREIGN KEY(store_id,document_id) REFERENCES documents(store_id,id) ON DELETE RESTRICT,
  FOREIGN KEY(store_id,numbering_sequence_id) REFERENCES numbering_sequences(store_id,id) ON DELETE RESTRICT
);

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
