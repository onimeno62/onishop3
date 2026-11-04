-- Migration 0010: make FK-backed lifecycle links and referenced chart records immutable.

CREATE TRIGGER trg_document_finalization_links_append_only_update
BEFORE UPDATE ON document_finalization_links BEGIN SELECT RAISE(ABORT,'document finalization links are append-only'); END;
CREATE TRIGGER trg_document_finalization_links_append_only_delete
BEFORE DELETE ON document_finalization_links BEGIN SELECT RAISE(ABORT,'document finalization links cannot be deleted'); END;

CREATE TRIGGER trg_payment_confirmation_links_append_only_update
BEFORE UPDATE ON payment_confirmation_links BEGIN SELECT RAISE(ABORT,'payment confirmation links are append-only'); END;
CREATE TRIGGER trg_payment_confirmation_links_append_only_delete
BEFORE DELETE ON payment_confirmation_links BEGIN SELECT RAISE(ABORT,'payment confirmation links cannot be deleted'); END;

CREATE TRIGGER trg_payment_cheque_links_append_only_update
BEFORE UPDATE ON payment_component_cheque_links BEGIN SELECT RAISE(ABORT,'payment/cheque links are append-only'); END;
CREATE TRIGGER trg_payment_cheque_links_append_only_delete
BEFORE DELETE ON payment_component_cheque_links BEGIN SELECT RAISE(ABORT,'payment/cheque links cannot be deleted'); END;

CREATE TRIGGER trg_expense_cashbox_links_append_only_update
BEFORE UPDATE ON expense_cashbox_links BEGIN SELECT RAISE(ABORT,'expense cashbox links are append-only'); END;
CREATE TRIGGER trg_expense_cashbox_links_append_only_delete
BEFORE DELETE ON expense_cashbox_links BEGIN SELECT RAISE(ABORT,'expense cashbox links cannot be deleted'); END;

CREATE TRIGGER trg_document_attachment_insert_only_draft
BEFORE INSERT ON document_attachments
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=NEW.store_id AND d.id=NEW.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'attachments cannot be added to finalized documents'); END;
CREATE TRIGGER trg_document_attachment_update_only_draft
BEFORE UPDATE ON document_attachments
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'attachments of finalized documents are immutable'); END;
CREATE TRIGGER trg_document_attachment_delete_only_draft
BEFORE DELETE ON document_attachments
WHEN EXISTS(SELECT 1 FROM documents d WHERE d.store_id=OLD.store_id AND d.id=OLD.document_id AND d.status='finalized')
BEGIN SELECT RAISE(ABORT,'attachments of finalized documents cannot be deleted'); END;

CREATE TRIGGER trg_numbering_sequence_no_delete
BEFORE DELETE ON numbering_sequences
BEGIN SELECT RAISE(ABORT,'document numbering sequences cannot be deleted or reset'); END;

CREATE TRIGGER trg_ledger_account_used_immutable_update
BEFORE UPDATE ON ledger_accounts
WHEN EXISTS(SELECT 1 FROM journal_lines jl WHERE jl.store_id=OLD.store_id AND jl.ledger_account_id=OLD.id)
  OR EXISTS(SELECT 1 FROM account_mappings am WHERE am.store_id=OLD.store_id AND am.ledger_account_id=OLD.id)
BEGIN SELECT RAISE(ABORT,'ledger accounts referenced by history/mappings are immutable; create a new account'); END;
CREATE TRIGGER trg_ledger_account_used_immutable_delete
BEFORE DELETE ON ledger_accounts
WHEN EXISTS(SELECT 1 FROM journal_lines jl WHERE jl.store_id=OLD.store_id AND jl.ledger_account_id=OLD.id)
  OR EXISTS(SELECT 1 FROM account_mappings am WHERE am.store_id=OLD.store_id AND am.ledger_account_id=OLD.id)
BEGIN SELECT RAISE(ABORT,'ledger accounts referenced by history/mappings cannot be deleted'); END;

CREATE TRIGGER trg_stock_cost_pool_delete_restricted
BEFORE DELETE ON stock_cost_pools
WHEN EXISTS(SELECT 1 FROM stock_cost_events e WHERE e.store_id=OLD.store_id AND e.cost_pool_id=OLD.id)
  OR EXISTS(SELECT 1 FROM stock_cost_snapshots s WHERE s.store_id=OLD.store_id AND s.cost_pool_id=OLD.id)
BEGIN SELECT RAISE(ABORT,'cost pools with valuation history cannot be deleted'); END;
