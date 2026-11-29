# UX: Home dashboard — Stage 1 structural wireframe

**Status:** Structural draft based on approved dashboard, financial, navigation and D-131/D-132 decisions. Visual review companion: [home-dashboard-visual-review.md](home-dashboard-visual-review.md). Final layout and visual styling require owner review.
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.
**Rule:** This document composes existing approved requirements. It does not create new financial metrics, change their date bases, or reopen navigation decisions.

## 1. Approved constraints reused

- Home is the central landing page and uses a balanced, mobile-first information density.
- Store identity, app identity/version, Jalali date and welcome context belong in the Home shell.
- Four approved financial cards remain distinct: cash, bank, received uncollected checks, issued uncleared checks.
- Financial alerts are shown only when supported by authoritative source data.
- Every metric/card opens the exact contributing records and documents with matching scope and cutoff.
- Cash flow is not profit; received uncollected checks are not spendable cash/bank.
- Assistant summary is a collapsible entry point to the independent Assistant page; it does not duplicate business rules.
- Main navigation remains Home, Sales, Products, configurable fourth destination, More.
- Privacy masking, stale/offline, empty, zero, loading and error states must be respected.
- UI reads authoritative domain/application data; it does not calculate financial balances itself.

## 2. Proposed screen hierarchy

1. Store/app header.
2. Four financial summary cards.
3. Financial alerts / items requiring attention (only when valid items exist).
4. Quick actions.
5. Assistant summary card (collapsible).
6. Selected sales/operational trend or recent activity, only when data is reliable and space permits.
7. Fixed bottom navigation.

Do not add a second set of large top-level financial cards for “sales today”, “receipts today” or “open receivables” without resolving their role against the approved four-card financial summary. These may be secondary operational summaries or report entry points, not substitutes for the four approved cards.

## 3. Structural wireframe (phone)

```text
┌──────────────────────────────────┐
│ [Store name]             [⋯]     │
│ Welcome / Jalali date            │
│ oniShop · version                │
├──────────────────────────────────┤
│ FINANCIAL OVERVIEW               │
│ ┌──────────────┐ ┌──────────────┐ │
│ │ Cash         │ │ Bank         │ │
│ │ balance      │ │ balance      │ │
│ └──────────────┘ └──────────────┘ │
│ ┌──────────────┐ ┌──────────────┐ │
│ │ Received     │ │ Issued       │ │
│ │ uncleared    │ │ uncleared    │ │
│ │ checks       │ │ checks       │ │
│ └──────────────┘ └──────────────┘ │
├──────────────────────────────────┤
│ NEEDS ATTENTION (if any)         │
│ [Grouped/individual valid alert] │
│ [Open relevant records]          │
├──────────────────────────────────┤
│ QUICK ACTIONS                    │
│ [New sale] [Add product]         │
│ [Receive]   [Scan]               │
├──────────────────────────────────┤
│ SMART ASSISTANT  [collapse]      │
│ [Short valid summary / count]    │
│ [Open Assistant]                 │
├──────────────────────────────────┤
│ TREND / RECENT ACTIVITY          │
│ [Only if reliable and useful]    │
├──────────────────────────────────┤
│ Home | Sales | Products | 4th | More │
└──────────────────────────────────┘
```

The wireframe defines hierarchy, not final card dimensions or whether the four cards use a 2×2 grid versus a horizontal compact layout. That choice must be validated on small Android screens with realistic Persian labels and currency amounts.

## 4. Interaction and destination map

| Element | Action | Destination / behavior |
|---|---|---|
| Store header | Tap | Store profile or store switch only if Stage 1 supports it; do not imply multi-store |
| Cash card | Tap | Cash balance drill-down with exact accounts, movements and source documents |
| Bank card | Tap | Bank balance drill-down with matching scope |
| Received uncleared checks | Tap | Received-check list filtered to awaiting collection |
| Issued uncleared checks | Tap | Issued-check list filtered to not yet cleared |
| Financial alert | Tap | Exact source list/detail and preserved filter |
| Quick action | Tap | Canonical create/scan workflow; no duplicate implementation |
| Assistant header | Tap | Collapse/expand summary |
| Assistant action | Tap | Dedicated Assistant page or exact source destination |
| Trend/recent activity | Tap | Relevant read-only report/list with matching period |
| Bottom navigation | Tap | Preserve approved fixed/configurable destination behavior |

## 5. State coverage

| State | Required presentation |
|---|---|
| First data load | Compact skeleton/loading; no placeholder zero values |
| Valid zero balance | Explicit zero, distinct from missing data |
| No account/source configured | Setup guidance or empty state, not zero |
| Offline with current local data | Show usable cached/local value and freshness where needed |
| Offline/stale | Clearly mark stale value and last update; do not imply live freshness |
| Source error | Error state with retry; do not substitute zero |
| Incomplete reconciliation/source data | Incomplete-data explanation and route to source |
| Privacy masking enabled | Mask amount while retaining metric identity and navigation |
| No actionable alerts | Omit alert section or show calm empty state; no synthetic alerts |
| Assistant disabled | Hide/neutralize assistant card according to approved preference; no broken entry |
| Assistant has no valid insight | Calm no-action message; no fabricated suggestion |
| Small screen | Preserve hierarchy; allow vertical scroll; avoid compressed tiny cards |
| Long store name / large amount | Truncate store label safely; amount wraps/scales without clipping or losing currency unit |

## 6. Content and density rules

- Keep the four financial categories visually and semantically distinct.
- Avoid making every section a large colorful card; use restrained surfaces and clear hierarchy.
- Keep the most frequent actions reachable without scrolling where the screen permits.
- Do not force charts onto the first viewport; usefulness and data validity take priority.
- The assistant is a summary, not a second dashboard or a chat-first interface.
- Activity and trends must not imply accounting or profit calculations outside their approved source.

## 7. Visual application — selected palette candidate

The owner selected option 4 (olive green and warm cream) as the current visual direction. This section applies the candidate tokens from [the Stage 1 Design System](design-system-stage1.md) to Home; it does not constitute final palette or wireframe approval.

### Light appearance

- App canvas: warm cream `#F3F0E8`; cards and sheets: warm white `#FFFEFA`.
- Store/app header: primary text `#343B30`; secondary date/version text `#686B60`; compact olive icon or selected accent.
- Financial cards: warm-white surfaces with thin warm-neutral border; label in secondary text; amount in primary text; small olive icon or category marker. Avoid four different bright fills.
- Primary quick action: olive `#596B45` with white label; secondary action: warm-white surface with olive outline/text.
- Assistant summary: muted olive container `#E5EBDD`, dark olive text, and a clear assistant icon; keep it visually subordinate to financial cards.
- Alerts: use semantic status colors and explicit labels/icons. Do not recolor every alert with the brand accent.
- Gold `#C49A5A` is a restrained highlight only; do not use white small text on gold.

### Dark appearance

- App canvas `#141A15`; cards `#1D261E`; grouped surfaces `#263127`.
- Main text `#F4F1E8`; secondary text `#B4B6A8`; borders `#3B493A`.
- Primary action and selected navigation use the light olive token `#B8C99F` with a sufficiently dark foreground; primary container uses `#34432D`.
- Gold `#D4AD70` remains a limited highlight and uses dark text on filled surfaces.

### Visual hierarchy and component behavior

1. Use color sparingly: the page background and cards remain neutral; olive identifies primary action, selected navigation and a small number of key anchors.
2. Use typography, spacing and alignment—not extra color blocks—to distinguish financial categories.
3. Keep all four financial cards equal in visual priority. Their final arrangement remains open pending small-screen review.
4. Preserve explicit zero, missing, stale, masked and error states. A status must never be communicated by color alone.
5. Avoid gradients, glass effects, strong shadows and continuous animation to protect performance on older Android devices.
6. Final typography, exact card dimensions, icon family and light/dark contrast across all states remain subject to owner review and device validation.

## 8. Open design decisions (limited)

Dispositions for items 1–4 are recorded in the [UX-06 open-items register](stage1-ux06-open-items-register.md) (A-2, A-3, B-1); the composed draft is §11 below. Nothing here is approved until the owner reviews it.

1. Final arrangement of the four financial cards (2×2 grid or compact horizontal cards) after small-device validation. → **Drafted in §11.1 (B-1):** 2×2 equal-priority grid per Design System §8.1 with a 320 dp single-column fallback; final approval stays with the owner after device review.
2. Exact placement and density of quick actions versus assistant summary. → **Drafted in §11.2 (B-1)** per the approved quick-action component pattern.
3. Whether operational indicators (sales today, invoice count, receipts today, open receivables) appear as secondary summaries, and which are worth the vertical space. → **Closed by approved source (A-2):** design §13 already approves today cards (sales today with count + amount, gross profit today, receipts by method with tap-to-change-range). They are composed as a compact secondary row in §11.3. «Open receivables» is not in the approved §13 set and is **not** added; adding it would be a new-content decision for the owner.
4. Whether recent activity or a trend is shown in the first release Home viewport, subject to reliable Stage 1 data. → **Closed by approved source (A-3):** design §13 approves the interactive sales/profit chart on Home; §11.4 composes it below the fold with the §6 guardrails.

These are presentation decisions only. They do not reopen the four approved financial cards, drill-down rules or financial semantics.

## 9. Acceptance criteria

1. The four approved financial cards appear before secondary analytics and remain distinct.
2. Every displayed metric has an authoritative source and exact drill-down.
3. Unknown, stale, offline, empty, zero and error states are distinguishable.
4. No financial metric is computed independently in the UI.
5. Assistant summary and alerts are sourced from their owning modules.
6. The Home layout is usable on small Android screens in Persian RTL.
7. Bottom navigation matches the approved five-slot model and does not duplicate the selected fourth destination in More.
8. No Stage 2 capability is introduced as a Stage 1 Home action.
9. (§11) Secondary today cards and the trend chart render only from authoritative data, stay visually subordinate to the four financial cards, and collapse or hide cleanly when data is invalid.

## 10. Next step

Review the olive/cream visual application on a phone-sized preview, then resolve only the remaining layout choices. Keep unresolved presentation choices explicit; do not ask the owner to re-approve already-settled financial or navigation rules.

## 11. Composition addendum — §8 items resolved as Draft (2026-11-27)

**Status:** Structural composition and behavior approved under D-150 within the sources below. Visual UI remains Draft; all §5 state coverage applies to every element.

### 11.1 Financial overview arrangement (§8-1)

- The four approved financial cards (cash, bank, received uncleared cheques, issued uncleared cheques) render as a **2×2 grid of equal-priority metric cards** per Design System §8.1: label, semantic icon, amount with currency unit, thin border, 12–16 dp radius, no competing fills.
- At 320 dp width the grid falls back to a single column; at 360/400 dp the 2×2 grid holds with the standard 16 dp gutter (12 dp allowed only on constrained layouts).
- Card arrangement order is fixed (cash, bank, received, issued) pending owner review; every card keeps its approved tap destination and drill-down scope from §4.
- All §5 states (loading skeleton, valid zero, no-account guidance, stale/offline, masked, error) apply per card; a missing value is never rendered as zero.

### 11.2 Quick actions and assistant density (§8-2)

- Quick actions render directly below the needs-attention block as a **2×2 grid of 48 dp minimum targets** (New sale, Add product, Receive, Scan — the approved §3 set), icon + persistent text label per the Design System quick-action pattern; 2 columns hold at 320 dp because labels stay one line and never truncate their verb.
- The assistant summary card follows below quick actions as a muted primary-container surface with collapse/expand; it stays visually subordinate to the financial cards and never becomes a second dashboard.
- Density rule: no third row of quick actions is added in Stage 1; additional shortcuts come only from the approved settings catalog (design §13) and require owner approval.

### 11.3 Secondary today-cards row (A-2, design §13)

- A compact single-row strip renders three approved secondary summaries: **فروش امروز** (invoice count + gross amount), **سود ناخالص امروز** (only when authoritative cost data supports it, per D-128 conditional-profit discipline), and **دریافتی‌های امروز** (cash / card-reader / card-to-card split).
- Tapping a secondary card switches its range to week/month per design §13; the four financial overview cards are never replaced or visually demoted below this strip — the strip renders below the assistant card and above the trend section.
- «Open receivables» (named in §8-3 but absent from design §13) is not rendered; if the owner wants it, that is a new-content decision recorded against C-15.
- Data rules: the strip obeys §5 state coverage (no placeholder zeros, stale marked, masked when privacy masking is on) and §6 (restrained surfaces, no bright card fills).

### 11.4 Trend chart section (A-3, design §13)

- A collapsible **trend/recent activity section** renders below the secondary strip: the approved interactive sales/profit chart over the selected range, powered by the same calculation engine as the product financial tab (design §13); tapping a column opens that day's finalized invoices per the approved drill-down rule.
- The section never occupies the first viewport by force (§6): it renders below the fold, collapses by default when vertical space is constrained, and hides entirely when Stage 1 data is not reliable for the period.
- Profit display stays conditional (D-128): without valid cost data the chart shows sales volume only and says so.

**Boundary:** this addendum creates no new metric, card, action, or navigation destination beyond design §13 and §§1–7. The secondary strip and trend section remain Draft pending owner review and are subject to §18.12-style device verification (320/360/400 dp, font scaling, TalkBack) before any visual QA claim.


## Owner disposition — D-150 (2026-11-29)

B-1 / §11.1–§11.4 is approved for structural composition and behavior: four equal-priority financial cards, the 320 dp fallback, the approved quick-action set, subordinate today summaries, and the conditional below-the-fold trend chart. No new metric (including open receivables) is added. Visual UI remains Draft pending its separate visual review and device QA.


## 12. D-146 visual application — Draft for owner review (Batch 2, 2026-11-29)

**Scope:** Home dashboard only. §11.1–§11.4 structural composition and behavior are approved under D-150; this section applies the existing D-146 tokens without adding metrics, actions, or navigation.

### Layout and components
- App background uses Background; page title and store/date context use TextPrimary/TextSecondary on the standard 16dp page gutter.
- The four financial overview cards remain equal in visual priority, use Surface with restrained level-1 elevation/border, and preserve the exact order and tap destinations in §4. Use tabular numerals for amounts; labels remain visible and are never encoded by color alone.
- Apply the §11.1 compact-width fallback exactly at 320dp; do not shrink touch targets or hide a financial card to force a two-column layout.
- Quick actions use the approved 2×2 component pattern in §11.2, icon + persistent verb label, minimum 48dp target. No extra shortcut is introduced.
- Assistant summary is visually subordinate on SurfaceSecondary/PrimaryContainer, with the D-149 contrast rule applied; it does not become a second hero card.
- Today summaries use compact, low-emphasis surfaces; the trend section stays below the fold/collapsible per §11.4. Conditional profit uses the existing neutral/unavailable state, never a fabricated zero.

### States and responsive behavior
- Skeletons preserve card geometry; missing/stale/offline values use their §5 state labels and do not resemble valid zero.
- Masked values retain layout and show the approved privacy cue. Error state is local to the affected card; do not blank the whole dashboard.
- Light/Dark/System use D-146 tokens only. At 320/360/400dp and large text, labels may wrap; amount and currency unit stay associated. All controls remain ≥48dp.

**Status:** Visual application Draft. Owner visual review and D-7 device/accessibility QA remain; no visual approval or implementation readiness is implied.
