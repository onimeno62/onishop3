-- Migration 0014: deterministic WAC replay order, reviewed backdated purchase replay,
-- supplier-return valuation provenance and positive-adjustment valuation inputs (D-117..D-120).

CREATE UNIQUE INDEX ux_business_events_stable_posting_sequence
ON business_events(store_id,stable_posting_sequence)
WHERE stable_posting_sequence IS NOT NULL;

CREATE TRIGGER trg_business_event_stable_sequence_monotonic
BEFORE INSERT ON business_events
WHEN NEW.stable_posting_sequence IS NOT NULL
 AND NEW.stable_posting_sequence<=COALESCE((
   SELECT MAX(stable_posting_sequence) FROM business_events
   WHERE store_id=NEW.store_id AND stable_posting_sequence IS NOT NULL
 ),0)
BEGIN SELECT RAISE(ABORT,'stable posting sequence must increase within the store'); END;

CREATE TRIGGER trg_business_event_stable_sequence_immutable
BEFORE UPDATE OF stable_posting_sequence ON business_events
WHEN OLD.stable_posting_sequence IS NOT NULL
 AND NEW.stable_posting_sequence IS NOT OLD.stable_posting_sequence
BEGIN SELECT RAISE(ABORT,'finalization sequence is immutable'); END;

ALTER TABLE stock_cost_events
  ADD COLUMN recalculation_run_id TEXT REFERENCES cost_recalculation_runs(id) ON DELETE RESTRICT;
ALTER TABLE stock_cost_events
  ADD COLUMN valuation_snapshot_id TEXT REFERENCES stock_cost_snapshots(id) ON DELETE RESTRICT;
ALTER TABLE stock_cost_events
  ADD COLUMN origin_allocation_id TEXT REFERENCES inventory_origin_allocations(id) ON DELETE RESTRICT;
ALTER TABLE stock_cost_events
  ADD COLUMN recoverable_tax_reversal_rial INTEGER NOT NULL DEFAULT 0
  CHECK(typeof(recoverable_tax_reversal_rial)='integer' AND recoverable_tax_reversal_rial>=0);
ALTER TABLE stock_cost_events
  ADD COLUMN allocated_discount_rial INTEGER NOT NULL DEFAULT 0
  CHECK(typeof(allocated_discount_rial)='integer' AND allocated_discount_rial>=0);
ALTER TABLE stock_cost_events
  ADD COLUMN allocated_landed_cost_rial INTEGER NOT NULL DEFAULT 0
  CHECK(typeof(allocated_landed_cost_rial)='integer' AND allocated_landed_cost_rial>=0);
ALTER TABLE stock_cost_events
  ADD COLUMN manual_unit_cost_rial INTEGER
  CHECK(manual_unit_cost_rial IS NULL OR (typeof(manual_unit_cost_rial)='integer' AND manual_unit_cost_rial>0));
ALTER TABLE stock_cost_events
  ADD COLUMN adjustment_reason TEXT;

CREATE TRIGGER trg_stock_cost_event_matches_finalization_sequence
BEFORE INSERT ON stock_cost_events
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1 FROM business_events e
    WHERE e.store_id=NEW.store_id AND e.id=NEW.business_event_id
      AND e.stable_posting_sequence=NEW.stable_posting_sequence
      AND e.effective_jy=NEW.effective_jy AND e.effective_jm=NEW.effective_jm AND e.effective_jd=NEW.effective_jd
  ) THEN RAISE(ABORT,'WAC event must use its business event effective date and immutable finalization sequence') END;

  SELECT CASE WHEN NEW.recalculation_run_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM cost_recalculation_runs r
    WHERE r.store_id=NEW.store_id AND r.id=NEW.recalculation_run_id
      AND r.cost_pool_id=NEW.cost_pool_id AND r.product_id=NEW.product_id
  ) THEN RAISE(ABORT,'WAC recalculation run must match store, pool and product') END;

  SELECT CASE WHEN NEW.event_type='purchase_receipt'
    AND EXISTS (
      SELECT 1 FROM stock_cost_events prior
      WHERE prior.store_id=NEW.store_id AND prior.cost_pool_id=NEW.cost_pool_id
        AND prior.product_id=NEW.product_id
        AND (prior.effective_jy,prior.effective_jm,prior.effective_jd)
          > (NEW.effective_jy,NEW.effective_jm,NEW.effective_jd)
    )
    AND NOT EXISTS (
      SELECT 1 FROM cost_recalculation_runs r
      WHERE r.store_id=NEW.store_id AND r.id=NEW.recalculation_run_id
        AND r.cost_pool_id=NEW.cost_pool_id AND r.product_id=NEW.product_id
        AND r.status IN ('approved','published')
        AND r.preview_json IS NOT NULL AND json_valid(r.preview_json)
        AND length(trim(r.input_checksum))>0
        AND (r.from_effective_jy,r.from_effective_jm,r.from_effective_jd)
          <= (NEW.effective_jy,NEW.effective_jm,NEW.effective_jd)
    )
  THEN RAISE(ABORT,'backdated purchase requires an approved, checksummed WAC impact preview') END;

  SELECT CASE WHEN NEW.event_type='supplier_return' AND (
    NEW.quantity_delta>=0 OR NEW.value_delta_rial>=0 OR NEW.origin_allocation_id IS NULL
    OR NEW.valuation_snapshot_id IS NULL
    OR NOT EXISTS (
      SELECT 1 FROM inventory_origin_allocations a
      JOIN inventory_origin_layers l ON l.store_id=a.store_id AND l.id=a.origin_layer_id
      JOIN stock_movements m ON m.store_id=a.store_id AND m.id=a.stock_movement_id
      WHERE a.store_id=NEW.store_id AND a.id=NEW.origin_allocation_id
        AND a.allocation_type='supplier_return' AND a.quantity=-NEW.quantity_delta
        AND l.origin_kind='purchase' AND l.purchase_document_line_id IS NOT NULL
        AND m.movement_type='supplier_return_out' AND m.quantity_delta=-a.quantity
    )
    OR NOT EXISTS (
      SELECT 1 FROM stock_cost_snapshots s
      JOIN stock_cost_events through_event ON through_event.store_id=s.store_id
        AND through_event.id=s.through_cost_event_id
      WHERE s.store_id=NEW.store_id AND s.id=NEW.valuation_snapshot_id
        AND s.cost_pool_id=NEW.cost_pool_id AND s.product_id=NEW.product_id
        AND s.average_cost_denominator>0
        AND (through_event.effective_jy,through_event.effective_jm,through_event.effective_jd)
          <= (NEW.effective_jy,NEW.effective_jm,NEW.effective_jd)
    )
  ) THEN RAISE(ABORT,'supplier return requires eligible purchase-origin FIFO quantity and a valid historical WAC snapshot; recoverable tax remains separate') END;

  SELECT CASE WHEN NEW.event_type='positive_adjustment' AND (
    NEW.quantity_delta<=0 OR NEW.value_delta_rial<=0
    OR NEW.origin_allocation_id IS NOT NULL
    OR NEW.adjustment_reason IS NULL OR length(trim(NEW.adjustment_reason))=0
    OR (
      EXISTS (
        SELECT 1 FROM stock_cost_snapshots s
        WHERE s.store_id=NEW.store_id AND s.cost_pool_id=NEW.cost_pool_id
          AND s.product_id=NEW.product_id AND s.quantity_on_hand>0
          AND s.id=(SELECT s2.id FROM stock_cost_snapshots s2
            WHERE s2.store_id=NEW.store_id AND s2.cost_pool_id=NEW.cost_pool_id
              AND s2.product_id=NEW.product_id
            ORDER BY s2.created_at_utc_us DESC,s2.id DESC LIMIT 1)
      )
      AND (NEW.valuation_snapshot_id IS NULL OR NEW.manual_unit_cost_rial IS NOT NULL
        OR NOT EXISTS (
          SELECT 1 FROM stock_cost_snapshots s
          WHERE s.store_id=NEW.store_id AND s.id=NEW.valuation_snapshot_id
            AND s.cost_pool_id=NEW.cost_pool_id AND s.product_id=NEW.product_id
            AND s.quantity_on_hand>0
            AND s.id=(SELECT s2.id FROM stock_cost_snapshots s2
              WHERE s2.store_id=NEW.store_id AND s2.cost_pool_id=NEW.cost_pool_id
                AND s2.product_id=NEW.product_id
              ORDER BY s2.created_at_utc_us DESC,s2.id DESC LIMIT 1)
        ))
    )
    OR (
      NOT EXISTS (
        SELECT 1 FROM stock_cost_snapshots s
        WHERE s.store_id=NEW.store_id AND s.cost_pool_id=NEW.cost_pool_id
          AND s.product_id=NEW.product_id AND s.quantity_on_hand>0
          AND s.id=(SELECT s2.id FROM stock_cost_snapshots s2
            WHERE s2.store_id=NEW.store_id AND s2.cost_pool_id=NEW.cost_pool_id
              AND s2.product_id=NEW.product_id
            ORDER BY s2.created_at_utc_us DESC,s2.id DESC LIMIT 1)
      )
      AND (NEW.valuation_snapshot_id IS NOT NULL OR NEW.manual_unit_cost_rial IS NULL)
    )
  ) THEN RAISE(ABORT,'positive adjustment requires current WAC when stock exists, otherwise manual unit cost, plus reason and no supplier-return origin') END;
END;

CREATE TRIGGER trg_cost_recalculation_preview_required_insert
BEFORE INSERT ON cost_recalculation_runs
WHEN NEW.status IN ('previewed','approved','published')
 AND (NEW.preview_json IS NULL OR NOT json_valid(NEW.preview_json) OR length(trim(NEW.input_checksum))=0)
BEGIN SELECT RAISE(ABORT,'reviewable WAC recalculation requires valid preview JSON and input checksum'); END;

CREATE TRIGGER trg_cost_recalculation_preview_required_update
BEFORE UPDATE OF status,preview_json,input_checksum ON cost_recalculation_runs
WHEN NEW.status IN ('previewed','approved','published')
 AND (NEW.preview_json IS NULL OR NOT json_valid(NEW.preview_json) OR length(trim(NEW.input_checksum))=0)
BEGIN SELECT RAISE(ABORT,'reviewable WAC recalculation requires valid preview JSON and input checksum'); END;

CREATE TRIGGER trg_cost_recalculation_status_transition
BEFORE UPDATE OF status ON cost_recalculation_runs
WHEN NOT (
  (OLD.status='staging' AND NEW.status IN ('previewed','failed'))
  OR (OLD.status='previewed' AND NEW.status IN ('approved','rejected','stale','failed'))
  OR (OLD.status='approved' AND NEW.status IN ('published','stale','failed'))
)
BEGIN SELECT RAISE(ABORT,'invalid or immutable WAC recalculation status transition'); END;

CREATE TRIGGER trg_cost_recalculation_published_immutable
BEFORE UPDATE ON cost_recalculation_runs
WHEN OLD.status='published'
BEGIN SELECT RAISE(ABORT,'published WAC recalculation runs are immutable'); END;
CREATE TRIGGER trg_cost_recalculation_published_delete
BEFORE DELETE ON cost_recalculation_runs
WHEN OLD.status='published'
BEGIN SELECT RAISE(ABORT,'published WAC recalculation runs cannot be deleted'); END;

CREATE VIEW v_stock_cost_event_order AS
SELECT e.store_id,e.cost_pool_id,e.product_id,e.id AS cost_event_id,
       e.business_event_id,e.event_type,e.quantity_delta,e.value_delta_rial,
       e.effective_jy,e.effective_jm,e.effective_jd,
       e.stable_posting_sequence,e.algorithm_version,e.recalculation_run_id
FROM stock_cost_events e
ORDER BY e.store_id,e.cost_pool_id,e.product_id,
         e.effective_jy,e.effective_jm,e.effective_jd,
         e.stable_posting_sequence,e.id;

CREATE TRIGGER trg_safe_integer_wac_event_insert
BEFORE INSERT ON stock_cost_events
WHEN NEW.quantity_delta>9007199254740991 OR NEW.quantity_delta< -9007199254740991
  OR NEW.value_delta_rial>9007199254740991 OR NEW.value_delta_rial< -9007199254740991
BEGIN SELECT RAISE(ABORT,'WAC event exceeds cross-platform safe integer range'); END;
CREATE TRIGGER trg_safe_integer_wac_snapshot_insert
BEFORE INSERT ON stock_cost_snapshots
WHEN NEW.quantity_on_hand>9007199254740991 OR NEW.inventory_value_rial>9007199254740991
  OR NEW.average_cost_numerator>9007199254740991 OR NEW.average_cost_denominator>9007199254740991
BEGIN SELECT RAISE(ABORT,'WAC snapshot exceeds cross-platform safe integer range'); END;
