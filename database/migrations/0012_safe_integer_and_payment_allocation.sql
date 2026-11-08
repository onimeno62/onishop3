-- Migration 0012: cross-platform integer bounds and deterministic payment allocation (D-121, D-126).
-- 2^53-1 is the largest integer exactly representable by IEEE-754 consumers (including JS-backed runtimes).
-- No fractional precision cap is imposed here; quantity scale remains configured per product/unit.

ALTER TABLE payments
  ADD COLUMN allocation_policy TEXT NOT NULL DEFAULT 'oldest_due_first'
  CHECK(allocation_policy IN ('oldest_due_first','manual'));

CREATE TRIGGER trg_payment_allocation_policy_draft_only
BEFORE UPDATE OF allocation_policy ON payments
WHEN OLD.allocation_policy<>NEW.allocation_policy AND OLD.status<>'draft'
BEGIN SELECT RAISE(ABORT,'payment allocation policy can only change before confirmation'); END;

CREATE UNIQUE INDEX ux_payment_allocation_order
ON payment_allocations(store_id,payment_component_id,allocation_order);

CREATE TRIGGER trg_payment_allocation_direction_and_party
BEFORE INSERT ON payment_allocations
BEGIN
  SELECT CASE WHEN NOT EXISTS (
    SELECT 1
    FROM payment_components pc
    JOIN payments p ON p.store_id=pc.store_id AND p.id=pc.payment_id
    JOIN obligations o ON o.store_id=NEW.store_id AND o.id=NEW.obligation_id
    WHERE pc.store_id=NEW.store_id AND pc.id=NEW.payment_component_id
      AND p.person_id=o.person_id
      AND ((p.direction='in' AND o.direction='person_owes_store')
        OR (p.direction='out' AND o.direction='store_owes_person'))
  ) THEN RAISE(ABORT,'payment and obligation must match the same person and debtor/creditor direction') END;

  SELECT CASE WHEN (
    COALESCE((
      SELECT SUM(pa.amount_rial)
      FROM payment_allocations pa
      JOIN payment_components pc ON pc.store_id=pa.store_id AND pc.id=pa.payment_component_id
      WHERE pc.store_id=NEW.store_id
        AND pc.payment_id=(SELECT payment_id FROM payment_components WHERE store_id=NEW.store_id AND id=NEW.payment_component_id)
    ),0) + NEW.amount_rial
  ) > (
    SELECT p.amount_rial FROM payments p
    JOIN payment_components pc ON pc.store_id=p.store_id AND pc.payment_id=p.id
    WHERE pc.store_id=NEW.store_id AND pc.id=NEW.payment_component_id
  ) THEN RAISE(ABORT,'payment allocations cannot exceed the payment total') END;

  SELECT CASE WHEN (
    SELECT p.allocation_policy FROM payments p
    JOIN payment_components pc ON pc.store_id=p.store_id AND pc.payment_id=p.id
    WHERE pc.store_id=NEW.store_id AND pc.id=NEW.payment_component_id
  )='oldest_due_first' AND EXISTS (
    SELECT 1
    FROM obligations target
    JOIN obligations older ON older.store_id=target.store_id
      AND older.person_id=target.person_id AND older.direction=target.direction
    WHERE target.store_id=NEW.store_id AND target.id=NEW.obligation_id
      AND older.id<>target.id AND older.status='open'
      AND (CASE WHEN older.due_jy IS NULL THEN 1 ELSE 0 END,
           COALESCE(older.due_jy,99999),COALESCE(older.due_jm,99),COALESCE(older.due_jd,99),
           older.created_at_utc_us,older.id)
        < (CASE WHEN target.due_jy IS NULL THEN 1 ELSE 0 END,
           COALESCE(target.due_jy,99999),COALESCE(target.due_jm,99),COALESCE(target.due_jd,99),
           target.created_at_utc_us,target.id)
      AND older.original_amount_rial > COALESCE((
        SELECT SUM(pa.amount_rial)
        FROM payment_allocations pa
        JOIN payment_components pc2 ON pc2.store_id=pa.store_id AND pc2.id=pa.payment_component_id
        JOIN payments p2 ON p2.store_id=pc2.store_id AND p2.id=pc2.payment_id
        WHERE pa.store_id=older.store_id AND pa.obligation_id=older.id
          AND (p2.status='confirmed' OR
            (p2.id=(SELECT pc3.payment_id FROM payment_components pc3
                    WHERE pc3.store_id=NEW.store_id AND pc3.id=NEW.payment_component_id)
             AND pa.allocation_order<NEW.allocation_order))
      ),0)
  ) THEN RAISE(ABORT,'default payment allocation must settle the oldest outstanding obligation first') END;
END;

-- Guard the cross-platform integer boundary at the database boundary.  The
-- schema continues to store scaled integers; no fixed decimal-place limit is introduced.
CREATE TRIGGER trg_safe_integer_stock_movement_insert
BEFORE INSERT ON stock_movements
WHEN NEW.quantity_delta>9007199254740991 OR NEW.quantity_delta< -9007199254740991
BEGIN SELECT RAISE(ABORT,'stock quantity exceeds cross-platform safe integer range'); END;
CREATE TRIGGER trg_safe_integer_stock_movement_update
BEFORE UPDATE OF quantity_delta ON stock_movements
WHEN NEW.quantity_delta>9007199254740991 OR NEW.quantity_delta< -9007199254740991
BEGIN SELECT RAISE(ABORT,'stock quantity exceeds cross-platform safe integer range'); END;

CREATE TRIGGER trg_safe_integer_payment_insert
BEFORE INSERT ON payments
WHEN NEW.amount_rial>9007199254740991
BEGIN SELECT RAISE(ABORT,'payment amount exceeds cross-platform safe integer range'); END;
CREATE TRIGGER trg_safe_integer_payment_update
BEFORE UPDATE OF amount_rial ON payments
WHEN NEW.amount_rial>9007199254740991
BEGIN SELECT RAISE(ABORT,'payment amount exceeds cross-platform safe integer range'); END;

CREATE TRIGGER trg_safe_integer_payment_component_insert
BEFORE INSERT ON payment_components
WHEN NEW.amount_rial>9007199254740991
BEGIN SELECT RAISE(ABORT,'payment component exceeds cross-platform safe integer range'); END;
CREATE TRIGGER trg_safe_integer_payment_component_update
BEFORE UPDATE OF amount_rial ON payment_components
WHEN NEW.amount_rial>9007199254740991
BEGIN SELECT RAISE(ABORT,'payment component exceeds cross-platform safe integer range'); END;

CREATE TRIGGER trg_safe_integer_obligation_insert
BEFORE INSERT ON obligations
WHEN NEW.original_amount_rial>9007199254740991
BEGIN SELECT RAISE(ABORT,'obligation amount exceeds cross-platform safe integer range'); END;
CREATE TRIGGER trg_safe_integer_obligation_update
BEFORE UPDATE OF original_amount_rial ON obligations
WHEN NEW.original_amount_rial>9007199254740991
BEGIN SELECT RAISE(ABORT,'obligation amount exceeds cross-platform safe integer range'); END;

CREATE TRIGGER trg_safe_integer_allocation_insert
BEFORE INSERT ON payment_allocations
WHEN NEW.amount_rial>9007199254740991
BEGIN SELECT RAISE(ABORT,'payment allocation exceeds cross-platform safe integer range'); END;
