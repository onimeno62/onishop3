# Stage 1 Design System — foundation proposal

**Status:** Approved shared Stage 1 Design System under D-146 (2026-11-24); per-screen visual application and device verification remain independently tracked. Stage 1 visual direction is based on reference images 5 and 6 in `docs/` on `main`: the practical Persian retail dashboard structure of image 5 and the calm, natural, minimal visual language of image 6. Exact shared palette tokens, typography and component measurements are approved under D-146; per-screen visual application and device verification remain separate.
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

## 2. Approved visual direction

**Stage 1 direction (reference direction and shared tokens approved under D-146):** combine the practical Persian retail dashboard composition in reference image 5 with the calm sage/moss, ivory and warm-neutral language in reference image 6. Keep the interface professional, readable and information-oriented. Use a restrained natural primary color and warm neutral surfaces; any orange/gold brand accent must remain limited and must not compete with primary actions. The exact palette values below are approved under D-146. Device and component verification remains a required implementation QA activity.

The four recent comparison variants (Calm Sage, Amber, Deep Teal, Lavender Coral) were color-palette variations of one shared layout—not four different skins. Do not describe them as independent skins or build a theme picker for them in Stage 1.

### 2.1 Approved light theme — olive and warm cream (D-146)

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

### 2.2 Approved dark theme — deep olive charcoal (D-146)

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
- **Verification evidence (2026-11-25 agent pass, WCAG 2.x formula checker; token-pair checks only, not a component/device certification):** measured pairs that pass comfortably include light textPrimary/background 10.16:1, light primary on surface 5.76:1 and on background 5.10:1, light textSecondary on surface 5.39:1 and on background 4.78:1, all light status colors on surface 5.62-5.80:1, dark textPrimary/surface 13.79:1, dark textPrimary/surfaceSecondary 11.99:1, dark textSecondary on surface 7.56:1 and on surfaceSecondary 6.57:1, dark primary/surface 8.82:1, dark status colors 6.20-8.78:1. Measured items for owner/component review: light textSecondary #686B60 on surfaceSecondary #EAE5D8 = 4.33:1 (below 4.5:1 for normal text; passes 3:1 large text), and dark textPrimary #343B30 on accent #C49A5A-filled surfaces = 4.47:1 (marginal for normal text; passes large text). Until the owner resolves these, prefer textPrimary or large/semibold text for supporting text placed on surfaceSecondary groupings, and avoid normal-size text on gold-filled surfaces. No approved token value is changed by this note; per-pair resolution stays with the owner's component/device review. **Owner disposition (D-149, 2026-11-26):** use `textPrimary` rather than `textSecondary` for normal text on the light `surfaceSecondary` pair (4.33:1); do not place normal-size text on dark `accent`-filled surfaces (4.47:1), keeping Accent as a limited highlight. No token value changed. Actual component/device verification remains outstanding.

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

These sizes are the approved shared starting hierarchy under D-146; validate wrapping and legibility at supported phone widths and Android font scaling without changing the hierarchy unnecessarily.

## 4. Approved spacing, shape and elevation tokens (D-146)

- Base spacing unit: 4 dp.
- Suggested spacing scale: 4, 8, 12, 16, 20, 24, 32 dp.
- Primary page gutter: 16 dp; allow 12 dp only on constrained layouts.
- Standard card radius: 12–16 dp.
- Compact input/button radius: 10–12 dp.
- Minimum touch target: 48×48 dp.
- The owner considers the current restrained level of raised effects sufficient. Prefer thin borders and subtle, limited elevation; do not increase the number or strength of shadows, add stacked shadows, or apply Neumorphism to every component.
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


## 8.1 Concrete component specifications — first review pass

The following are implementation-oriented starting specifications, not final owner-approved measurements. Apply them consistently and validate on 320/360/400 dp Android widths.

| Component | Structure | Candidate sizing / behavior | Required states |
|---|---|---|---|
| Screen scaffold | Safe area, scrollable content, persistent bottom navigation | 16 dp page inset; 12 dp only on constrained width | loading, content, error |
| App bar | Brand/title and only approved trailing actions | Compact; avoid large decorative header artwork | default, action disabled |
| Section heading | Title with optional semantic icon/count | 16–18 sp semibold; 8–12 dp separation from content | default, optional |
| Metric card | Label, supplementary icon, amount, currency | 2-column grid candidate; 12–16 dp radius; thin border; equal priority | loading, zero, missing, stale, masked, error |
| Alert row/card | Status icon, label, reason, optional count, action affordance | Semantic tint used sparingly; full-row tap target | active, resolved/hidden, unavailable |
| Quick action | Icon + persistent text label | 48 dp minimum target; 2 columns on narrow screens | enabled, disabled, permission-needed, loading |
| Assistant summary | Header, concise insight, source/action | Muted primary-container surface; collapsible | disabled, no insight, valid insight, stale |
| Bottom navigation | 5 destinations: Home, Sales, Products, configurable slot, More | Persistent; labels visible; each target >=48 dp | selected, unselected, disabled |
| Text field | Label, input, optional helper/error | 48–56 dp candidate height; clear focus/error affordance | idle, focused, invalid, disabled, read-only |
| Primary button | Label and optional leading/trailing icon | 48 dp minimum height; olive fill candidate | enabled, pressed, loading, disabled |
| Dialog/bottom sheet | Title, explanation, primary and safe secondary action | Content-first; avoid nested confirmation layers | open, submitting, failure, success |

### Component rules

- Use semantic component variants rather than per-screen color/shape overrides.
- The whole metric card can be tappable, but nested actions must not create ambiguous hit targets.
- Numeric amounts use tabular numerals where supported and must preserve the configured currency unit.
- A loading state must not look like a valid zero. Missing data must not be styled as an error unless it is actually an error.
- Disabled controls must remain legible and must not be the only way to communicate unavailable functionality.
- Use borders and spacing for separation before adding elevation. The current restrained raised treatment is sufficient.
- Touch targets must remain at least 48×48 dp even when the visible icon is smaller.
- All directional arrows, back affordances and row alignment must follow RTL; non-directional symbols remain unchanged.

### First-pass design token map

| Token group | Shared tokens |
|---|---|
| Color | primary, primaryPressed, primaryContainer, accent, background, surface, surfaceSecondary, textPrimary, textSecondary, border, success, warning, danger, info |
| Type | displayMetric, screenTitle, sectionTitle, body, bodyEmphasis, label, supporting, numeric |
| Spacing | space4, space8, space12, space16, space20, space24, space32 |
| Shape | radiusControl, radiusCard, radiusSheet, radiusPill |
| Elevation | level0, level1, level2 — restrained only |
| Motion | short feedback transitions; no continuous decorative animation |
| Layout | pageInset, minimumTouchTarget, bottomNavigationHeight, compactGridBreakpoint |

Token names are stable semantic roles; numeric values in §§2–4 are approved under D-146. Device review verifies implementation rather than reopening the decision.

## 9. Approval and remaining verification

D-146 approves the exact light/dark candidate tokens in §§2.1–2.2, Vazirmatn with system sans-serif fallback and the hierarchy in §3, spacing/shape/touch-target values in §4, and shared component/state rules in §§5–8. These are the single shared Stage 1 visual baseline.

The following are verification tasks, not pending product decisions:
1. Verify contrast in every actual component pairing, including disabled/focus states, charts, overlays and status chips.
2. Verify Vazirmatn packaging/licensing and Persian shaping on representative Android devices; retain the system fallback.
3. Verify 320/360/400 dp layouts, large font scaling, keyboard/focus, and touch targets.
4. Apply the shared tokens to each in-scope screen without changing its approved composition or behavior; screen-level visual approval remains independent.
5. Confirm light/dark/system mode parity and restrained elevation. No extra skin or theme selector is in Stage 1.

Stage 1 remains one shared skin with Light/Dark/System modes. Real multi-skin customization is deferred; future skins may vary styling while preserving information architecture and business behavior.

## 10. Acceptance criteria

- Every Stage 1 screen uses shared tokens and reusable components.
- Light and dark themes preserve semantic status colors and contrast.
- RTL, Jalali dates, currency display, digit formatting and mixed-script fields are handled consistently.
- Common components have documented states and accessibility behavior.
- No screen introduces unapproved colors, typography or interaction patterns.
- The visual system remains performant on lower-end Android devices.

**Next:** Apply this approved shared system to the remaining Stage 1 screen packages and complete the listed device/component verification. Do not design or implement a multi-skin selector in Stage 1.
