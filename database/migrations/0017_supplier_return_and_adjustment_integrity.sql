-- Migration 0017: close supplier-return provenance/order gaps and require mapped posting
-- for positive inventory adjustments (D-117, D-119, D-120, D-016).

-- A supplier-return movement may be split across origin layers, but allocations
-- against that movement cannot exceed its actual outbound quantity.
CREATE TRIGGER trg_supplier_return_allocation_movement_cap
BEFORE INSERT ON inventory_origin_allocations
WHEN NEW.allocation_type='supplier_return'
BEGIN
  SELECT CASE WHEN (
    COALESCE((
      SELECT SUM(a.quantity)
      FROM inventory_origin_allocations a
      WHERE a.store_id=NEW.store_id
        AND a.stock_movement_id=NEW.stock_movement_id
        AND a.allocation_type='supplier_return'
    ),0) + NEW.quantity
  ) > (
    SELECT -m.quantity_delta
    FROM stock_movements m
    WHERE m.store_id=NEW.store_id AND m.id=NEW.stock_movement_id
      AND m.movement_type='supplier_return_out'
  )
  THEN RAISE(ABORT,'supplier-return origin allocations cannot exceed the linked outbound movement quantity') END;
END;

-- The WAC event, FIFO allocation, source purchase layer and stock movement
-- must describe the same product and the same finalized business event/date.
CREATE TRIGGER trg_supplier_return_cost_event_full_provenance
BEFORE INSERT ON stock_cost_events
WHEN NEW.event_type='supplier_return'
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1
    FROM inventory_origin_allocations a
    JOIN inventory_origin_layers l
      ON l.store_id=a.store_id AND l.id=a.origin_layer_id
    JOIN stock_movements m
      ON m.store_id=a.store_id AND m.id=a.stock_movement_id
    JOIN business_events e
      ON e.store_id=m.store_id AND e.id=m.business_event_id
    WHERE a.store_id=NEW.store_id
      AND a.id=NEW.origin_allocation_id
      AND a.allocation_type='supplier_return'
      AND l.origin_kind='purchase'
      AND l.purchase_document_line_id IS NOT NULL
      AND l.product_id=NEW.product_id
      AND m.product_id=NEW.product_id
      AND m.business_event_id=NEW.business_event_id
      AND m.movement_type='supplier_return_out'
      AND m.quantity_delta=-a.quantity
      AND m.effective_jy=NEW.effective_jy
      AND m.effective_jm=NEW.effective_jm
      AND m.effective_jd=NEW.effective_jd
      AND e.effective_jy=NEW.effective_jy
      AND e.effective_jm=NEW.effective_jm
      AND e.effective_jd=NEW.effective_jd
  ) THEN RAISE(ABORT,'supplier-return WAC event must match its purchase-origin allocation, product, outbound movement and business event') END;

  -- A snapshot from later in the same Jalali day is future state, not a valid
  -- valuation basis for this return. Compare immutable posting sequence too.
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1
    FROM stock_cost_snapshots s
    JOIN stock_cost_events through_cost_event
      ON through_cost_event.store_id=s.store_id
     AND through_cost_event.id=s.through_cost_event_id
    JOIN business_events through_event
      ON through_event.store_id=through_cost_event.store_id
     AND through_event.id=through_cost_event.business_event_id
    WHERE s.store_id=NEW.store_id
      AND s.id=NEW.valuation_snapshot_id
      AND s.cost_pool_id=NEW.cost_pool_id
      AND s.product_id=NEW.product_id
      AND s.quantity_on_hand>0
      AND (
        (through_event.effective_jy,through_event.effective_jm,through_event.effective_jd)
          < (NEW.effective_jy,NEW.effective_jm,NEW.effective_jd)
        OR (
          (through_event.effective_jy,through_event.effective_jm,through_event.effective_jd)
            = (NEW.effective_jy,NEW.effective_jm,NEW.effective_jd)
          AND through_event.stable_posting_sequence<=NEW.stable_posting_sequence
        )
      )
  ) THEN RAISE(ABORT,'supplier-return valuation snapshot must be positive-stock historical state at or before the return posting sequence') END;
END;

-- A positive adjustment is a financial event, not just a quantity/value row.
-- Its business event must already have a balanced journal posted through an
-- active mapping version and an open period (enforced by journal posting guards).
CREATE TRIGGER trg_positive_adjustment_requires_posted_journal
BEFORE INSERT ON stock_cost_events
WHEN NEW.event_type='positive_adjustment'
 AND NOT EXISTS (
   SELECT 1 FROM journal_entries je
   WHERE je.store_id=NEW.store_id
     AND je.business_event_id=NEW.business_event_id
     AND je.status='posted'
 )
BEGIN
  SELECT RAISE(ABORT,'positive inventory adjustment requires its balanced journal posted through an active mapping version and open period');
END;
