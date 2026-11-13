# UX: راه‌اندازی اولیه و تجربه شروع کار — Stage 1

**Status:** Structural UX draft derived from approved product design §27 and D-062/D-063. No new product decisions are introduced here.
**Platform:** Android-first, mobile-first, Persian RTL, offline-first.
**Purpose:** Turn the approved first-run requirements into a screen-by-screen flow with safe demo-data handling, resumable setup and clear entry to Home.

## 1. Approved constraints (do not reopen)

- First-run experience has three parts: short introduction, optional demo environment, guided initial setup.
- Each part and each setup step can be skipped; skipped setup remains resumable from Home.
- Demo data is optional, clearly marked as fictional/test data, and excluded from real sales, profit, debt and stock reporting.
- Adding demo data requires explicit confirmation.
- Removing demo data requires a scope preview and explicit confirmation; only demo-owned data may be removed.
- If demo and real records are entangled or unsafe dependencies exist, simple deletion is blocked and a safe recovery path is shown.
- After successful demo deletion, continue directly to guided setup.
- The default inventory location is the store itself; do not force a separate warehouse.
- Amount display defaults to Toman; canonical stored amount remains integer Rial.
- App lock setup is optional and can be completed later.
- Store type selects a configuration profile; it must not alter core financial, stock or document-lifecycle rules.

## 2. Screen map

1. First launch / initialization.
2. Introduction carousel (3–4 short pages).
3. Demo environment choice.
4. Store-type selection for demo profile.
5. Demo-data confirmation.
6. Demo Home with persistent test-data indicator.
7. Demo deletion scope preview.
8. Demo deletion confirmation.
9. Guided setup welcome / progress.
10. Store profile.
11. Regional display preferences.
12. Default inventory location confirmation.
13. Product data starting choice.
14. Optional app-lock setup.
15. Setup summary and finish.
16. Home with incomplete-setup card when steps were skipped.

## 3. Primary flow

```text
First launch
  → Introduction (each page has Skip)
  → Optional demo?
      → No / Skip → Guided setup
      → Yes → Select store type → Confirm demo creation
                → Demo Home (persistent TEST label)
                → Delete demo data
                    → Preview exact deletion scope
                    → Confirm
                    → Safe deletion succeeds → Guided setup
                    → Unsafe dependency found → Block simple deletion + explain recovery
  → Guided setup
      → Store profile
      → Display preferences
      → Default inventory location
      → Product data start choice
      → Optional app lock
      → Summary / Finish
  → Home
```

## 4. Screen behavior

### 4.1 First launch / initialization
- Show a short, non-blocking loading state while local database and required configuration are checked.
- Distinguish first launch, normal launch, interrupted setup recovery and initialization failure.
- If initialization fails, preserve existing data and provide retry/diagnostic guidance; never offer destructive reset as the default action.

### 4.2 Introduction carousel
- 3–4 concise pages, each with one illustration, one heading and one sentence.
- Stage 1 topics: quick sales, stock control, customer accounts, offline operation and backup.
- Provide visible Skip on every page and clear next/back/page progress controls.
- Skip moves directly to the optional demo choice; it does not silently mark setup complete.
- Reopening the introduction later is available from About/Help.

### 4.3 Optional demo environment
- Offer explicit choices: try a sample store, or skip and set up the real store.
- Explain that demo data is fictional and separate from real business records.
- Store type is used only to select the demo/configuration profile.
- Before creating demo data, show the selected profile and the fact that sample records will be created; require confirmation.
- If the user skips, go directly to guided setup.

### 4.4 Demo Home and data boundary
- Persistent, unmistakable “محیط آزمایشی” label in the app shell and on demo documents.
- Keep demo data isolated from real business data and real reports.
- Provide one clear action: “حذف داده‌های نمایشی و شروع کار واقعی”.
- Do not mix real records into demo mode through implicit import or conversion.

### 4.5 Demo deletion preview and confirmation
- Preview categories and counts of demo-owned records to be removed.
- Explain what will remain (app settings and any real records, if they exist).
- Require a separate explicit confirmation after the preview.
- Check ownership and dependency boundaries before deletion.
- If demo records are linked to real records or deletion would damage financial/document history, stop; explain the conflict and offer a safe resolution path. Never silently broaden deletion.
- On failure, retain data and show a recoverable error. On success, show confirmation and continue to guided setup.

### 4.6 Guided setup
- Show step count/progress and allow Skip on each step.
- Preserve completed answers when the user leaves or the app is interrupted.
- Provide “ادامه راه‌اندازی” from Home until required steps are completed.
- Avoid asking for information already available from a prior completed step.

**Step A — Store profile**
- Store name, owner name, preferred form of address and store type.
- Store type selects a profile for categories, product attributes, permitted units and default optional capabilities.
- Warn before any later profile change that could affect existing records; do not silently migrate live data.

**Step B — Regional display**
- Currency display: Toman by default or Rial.
- Explain that storage remains integer Rial; display preference does not rewrite financial records.
- Jalali calendar and Persian/Latin digit presentation follow approved regional settings; date values remain canonical and must not be shifted by display changes.

**Step C — Default inventory location**
- Present “موجودی فروشگاه” as the default system location.
- Ask only for confirmation or a display-name adjustment where allowed.
- Do not require a separate warehouse or location hierarchy for a simple shop.
- Advanced storage locations remain optional and are configured later if enabled.

**Step D — Product data starting point**
- Choices: import from a supported spreadsheet, add products later, or start with an empty catalog.
- Explain required import review/mapping before any records are committed.
- Do not create opening stock merely because product master records are imported; stock opening is a separate controlled inventory flow.

**Step E — App lock**
- Offer supported lock setup (PIN/password/OS biometric subject to device support and approved security policy).
- Provide “بعداً” / Skip.
- Do not imply biometric availability when the device or OS does not support it.

### 4.7 Setup summary and Home
- Summarize saved store profile, regional display, inventory location and skipped steps.
- Finish enters Home.
- Skipped steps remain visible in a compact “تکمیل راه‌اندازی” card on Home; completed items disappear from that card.
- The card links directly to the relevant setup step, not to the beginning of the wizard.
- Do not block core app use solely because optional setup steps were skipped.

## 5. Required states

| State | Expected behavior |
|---|---|
| First launch | Short initialization; distinguish new install from interrupted setup |
| Returning launch | Resume normal app without replaying onboarding |
| Setup interrupted | Resume at first incomplete step with saved answers |
| Offline | Entire Stage 1 onboarding/setup works locally |
| Demo creation failure | No partially visible demo mode; retain prior state and allow retry |
| Demo data active | Persistent test label and strict data separation |
| Deletion preview | Exact categories/counts and clear scope |
| Unsafe demo deletion | Block destructive action and explain dependency |
| Deletion interrupted/failure | Preserve original data or recover atomically; never claim success prematurely |
| Import invalid | Show row/field errors and allow correction before commit |
| Optional step skipped | Continue; show resumable item on Home |
| Store profile change later | Preview impact and block unsafe migration |
| Device lacks biometrics | Offer supported PIN/password path without false affordance |

## 6. Acceptance criteria

1. User can reach guided setup without creating demo data.
2. Every intro page and setup step can be skipped.
3. Interrupted setup resumes without losing completed answers.
4. Demo data is visibly marked and cannot contaminate real financial/stock reports.
5. Demo deletion shows scope before confirmation and removes only demo-owned data.
6. Unsafe demo deletion is blocked with a safe explanation.
7. Successful demo deletion transitions directly to guided setup.
8. Simple shops are not forced to create a separate warehouse.
9. Currency/date/digit display preferences do not rewrite stored financial/date values.
10. Product import does not silently create stock.
11. Home exposes only the incomplete setup steps and links to the exact step.
12. All flows are usable on small Android screens, Persian RTL and offline.

## 7. Dependencies and exclusions

- Spreadsheet import validation and transactional commit behavior are owned by the import/data domain; this UX only defines the entry and review surface.
- Secure app-lock recovery and failed-attempt policy remain subject to app-lock-stage1.md and the security policy.
- Demo-data isolation/deletion must be enforced by domain/data ownership, not by UI filtering alone.
- This document does not define cloud account creation, multi-user setup, sync, or Windows/Web onboarding.
- Structural UX is Draft until reviewed; approved product rules above are not reopened by this draft.

## 8. Next design step

Complete the mobile visual treatment using the shared Design System, then reconcile each screen with ui-screen-inventory.md. Do not create duplicate onboarding requirements elsewhere.
