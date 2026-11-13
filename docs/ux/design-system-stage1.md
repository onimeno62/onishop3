# Stage 1 Design System — foundation proposal

**Status:** Draft proposal for owner review. The owner has selected the olive-green / warm-cream direction as the current candidate (option 4); this is not final palette approval. Typography and component measurements also remain unapproved.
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

**Current candidate direction (owner selection: option 4):** olive green primary, restrained warm-gold accent, warm cream surfaces, and dark green-charcoal text. The selection chooses the visual direction only; the exact tokens below remain provisional pending contrast and phone-size review.

### 2.1 Light theme candidate — olive and warm cream

| Token | Candidate value | Usage |
|---|---|---|
| Primary | #596B45 | Primary actions, selected navigation, key controls |
| Primary pressed | #465638 | Pressed/active action state |
| Primary container | #E5EBDD | Selected and softly emphasized surfaces |
| Accent | #C49A5A | Limited highlights and decorative emphasis; not default text or primary action fill |
| Background | #F3F0E8 | App background |
| Surface | #FFFEFA | Cards, sheets, dialogs |
| Surface secondary | #EAE5D8 | Grouped and muted sections |
| Text primary | #343B30 | Main text |
| Text secondary | #686B60 | Supporting text |
| Border | #DDD9CC | Dividers and outlines |
| Success | #28734E | Successful/available state |
| Warning | #8A5B17 | Attention required |
| Danger | #B33F3F | Error/destructive state |
| Info | #356B91 | Informational state |

### 2.2 Dark theme candidate — deep olive charcoal

| Token | Candidate value | Usage |
|---|---|---|
| Primary | #B8C99F | Primary actions and selected navigation |
| Primary pressed | #D0DDBD | Pressed/active state |
| Primary container | #34432D | Selected and softly emphasized surfaces |
| Accent | #D4AD70 | Limited highlights; pair with dark text when used as a filled surface |
| Background | #141A15 | App background |
| Surface | #1D261E | Cards, sheets, dialogs |
| Surface secondary | #263127 | Grouped and muted sections |
| Text primary | #F4F1E8 | Main text |
| Text secondary | #B4B6A8 | Supporting text |
| Border | #3B493A | Dividers and outlines |
| Success | #75C49A | Successful/available state |
| Warning | #E4BD76 | Attention required |
| Danger | #E58B83 | Error/destructive state |
| Info | #83B9DC | Informational state |

### 2.3 Color-use and contrast rules

- Use olive for primary actions and selected navigation; reserve warm gold for small highlights, not competing primary actions.
- Never place small white text on the gold accent. Use the dark text token on gold-filled surfaces.
- Status colors are semantic and remain distinct from the brand palette. Pair each with an icon or explicit label.
- Preliminary WCAG contrast calculations: light primary #596B45 on white ≈ 5.81:1; primary on warm grouped surface #EAE5D8 ≈ 4.60:1; primary text #343B30 on background #F3F0E8 ≈ 10.16:1. The earlier secondary text candidate #77786E on cream measured ≈ 3.93:1 and has therefore been replaced by the darker #686B60.
- These calculations are token-pair checks, not a full accessibility certification. Validate actual component combinations, disabled states, focus indicators, charts, overlays and Android high-contrast/font-scaling behavior before final approval.
- Do not use the gold accent for small text on white; its contrast is insufficient.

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

1. Review the selected olive-green / warm-cream direction and approve or revise the exact light/dark tokens.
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

**Next:** Apply this candidate palette to the Home dashboard preview for owner review; validate contrast and dark mode before treating any token as approved, then propagate approved tokens to the remaining Stage 1 screen packages.
