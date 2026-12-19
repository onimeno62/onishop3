# Stage 1 Android accessibility and rendering QA

**Status:** QA plan and automated preflight in progress; D-7 physical-device verification is NOT complete.
**Baseline:** D-146, D-149, D-151–D-154; docs/ux/stage1-ux06-screen-compositions.md §18.12; docs/ux/design-system-stage1.md §§2–9.
**Platform:** Android, Persian RTL, offline-first.

## 1. Purpose and evidence boundary

This plan executes the existing approved visual baseline. It does not change screen composition, behavior, token values, supported business rules or minimum Android requirements.

Three kinds of evidence must remain distinct:

1. **Widget-test preflight (CI):** responsive Flutter layout, large-text stress, theme-mode rendering, semantic labels/actions and measurable touch targets for the screens covered by automated tests.
2. **Android emulator verification:** useful for Android framework integration and repeatable smoke checks, but not proof of TalkBack behavior or older physical-device rendering.
3. **Physical-device D-7 verification:** actual Android rendering, Persian shaping, TalkBack traversal/announcements, system font scaling, system theme behavior and older-device performance. This is the required final evidence and cannot be inferred from widget tests or database E2E.

## 2. Automated preflight coverage

test/stage1_accessibility_preflight_test.dart covers:

| Screen/state | Automated cases |
|---|---|
| Home | 320/360/400 dp × text scale 1.0×/1.3×/2.0× × Light/Dark/System (System with both OS brightness values) |
| Product List empty state | Same width, scale and theme matrix; both existing primary actions remain visible, within bounds and at least 48 dp high |
| Product List populated state | Shared shell harness; every IconButton exposes a non-empty semantic tooltip, enabled icons expose a tap action, disabled icons remain announced as disabled, and every target is at least 48×48 dp |
| Existing Product List regression tests | Retain the separate 320 dp populated-row/action test and existing view/theme coverage |

This suite is a preflight only. It does not claim that all 94 inventory rows, all interaction states, TalkBack, font shaping or physical devices have been verified.

## 3. Physical-device matrix

Run on at least:
- one representative older Android device from the intended support range;
- one current/representative Android device.

Do not invent a minimum Android API level. Record the actual model, Android version/API, display resolution/density, available RAM if known, and installed TalkBack version for each device.

For each device, run the following combinations:

| Dimension | Required cases |
|---|---|
| Width | actual logical width; confirm coverage of the 320/360/400 dp classes where the device can represent them |
| Theme | Light, Dark, System (System tested with both OS light and dark settings) |
| Font | default and largest practical Android font setting; record the exact setting |
| Accessibility | TalkBack off/on; touch exploration and focus navigation |
| Locale | Persian UI, RTL; verify mixed Persian/Latin content |
| Digits/calendar | configured Persian/Latin digits and Jalali date presentation |
| Network | offline launch and navigation; stale/unavailable states where the owning screen supports them |

## 4. Screen and state checklist

Use only screens that are implemented and reachable on the tested build. Add Module 4 person-account screens after the D-165 dependency and Module 4 implementation are integrated into the test build.

### App shell, onboarding and Home
- [ ] Initial loading/recovery and first-run navigation.
- [ ] Intro, setup wizard, skip/resume and validation feedback.
- [ ] Home header, date, financial cards, quick actions and assistant card.
- [ ] Five navigation slots: labels, selected state, focus order and no clipped destinations.
- [ ] Refresh/loading, empty/no-source and error states where present.

### Products
- [ ] Product list: empty, populated, search/no-result, filters, sort and view modes.
- [ ] Long Persian product names, long Latin identifiers/barcodes and large amounts.
- [ ] New product / quick-add / edit forms, numeric keyboard and field errors.
- [ ] Product details tabs and linked records; no false editable affordance on derived/finalized values.
- [ ] Category/tag/attribute screens where reachable.

### More, Assistant and Settings
- [ ] More destination list and fourth-slot de-duplication.
- [ ] Assistant empty/active/filter states; no chat or write-action affordance.
- [ ] Settings landing and every implemented settings page.
- [ ] Theme selection and persistence across app restart.
- [ ] Regional display settings: Jalali date, configured digit style and currency display.

### Module 4 — after its dependency is integrated
- [ ] People list, create/edit form and each person-account tab.
- [ ] Customer and supplier balances remain separate.
- [ ] Incomplete-ledger warning suppresses incomplete totals/running balances.
- [ ] Statement rows, source links, long references and empty/error states.
- [ ] TalkBack announces role context and warning state without implying a complete balance.

### Cross-screen visual and accessibility checks
- [ ] No clipped, overlapped or hidden required text, amount, unit, state or action.
- [ ] RTL reading and focus order; directional icons mirrored only where appropriate.
- [ ] SKU, barcode, phone, email and document references remain LTR-isolated.
- [ ] Every actionable icon has a meaningful spoken label and action.
- [ ] Minimum 48×48 dp touch target for interactive controls.
- [ ] Focus, pressed, disabled, loading, validation-error and success states are perceivable.
- [ ] Status is never conveyed by color alone; semantic icon and text label are present.
- [ ] Large text reflows; no essential content is truncated or requires horizontal scrolling unless the owning specification explicitly permits it.
- [ ] Dialogs, sheets, keyboard and bottom navigation do not obscure the active field or primary action.
- [ ] Reduced-motion/system accessibility settings are respected where applicable.
- [ ] No visual element implies unsupported stock, payment, refund, tax, document or accounting behavior.

## 5. TalkBack procedure

For each implemented screen and representative state:

1. Enable TalkBack in Android Accessibility settings.
2. Navigate sequentially using swipe gestures; verify logical RTL reading/focus order.
3. Verify screen title, control role, accessible label, selected/disabled state and action are announced.
4. Verify icon-only controls are not announced as generic/unlabelled buttons.
5. Verify form labels, hints, validation errors and required-field information are announced and associated with the correct input.
6. Verify dialogs announce their title/context first and do not trap focus after dismissal.
7. Verify dynamic updates (loading completion, save result, warning banners) are announced without repeated or contradictory announcements.
8. Verify touch exploration can activate the same controls without relying on color or icon shape alone.

Record exact failures and screen/state; do not mark a screen passed because a static semantics tree exists.

## 6. Evidence record template

For each device/run, attach:

- Device model and Android version/API:
- Display resolution, density and logical dp width:
- RAM / device age (if known):
- App commit SHA and build type:
- Theme and OS brightness:
- Android font-size setting:
- TalkBack version and enabled state:
- Screen/state tested:
- Expected behavior from owning UX artifact:
- Actual result:
- Pass / Fail / Blocked:
- Screenshot or short recording reference:
- Accessibility announcement notes:
- Defect link and retest evidence:

## 7. Exit criteria

D-7 is complete only when:
- automated preflight CI is green;
- physical-device matrix is executed and evidence is attached;
- TalkBack, font scaling, RTL/Jalali/mixed-script and Light/Dark/System checks are recorded;
- failures are fixed or explicitly dispositioned without weakening approved requirements;
- the Screen Inventory and D-130 audit evidence are refreshed from actual results.

**Current state:** physical-device and TalkBack runs have not been performed in this work session. No D-7 pass is claimed. A green widget-test or database-emulator job cannot close this gate.
