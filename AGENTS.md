# Agent and contributor instructions

## Sources of truth
1. `docs/product/design.md` — approved product specification.
2. `docs/development/stages.md` — current stage boundaries.
3. `skills/store-business-rules/SKILL.md` and its references — mandatory business invariants.
4. `docs/decisions/decisions.md` — later owner decisions; preserve IDs and wording.

If sources conflict, do not silently choose. Identify the conflict and ask the owner. Explicit newer decisions supersede earlier design text only where their scope is clear.

## Language and UI
- Communicate with the owner in Persian; ask at most one question per message.
- User-facing application text is Persian and RTL unless an approved setting specifies otherwise.
- Code, identifiers, comments, and filenames are English.
- Follow `skills/store-business-rules/references/persian-ui.md`.

## Engineering constraints
- The approved design selects Flutter, offline-first, Android first, then Windows and web.
- Keep business calculations in pure Dart and test them independently of Flutter.
- Money uses integer Rial internally; never use floating-point arithmetic for monetary values.
- Stock and account balances are derived from movements and ledger entries; do not edit derived totals directly.
- Finalized document edits/cancellations must reverse prior effects and retain reasons/history.
- Never evaluate user-provided formulas as code; use a safe parser.
- Do not weaken financial correctness, auditability, backup safety, or security for performance tiers.

## Workflow
- Create a focused topic branch from the current `main` for each coherent change set; do not rely on a hard-coded or historical branch name.
- Keep routine changes off `main`: push the topic branch, open a pull request, review its diff and checks, then merge only when explicitly authorized.
- After a merge, verify the resulting `main` head and CI status; delete only merged topic branches when cleanup is authorized.
- Implement only the current approved stage.
- Read the relevant business-rule reference before changing a domain.
- Tests must precede calculation implementation. Run format, analyzer, and tests when a codebase is available.
- Report exactly what changed and which checks were or were not run.
- Do not claim skills are installed or tests passed unless verified in the current environment.


## Project operating instructions
Before any substantial task, read `docs/project/project-operating-instructions.md` in full. It complements this file and does not replace the source-of-truth hierarchy above. If it is unavailable in the checked-out revision, stop and report the missing reference rather than assuming its contents.
