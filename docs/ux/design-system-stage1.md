# Stage 1 Design System — foundation proposal

**Status:** Draft proposal for owner review. No final palette, typography or component measurements are approved by this document.
**Platform:** Flutter / Android-first / mobile-first / Persian RTL.
**Purpose:** Establish one shared visual and interaction language before applying final styling to Stage 1 screens.

## 1. Design principles

- Modern, professional and approachable; avoid a desktop dashboard compressed onto a phone.
- One primary visual skin for Stage 1. Do not build multiple independent UI implementations.
- Balanced information density: use emphasis for hierarchy, not decoration.
- Color communicates action, status and selection; never use color as the only status cue.
- Prefer reusable components and consistent spacing over screen-specific styling.
- Optimize for older Android devices: restrained shadows, limited animation, no expensive blur/glass effects.
- All layouts are Persian RTL by default; direction-aware components must also support Latin codes, phone numbers and mixed-script values.
- Dark, light and system modes are supported. Palette selection must not alter semantic status colors or business meaning.

## 2. Proposed visual direction

**Proposal:** Deep teal as the primary brand color, a restrained warm amber accent, neutral cool surfaces, and semantic status colors. This is a starting proposal, not an approved identity.

### 2.1 Light theme candidate

| Token | Proposed value | Usage |
|---|---|---|
| Primary | #176B67 | Primary actions, selected navigation |
| Primary container | #DCEFEB | Subtle selected/primary surfaces |
| Accent | #D99A35 | Limited highlights, not general action buttons |
| Background | #F5F7F8 | App background |
| Surface | #FFFFFF | Cards, sheets, dialogs |
| Surface secondary | #EEF2F3 | Muted sections and grouped backgrounds |
| Text primary | #1D292D | Main text |
| Text secondary | #647278 | Supporting text |
| Border | #DCE3E5 | Dividers and outlines |
| Success | #23845B | Successful/available state |
| Warning | #A96F17 | Attention required |
| Danger | #BD4545 | Error/destructive state |
| Info | #3477A8 | Informational state |

### 2.2 Dark theme candidate

| Token | Proposed value | Usage |
|---|---|---|
| Primary | #70C3B8 | Primary actions and selected navigation |
| Primary container | #203F3D | Subtle primary surfaces |
| Accent | #E2AD58 | Limited highlights |
| Background | #101719 | App background |
| Surface | #182225 | Cards, sheets, dialogs |
| Surface secondary | #202D31 | Muted sections |
| Text primary | #EDF3F2 | Main text |
| Text secondary | #A7B5B5 | Supporting text |
| Border | #344347 | Dividers and outlines |
| Success | #58B98A | Successful/available state |
| Warning | #E4B45E | Attention required |
| Danger | #E07878 | Error/destructive state |
| Info | #78B5E0 | Informational state |

All values require contrast validation, especially small text, disabled controls and status labels. Do not ship the proposed values without contrast checks on actual Android displays.

## 3. Typography proposal

- Persian-first family: Vazirmatn, subject to packaging/licensing and Android rendering validation.
- Fallback: platform sans-serif with correct Persian shaping.
- Suggested hierarchy:
  - Screen title: 20–22 sp, semibold.
  - Section title: 16–18 sp, semibold.
  - Body: 14–16 sp, regular.
  - Supporting/meta: 12–13 sp, regular.
  - Large metric: 22–28 sp, semibold; adapt to long amounts.
- Use tabular numerals for amounts and quantities where supported.
- Keep Latin SKU/barcode/phone values directionally isolated so punctuation and digits do not reorder.

These are proposed starting sizes; validate with the smallest supported phone width and Android font scaling.

## 4. Spacing, shape and elevation proposal

- Base spacing unit: 4 dp.
- Suggested spacing scale: 4, 8, 12, 16, 20, 24, 32 dp.
- Primary page gutter: 16 dp; allow 12 dp only on constrained layouts.
- Standard card radius: 12–16 dp.
- Compact input/button radius: 10–12 dp.
- Minimum touch target: 48×48 dp.
- Prefer thin borders and restrained elevation; avoid stacking shadows.
- Use consistent vertical rhythm; do not let each screen invent its own spacing.

## 5. Component inventory

Create shared components and document their states before applying them to modules:

- App shell: top app bar, page title, bottom navigation, More entry.
- Navigation: fixed/configurable destination state, selected/unselected states, back behavior.
- Buttons: primary, secondary, text, destructive, icon-only; enabled, disabled, loading.
- Fields: text, numeric/money, search, date, select, multiline; focused, invalid, disabled, read-only.
- Selection: checkbox, radio, segmented control, chips and filters.
- Cards: metric, list row, alert, assistant message, summary.
- Feedback: snackbar/toast, inline validation, banner, confirmation dialog, bottom sheet.
- Data views: compact list, grouped list, empty state, skeleton, pagination/load-more if needed.
- Status: success, warning, danger, info, neutral; always pair color with text/icon.
- Financial values: amount formatting, masked amount, currency unit and long-value handling.
- RTL-aware icon placement, directional arrows and mixed-script code display.

## 6. Shared state patterns

Every applicable component must define:
- Default / idle.
- Pressed / focused.
- Disabled / unavailable.
- Loading / processing.
- Validation error.
- Success / completed.
- Offline / stale where data freshness matters.
- Empty / no result where data lists are involved.

Destructive and financial actions require explicit confirmation at the owning workflow level; generic buttons must not bypass domain safeguards.

## 7. RTL, localization and accessibility

- Persian RTL is the default layout direction, not a post-render text alignment.
- Mirror directional layout and navigation affordances, but do not mirror non-directional icons or product imagery.
- Isolate Latin SKU, barcode, phone, email and serial strings as LTR segments.
- Support Jalali date presentation and configured Persian/Latin digit preference.
- Store currency as Rial; apply the configured Toman/Rial display convention consistently.
- Never rely on color alone; provide labels/icons and accessible semantics.
- Support Android font scaling without clipping essential amounts, labels or controls.
- Maintain touch targets and keyboard/focus order appropriate for RTL.
- Respect reduced motion/system accessibility settings where applicable.

## 8. Performance and implementation constraints

- Prefer native Flutter layout primitives and shared theme tokens.
- Avoid per-screen hardcoded colors, spacing and typography.
- Avoid costly blur, excessive gradients, large shadows and continuous animation.
- Lazy-load long lists and images; keep dashboard rendering bounded.
- Theme changes must not create separate business logic or duplicated screen trees.
- Component states must be deterministic and testable.

## 9. Owner review items

1. Approve or revise the proposed deep-teal / warm-amber direction.
2. Approve the Persian typography direction and size hierarchy.
3. Approve the spacing/radius scale after viewing it on a phone-sized preview.
4. Confirm that Stage 1 uses one skin with light/dark/system modes; additional skins remain future work unless separately approved.

## 10. Acceptance criteria

- Every Stage 1 screen uses shared tokens and reusable components.
- Light and dark themes preserve semantic status colors and contrast.
- RTL, Jalali dates, currency display, digit formatting and mixed-script fields are handled consistently.
- Common components have documented states and accessibility behavior.
- No screen introduces unapproved colors, typography or interaction patterns.
- The visual system remains performant on lower-end Android devices.

**Next:** Apply this foundation to the Home dashboard for owner review, then propagate approved tokens to the remaining Stage 1 screen packages.
