# UX-06 onboarding composition continuation — 2026-11-25

## Result
Added screen-level structural wireframes and behavior/state mappings for the five onboarding-related Screen Inventory rows. The package maps all 16 screen/step entries in onboarding-stage1.md §2 to their owning inventory rows.

## Scope and sources
- docs/project/project-operating-instructions.md and AGENTS.md
- docs/product/design.md §27
- docs/development/stages.md
- docs/decisions/decisions.md: D-062 and D-063
- docs/ux/design-workflow.md
- docs/ux/design-system-stage1.md
- skills/store-business-rules/SKILL.md and references/persian-ui.md
- docs/ux/app-lock-stage1.md

## Files changed
- docs/ux/onboarding-stage1.md: added §9 screen-level wireframes and behavior mapping; corrected the next-step instruction so owner review precedes visual application.
- docs/ux/ui-screen-inventory.md: updated evidence text for the five onboarding rows; statuses intentionally unchanged.
- docs/ux/stage1-ux-completion-backlog.md: recorded this bounded UX-06 pass.
- This report.

## Coverage
1. App launch / initialization and recovery.
2. Introduction carousel.
3. Demo choice, store-type selection, explicit creation confirmation and Demo Home boundary.
4. Demo deletion scope preview, separate confirmation, unsafe dependency handling, failure and success transitions.
5. Guided Setup welcome/progress, store profile, regional display, default inventory location, product-data starting choice, optional app lock, summary/finish and Home incomplete-setup card.

## Preserved decisions and boundaries
- D-062/D-063 and the approved Product design §27 are unchanged.
- Demo records remain isolated from real records/reports; leaving demo is not deletion.
- No separate warehouse is forced for a simple store.
- Toman remains the default display; stored money remains integer Rial.
- Product import does not create opening stock.
- App lock remains optional; no failed-attempt, recovery or timing policy was invented.
- No new Decision ID was created.

## Status after this pass
- The five onboarding rows still have WF=Draft and Beh=Draft pending owner review.
- Visual UI remains Missing for all five; no visual draft was created before upstream review.
- No Implementation-ready status was created.
- Overall inventory totals remain unchanged: 94 rows; Vis = 16 Approved / 55 Draft / 23 Missing.
- No application code, database schema, migrations, tests, CI workflows or production configuration changed.
- No local tests were run. No CI result is claimed by this report.
- PR #13 remains open and unmerged; Phase C remains unauthorized.
