-- Migration 0020: atomic card settlement bundle verification.
CREATE UNIQUE INDEX ux_one_settlement_movement_per_account ON financial_account_movements(store_id,settlement_event_id,financial_account_id) WHERE settlement_event_id IS NOT NULL;
