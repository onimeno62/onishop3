# UX: راه‌اندازی اولیه و تجربه شروع کار — Stage 1

**Status:** WF/Beh approved under D-150 for the five onboarding inventory surfaces; D-146 visual application is in §10 and remains Draft pending delegated review. No new product decisions are introduced here.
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

## 8. Current design status and next step

The approved product requirements and original flow/behavior draft in §§1–7 are expanded into screen-level wireframes and interaction mappings in §9. WF/Beh are approved under D-150; Visual UI remains Missing until the D-146 application in §10 is reviewed. Do not treat visual work as implementation-ready.

Do not create duplicate onboarding requirements elsewhere. The Screen Inventory remains the status register.


## 9. Screen-level wireframes and behavior mapping — WF/Beh approved (D-150; Visual UI Missing)

**Scope:** The 16 screen/step entries in §2 are grouped under the five corresponding Stage 1 Screen Inventory rows. The following is a screen-level structural and behavior draft derived from Product design §27, D-062/D-063 and the approved constraints in §1. It introduces no new product policy. Structural wireframes and behavior mappings are approved under D-150; no visual specification is implied and Visual UI remains Missing.

### 9.1 First launch / initialization and recovery

**Structural wireframe**

~~~text
┌────────────────────────────────────┐
│              نشان برنامه           │
│                                    │
│          در حال آماده‌سازی          │
│       بررسی اطلاعات محلی برنامه    │
│                                    │
│          [نشانگر پیشرفت]            │
└────────────────────────────────────┘

حالت خطا:
┌────────────────────────────────────┐
│       آماده‌سازی انجام نشد          │
│  اطلاعات قبلی حفظ شده‌اند.          │
│  [تلاش دوباره]                      │
│  راهنمایی امن برای ادامه             │
└────────────────────────────────────┘
~~~

**Behavior**
- Keep initialization short and non-blocking where the local operation permits; do not display fabricated progress percentages.
- Distinguish a new installation from a returning launch and an interrupted setup using persisted setup state.
- A returning user with completed setup proceeds to Home; an interrupted first-run flow resumes at the first incomplete step.
- On initialization failure, preserve existing data and offer a non-destructive retry path. No reset, clear-data, reinstall, or destructive recovery action is presented as the default.
- Do not reveal internal exception text, database paths, keys, or sensitive diagnostics in user-facing copy.
- The entire flow works offline.

### 9.2 Introduction carousel

**Structural wireframe**

~~~text
┌────────────────────────────────────┐
│ معرفی برنامه                رد کردن│
│                                    │
│          [تصویر ساده]               │
│              عنوان                  │
│       یک جمله درباره قابلیت         │
│                                    │
│             ● ○ ○ ○                │
│                                    │
│ [قبلی]                    [بعدی]    │
└────────────────────────────────────┘
~~~

**Behavior**
- Show the approved 3–4 short pages and only describe capabilities available in the installed Stage 1 build: quick sales, inventory control, customer accounts, and offline operation/backup.
- The approved page order is preserved. The illustration, title and one-sentence description are content slots; no additional feature claims are introduced.
- Support the approved swipe navigation and visible previous/next/page-progress controls. Directional movement follows Persian RTL.
- «رد کردن» is visible on every page and moves to the optional demo choice; it does not mark setup as complete.
- On the final page, the primary continuation action moves to the demo choice.
- Reopening the introduction later follows the existing About/Help entry defined by the product requirements; no duplicate onboarding destination is added.

### 9.3 Optional demo environment selection and confirmation

This inventory row groups the demo choice, store-type selection, explicit creation confirmation, and the Demo Home entry state.

**A. Demo choice**

~~~text
┌────────────────────────────────────┐
│       آشنایی عملی با فروشگاه       │
│ می‌توانید محیط نمونه را امتحان کنید│
│ یا مستقیم فروشگاه واقعی را تنظیم   │
│ کنید. داده‌های نمونه واقعی نیستند. │
│                                    │
│ [انتخاب محیط آزمایشی]               │
│ [شروع تنظیم فروشگاه واقعی]          │
│ [رد کردن]                           │
└────────────────────────────────────┘
~~~

**B. Store-type selection**

~~~text
┌────────────────────────────────────┐
│ نوع فروشگاه برای نمونه              │
│ [جست‌وجو/انتخاب از پروفایل‌های موجود]│
│                                    │
│ توضیح کوتاه پروفایل انتخاب‌شده       │
│ [ادامه]                             │
│ [بازگشت]                  [رد کردن] │
└────────────────────────────────────┘
~~~

**C. Demo creation confirmation**

~~~text
┌────────────────────────────────────┐
│ ایجاد محیط آزمایشی                  │
│ نوع فروشگاه: [انتخاب‌شده]            │
│ داده‌های نمونه در بخش‌های زیر ساخته │
│ می‌شوند: [فهرست واقعی بسته نمونه]   │
│ این داده‌ها آزمایشی‌اند و در گزارش  │
│ واقعی فروش/سود/بدهی/موجودی نمی‌آیند. │
│                                    │
│ [ایجاد محیط آزمایشی] [بازگشت]        │
└────────────────────────────────────┘
~~~

**D. Demo Home state**

- Show a persistent, unmistakable «محیط آزمایشی» indicator in the app shell and on demo documents.
- Provide the single approved exit action «حذف داده‌های نمایشی و شروع کار واقعی».
- Keep demo records isolated from real records and exclude them from real sales, profit, debt and stock reporting.
- Do not offer implicit conversion, import, or mixing of demo records into real business data.

**Behavior**
- The demo path is optional. Choosing «شروع تنظیم فروشگاه واقعی» or skipping the demo moves to Guided Setup without creating demo records.
- Store-type options come only from the supported profile catalog. Do not invent, hard-code, or imply a profile that is not available.
- Selecting a profile only selects the sample/configuration profile; it must not change core financial, stock, or document-lifecycle rules.
- Before creation, show the selected profile and the actual record categories/scope that the installed demo package will create. Require an explicit user action to create it.
- Creation must be all-or-none from the user's perspective. While processing, prevent duplicate submission; on failure, do not show Demo Home or a success state and allow a safe retry.
- Once active, the demo indicator remains visible across the app shell and demo documents. Demo data must not contaminate real reports.
- Leaving or skipping the demo is not deletion. Deletion is available only through the explicit, named action in §9.4.

### 9.4 Demo data deletion preview and confirmation

**A. Scope preview**

~~~text
┌────────────────────────────────────┐
│ حذف داده‌های نمایشی                │
│ مواردی که حذف می‌شوند:              │
│ • [نوع رکورد] — [تعداد واقعی]       │
│ • [نوع رکورد] — [تعداد واقعی]       │
│                                    │
│ مواردی که باقی می‌مانند:            │
│ • تنظیمات برنامه                    │
│ • اطلاعات واقعی و مستقل کاربر       │
│                                    │
│ [ادامه به تأیید]          [انصراف]  │
└────────────────────────────────────┘
~~~

**B. Explicit confirmation**

~~~text
┌────────────────────────────────────┐
│ تأیید حذف داده‌های نمایشی           │
│ فقط داده‌های متعلق به بسته نمونه   │
│ حذف خواهند شد. این کار قابل بازگشت │
│ از همین صفحه نیست.                 │
│                                    │
│ [حذف داده‌های نمایشی] [انصراف]      │
└────────────────────────────────────┘
~~~

**C. Unsafe dependency / failure / success**

- If demo records are linked to real records, contain real user-created history, or cannot be safely isolated, block simple deletion. Replace the destructive action with a clear explanation and the safe recovery path supported by the domain design; do not broaden the deletion scope.
- If deletion fails or is interrupted, preserve/recover the original data atomically and show a retryable failure. Never report success before the operation is confirmed.
- After successful deletion, clear the demo-mode indicator and move directly to Guided Setup. Preserve independent real data and settings.
- «انصراف» returns without changing data. The preview and confirmation are separate steps; preview alone never deletes anything.

### 9.5 Guided setup wizard

**Shared wizard frame**

~~~text
┌────────────────────────────────────┐
│ راه‌اندازی فروشگاه          رد کردن│
│ مرحله [n] از [کل مراحل]             │
│ [نشانگر پیشرفت]                     │
│                                    │
│ عنوان مرحله                         │
│ توضیح کوتاه                         │
│                                    │
│ [محتوای همان مرحله]                 │
│                                    │
│ [قبلی]                    [ادامه]   │
└────────────────────────────────────┘
~~~

**Welcome / progress**
- Explain that the steps can be completed now or resumed later.
- Show the ordered setup steps without presenting skipped steps as completed.
- Allow the wizard to be skipped; retain unfinished steps for the Home setup card.

**Step A — Store profile**
- Fields: store name, owner name, preferred form of address, and store type.
- The store-type selector loads the corresponding supported configuration profile (categories, product attributes, permitted units and default optional capabilities).
- The selected profile is editable later where safe; no live-data migration is performed silently.
- Do not invent field-required rules or profile contents not specified by the owning product/data contract.

**Step B — Regional display**
- Present the approved currency display choice: Toman by default, or Rial.
- Explain that the stored monetary unit remains integer Rial and changing display preference does not rewrite records.
- Jalali remains the default calendar. Digit presentation follows the supported regional preference; a display change must not rewrite stored dates or amounts.
- Keep regional display choices separate from financial calculation and persistence.

**Step C — Default inventory location**
- Present the system-created «موجودی فروشگاه» location as the default.
- Ask for confirmation or a display-name adjustment only where the existing product rules permit it.
- Do not force creation of a separate warehouse or location hierarchy. Optional advanced locations remain a later configuration path.

**Step D — Product data starting point**
- Present only the approved choices: import from a supported spreadsheet, add products later, or start with an empty catalog.
- The import path leads to the import domain's mapping/preview and validation flow before commit; do not invent import columns or validation rules here.
- Explicitly distinguish product master import from opening-stock entry. Importing products alone does not create stock.

**Step E — Optional app lock**
- Explain the optional protection and offer the supported setup entry point plus «بعداً».
- Offer only methods supported by the device and the approved app-lock/security policy. Do not imply biometrics are available when unsupported.
- Do not define failed-attempt counts, lockout duration, recovery credentials, or automatic-lock intervals here; these remain open in app-lock-stage1.md and its security gate.
- Skipping leaves app lock off and resumable through the approved settings path.

**Setup summary / finish**
- Summarize saved store profile, regional display, default inventory location, product-data choice and unfinished/skipped steps.
- «پایان و ورود به فروشگاه» enters Home.
- Do not show a skipped optional step as complete.

**Behavior**
- Each step can be skipped independently. Skipping a step does not create misleading defaults or mark the whole setup complete.
- Persist completed answers and resume at the first incomplete step after leaving the wizard or restarting the app.
- Preserve already completed values; do not ask again for information already saved unless the user explicitly edits it.
- Back/continue navigation preserves entered values. Validation errors keep the user's input and identify the affected field without discarding the rest of the form.
- Setup is fully local/offline. Do not require network access for profile selection or setup completion.
- A successful finish enters Home. Skipped/incomplete steps remain available from the Home setup card.

### 9.6 Home — incomplete setup card

**Structural wireframe**

~~~text
┌────────────────────────────────────┐
│ تکمیل راه‌اندازی                   │
│ چند مرحله هنوز باقی مانده است       │
│ • [نام مرحله ناقص]       [ادامه]    │
│ • [نام مرحله ناقص]       [ادامه]    │
└────────────────────────────────────┘
~~~

**Behavior**
- Show only steps that remain incomplete or were skipped and can still be resumed.
- Each row opens its exact step, not the start of the wizard.
- Remove a row after that step is completed; remove the card when no resumable setup step remains.
- Do not block normal store operation solely because optional steps were skipped.

### 9.7 Cross-screen interaction and state rules

| Situation | Required behavior |
|---|---|
| Back from a step | Return to the previous step without losing valid entered values |
| Skip one step | Continue without fabricating a value; keep the step resumable |
| App interruption | Resume from persisted progress and first incomplete step |
| Offline operation | All onboarding/setup and local demo actions remain available offline |
| Demo creation failure | No partial demo state; retain prior mode and allow safe retry |
| Unsafe demo deletion | Block deletion and explain why; never expand the target set |
| Demo deletion failure | Preserve/recover original data; no success message |
| Import validation failure | Keep the user in the import review flow; do not commit invalid rows |
| Unsupported biometric | Hide or disable the unavailable method with a clear reason; keep supported alternatives |
| Duplicate create/delete action | Prevent duplicate submission and rely on atomic/idempotent domain operations |
| Completed setup step | Do not prompt again unless the user explicitly chooses to edit it |

### 9.8 Explicit dependencies and open boundaries

1. **Demo-data isolation and deletion:** ownership tags, dependency detection, atomic deletion/recovery and report exclusion are domain/data-layer responsibilities. UI filtering alone is insufficient.
2. **Store-type profiles:** exact available profiles and their configuration contents come from the approved profile catalog; this wireframe does not create new profiles.
3. **Product import:** file formats, mapping, row validation, duplicate handling and transactional commit remain governed by the import/data domain. Product import must not create opening stock.
4. **App lock:** failed-attempt policy, recovery, masking scope and Android secure-storage behavior remain open in app-lock-stage1.md and the security reference.
5. **Later profile changes:** safe post-setup profile-change/migration behavior remains a separately tracked design/engineering dependency; this first-run flow does not resolve it.

**Review boundary:** The five onboarding inventory rows have WF/Beh Approved under D-150. Visual UI remains Missing until §10 is reviewed; no implementation-readiness status is implied.


## Owner disposition — D-150 (2026-11-29)

The owner-delegated review approves §9 for structural wireframes and behavior across the five onboarding inventory surfaces. This approval does not cover Visual UI (still Missing), app-lock security policy, demo-data implementation/isolation, spreadsheet-import internals, or post-setup profile migration. Product and domain rules in §§1–8 remain unchanged.


## 10. D-146 visual application — Draft for delegated review (2026-11-29)

**Scope:** The five onboarding inventory surfaces covered by §9. WF/Beh are approved under D-150; this section applies the shared D-146 system only. No onboarding, demo-data, import, profile-migration or security rule is added.

### 10.1 First launch / initialization
- Use the app Background with centered brand mark, concise progress title and supporting explanation. Keep the progress indicator indeterminate unless the initialization service exposes a real measurable phase; never invent a percentage.
- Failure state uses a compact Danger icon + title + one-sentence explanation, then the safe retry action. Existing data-preservation reassurance remains visible; no destructive reset affordance is shown.
- Returning launch bypasses this screen and goes to the normal app shell.

### 10.2 Introduction carousel
- One illustration area, one screen title, one short description, page-progress dots and bottom navigation controls.
- «رد کردن» is a text action in the top app bar on every page; primary continuation remains in the bottom action area. Back/next placement follows RTL.
- Illustration remains decorative and subordinate to the message. Do not introduce feature cards, a second CTA or new capability claims.
- The last page uses the existing continuation action; page progress remains visible at large font scale.

### 10.3 Demo choice and store-type selection
- Demo and real-store paths are two clearly separated full-width choice rows/cards on Surface; the sample path includes a visible «آزمایشی» label and the real-store path remains the safe primary route.
- Store-type options use a single-select list with title and short profile description sourced from the supported catalog. Do not hard-code or visually imply an unavailable profile.
- Selected profile uses PrimaryContainer plus a non-color selection indicator. The continue action stays disabled until a valid profile is selected, only where the existing source contract requires selection.

### 10.4 Demo creation confirmation and Demo Home
- Confirmation summarizes the selected profile and the actual sample-record categories supplied by the installed demo package. The explicit create action is visually distinct from Back/Cancel.
- Demo Home uses a persistent, high-visibility «محیط آزمایشی» banner in the app shell and on demo documents. Pair the label with an icon; do not rely on color alone.
- The single exit action is visually separated from ordinary navigation and uses the approved destructive confirmation pattern. No implicit conversion/import affordance is shown.

### 10.5 Demo deletion preview and confirmation
- Preview uses a grouped list: categories/counts to be removed, then records/settings that remain. Counts are actual data from the deletion-scope service, never placeholders.
- The separate confirmation dialog repeats the exact deletion scope in concise language. Destructive action uses Danger; Cancel is safe secondary.
- Unsafe dependency state replaces the destructive action with a blocked explanation and the supported safe-recovery route. Failure preserves the original state; success is shown only after domain confirmation.

### 10.6 Guided setup wizard and Home resume card
- The wizard uses a compact title/progress header, one step title, a short explanation, the step's existing fields and a fixed bottom action area for Back/Continue/Skip.
- Progress communicates completed/current/remaining steps without implying skipped optional steps are complete. Preserve saved answers when moving between steps.
- Regional display, default inventory location and product-data choices use the existing shared input/select components; no extra choice is added.
- App-lock step shows only the supported entry point and «بعداً». Do not visually promise unsupported biometrics or define unresolved security policy.
- Setup summary groups saved values and skipped steps. The Home resume card is a compact Surface row with step title and one «ادامه» action; it disappears when no resumable steps remain.

### Shared visual/state rules
- Light/Dark/System use D-146 tokens; semantic statuses always pair icon + Persian label. D-149 contrast rules apply to SurfaceSecondary and Accent surfaces.
- At 320/360/400dp, all primary actions remain visible and ≥48dp. Long labels wrap; controls do not overlap the keyboard or bottom navigation.
- Loading uses skeleton/progress patterns; offline remains a normal supported state; failure and blocked states preserve the prior data and never mimic success.
- RTL direction applies to progress/navigation arrows; Latin identifiers remain directionally isolated.

**Status:** Visual specification Draft pending delegated review. D-7 rendering, font-scale, TalkBack and older-device QA remain separate.
