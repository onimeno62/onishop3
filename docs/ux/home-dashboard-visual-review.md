# Home Dashboard — visual review and responsive wireframe

**Status:** Visual review draft; not owner-approved.  
**References:** D-133, `home-dashboard-stage1.md`, `design-system-stage1.md`, `dashboard-and-navigation.md`.  
**Platform:** Android / Flutter / Persian RTL / offline-first.

## 1. Purpose and decision boundary

This document translates the approved Home information hierarchy into a phone-sized visual specification and records corrections required after reviewing the first generated visual mockup. It does not approve exact colors, font family, measurements, notification scope, or the final bottom-navigation destination.

The generated mockup is a visual direction reference only. Its amounts, alert count, and assistant insight are illustrative data, not real store data.

## 2. Visual hierarchy

Use this order, with vertical scrolling:

1. Compact app header: oniShop identity and an optional notification affordance only if the notification destination is approved for Stage 1.
2. Store identity/welcome block with store name and Jalali date.
3. Financial summary heading and four equal-priority metric cards.
4. Needs-attention section, rendered only when authoritative actionable records exist.
5. Quick actions.
6. Collapsible assistant summary, only when enabled and supported by valid local rules/data.
7. Optional recent activity/trend only when its source and value are established.
8. Persistent bottom navigation.

Do not force all sections into the initial viewport. On short devices, the first viewport should prioritize store context, the four financial cards and the first actionable alert. Quick actions may follow below the fold.

## 3. Phone wireframe — RTL

```text
┌────────────────────────────────────┐
│ oniShop                    [alert]*│
├────────────────────────────────────┤
│ فروشگاه من                         │
│ سلام، خوش آمدید                    │
│ تاریخ شمسی                         │
├────────────────────────────────────┤
│ خلاصه وضعیت مالی                   │
│ ┌────────────────┐ ┌─────────────┐ │
│ │ موجودی صندوق   │ │ موجودی بانک │ │
│ │ مبلغ + واحد    │ │ مبلغ + واحد │ │
│ └────────────────┘ └─────────────┘ │
│ ┌────────────────┐ ┌─────────────┐ │
│ │ چک دریافتی     │ │ چک پرداختی  │ │
│ │ مبلغ + واحد    │ │ مبلغ + واحد │ │
│ └────────────────┘ └─────────────┘ │
├────────────────────────────────────┤
│ نیازمند پیگیری (در صورت وجود)      │
│ [نوع هشدار] [شرح کوتاه] [ورود]     │
├────────────────────────────────────┤
│ دسترسی سریع                        │
│ [ثبت فروش] [افزودن کالا]           │
│ [دریافت کالا] [اسکن بارکد]         │
├────────────────────────────────────┤
│ دستیار فروشگاه [جمع/باز]           │
│ خلاصه معتبر و کوتاه / مشاهده        │
├────────────────────────────────────┤
│ خانه | فروش | کالاها | مقصد چهارم | بیشتر │
└────────────────────────────────────┘
```

*Notification affordance is conditional on approved Stage 1 scope; do not imply a standalone inbox if it is excluded.

## 4. Responsive layout rules

- Target reference width: 360 dp; validate at 320 dp and 400+ dp.
- Page horizontal inset: candidate 16 dp; reduce to 12 dp only when required by 320 dp width.
- Two-column financial grid is the default candidate. Each card must preserve label, complete amount and currency unit without clipping.
- If an amount cannot fit at the supported font scale, wrap/scale within defined limits or use a compact display with an accessible full value; never silently truncate digits.
- Keep card labels to a maximum of two lines. Do not shrink text below the typography minimum solely to preserve a fixed card height.
- At large font scale, allow cards and sections to grow vertically; scrolling is preferable to clipped content.
- Quick actions use a two-column grid on narrow devices; a four-column icon grid is allowed only when labels remain legible at 360 dp or wider.
- Bottom navigation labels remain visible and touch targets remain at least 48 dp. Use horizontal scrolling only as a last resort; prefer the approved configurable destination model.
- The fourth navigation slot is configurable. Reports is a candidate destination, not a hard-coded replacement for the configurability rule.

## 5. Metric card specification

Each of the four approved cards contains:
- A persistent semantic label.
- A category icon that is supplementary, not the sole identifier.
- A formatted amount and configured display currency (Toman by default; Rial when selected).
- A full-card tap target with an explicit accessible name.
- A matching drill-down that preserves the metric definition, cutoff and source scope.

States:
- Loading: compact skeleton; never display a fabricated zero.
- Valid zero: show zero explicitly.
- Missing account/source: show a setup or unavailable explanation, not zero.
- Offline/local: show usable local data and freshness only when relevant.
- Stale/incomplete: identify stale or incomplete source data and link to the relevant source.
- Privacy masked: mask amount but preserve label and navigation.
- Error: show retry/source error; never substitute a guessed balance.

## 6. Alert card specification

- Render only alerts backed by authoritative records.
- Show category, concise reason, count/amount only when valid, and a clear action.
- Prioritize overdue/returned/due checks, unsettled payments and reconciliation differences according to the approved alert rules.
- Alert color is semantic and paired with text/icon.
- Tap opens the exact source records with the relevant filter; preserve back-navigation state.
- Empty alert state should normally collapse/omit the section rather than create a decorative empty card.

## 7. Quick action specification

Candidate actions, subject to Stage 1 destination coverage:
- Register sale → canonical POS/sales workflow.
- Add product → canonical product quick-add/create workflow.
- Receive goods → canonical physical inventory receipt workflow; never treat a purchase invoice alone as a stock receipt.
- Scan barcode → permission, camera, unsupported-device and manual-entry fallback states.

Each action must have one canonical destination; Home must not implement a second copy of the workflow.

## 8. Assistant summary

- Summary is optional, collapsible and subordinate to the four financial cards and actionable alerts.
- Display only local, rules-based, source-backed insights under D-132.
- Include a short reason and route to the exact supporting records.
- Provide a calm no-insight state or hide the card according to the user's setting.
- No LLM/network dependency; no silent modification of business records.

## 9. Corrections to the first visual mockup

1. Keep the four financial cards equal in priority, but verify the two-column layout with realistic long Rial/Toman values and 320 dp width.
2. Keep the store header compact; the large decorative leaf/store illustration in the generated image is not required product UI and should not consume operational space.
3. Remove the notification badge/icon unless the Stage 1 notification destination and unread-count source are explicitly approved.
4. Use the configurable fourth navigation slot. The generated Reports tab is a possible selection, not a fixed navigation decision.
5. Reduce decorative amber emphasis. Use warning color only for a genuine warning and keep the primary brand color olive/sage.
6. Keep card elevation at the already-approved restrained level; no extra shadows or neumorphic layers.
7. Quick-action labels must remain legible; avoid four equal-width tiles if they become cramped.
8. Assistant text must come from valid local rules/data; never use a generic fabricated “low stock” insight in production.
9. The date in the mockup is illustrative; production date comes from the configured Jalali calendar and local date source.
10. All mockup values and alert counts are sample content and must be replaced by repository-backed data in implementation.

## 10. Review checklist

- [ ] 320 dp: no clipped labels, amounts, or currency units.
- [ ] 360 dp: balanced 2×2 metric grid and readable quick actions.
- [ ] 400+ dp: no excessive empty space or stretched controls.
- [ ] Font scale 1.0 / 1.3 / 1.5: no critical clipping.
- [ ] Light and dark modes: semantic status and readable contrast.
- [ ] RTL with Persian digits and mixed Latin SKU/barcode values.
- [ ] Long store name and large financial amounts.
- [ ] Loading, zero, missing, stale, offline, masked and error states.
- [ ] Alert tap opens exact source records; back returns to the same Home state.
- [ ] Each quick action enters the canonical workflow.
- [ ] Assistant disabled, empty, stale and valid-insight states.
- [ ] Bottom navigation preserves the configurable fourth slot.

## 11. Remaining owner review

This draft does not settle exact token values, typography, final card geometry, notification scope, or the fourth navigation selection. Those remain review items. Approved financial semantics and drill-down rules are unchanged.
