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

1. Final arrangement of the four financial cards (2×2 grid or compact horizontal cards) after small-device validation.
2. Exact placement and density of quick actions versus assistant summary.
3. Whether operational indicators (sales today, invoice count, receipts today, open receivables) appear as secondary summaries, and which are worth the vertical space.
4. Whether recent activity or a trend is shown in the first release Home viewport, subject to reliable Stage 1 data.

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

## 10. Next step

Review the olive/cream visual application on a phone-sized preview, then resolve only the remaining layout choices. Keep unresolved presentation choices explicit; do not ask the owner to re-approve already-settled financial or navigation rules.
