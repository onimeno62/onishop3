# Smart Assistant — Stage 1 technical message contract (2026-12-13)

**Status:** Engineering design note recorded BEFORE any assistant logic is implemented, as required by the execution package (Module 2: "assistant technical message contract/persistence + battery/CPU scheduling must be engineered and recorded first") and D-153 ("Battery/CPU scheduling, message persistence/contract implementation … remain technical gates").
**Authority boundary:** This document creates NO new product, financial, accounting, tax or security decision. It engineers only the technical contract inside the already-approved D-150/D-153 scope. Anything that would require a new owner decision is listed in §8 (Stop boundaries) and stays unimplemented.
**Implementation pairing:** the pure-Dart engine lives in `lib/features/assistant/assistant_contract.dart` / `assistant_registry.dart`; its tests in `test/assistant_contract_test.dart`. Any later change to this contract must be reflected in both and re-tested (§7).

---

## 1. Approved scope reminder (D-150/D-153 — not re-decided here)

Stage 1 allows exactly four local, rule-based, read-only message classes, each only where its owning source module is implemented, enabled and provides authoritative data:

1. Low-stock signals — owner module: products/inventory; requires an approved threshold and authoritative available-stock source.
2. Low/no-movement signals — owner module: products/inventory; requires the approved movement window and valid movement data.
3. Due-cheque reminders — owner module: cheques; only when the cheque module is enabled (SKILL rule 9) and the cheque record is valid.
4. Incomplete-operation reminders — owner module: the module that owns the open/incomplete record; only for records with an approved actionable destination.

No forecast, free-form chat, quick questions, natural-language commands, LLM dependency, autonomous action, or financial/stock write operation exists in Stage 1. A message is generated ONLY when the required source data, threshold, date range and destination all exist (smart-assistant-stage1.md §13.1).

## 2. Message contract (mandatory fields)

Every `AssistantMessage` instance carries and displays, in its details:

| Field | Type / contract | Notes |
|---|---|---|
| `messageId` | stable string | identity for dedup/lifecycle; derived, never user-visible |
| `ruleId` | stable string | registered rule that produced the message |
| `ruleVersion` | int ≥ 1 | rule version (§7); bump on semantic change |
| `category` | enum `lowStock / lowMovement / dueCheque / incompleteOperation` | exactly the four D-150 classes; nothing else can be registered |
| `priority` | enum `critical / high / normal / low` | presentation ordering only; never implies an automatic action |
| `sourceModule` | string | the owning module name (e.g. `cheques`) |
| `sourceEntityId` | string | record/entity the message is about |
| `title`, `reason` | Persian strings | reason/condition that triggered the rule, in source data terms |
| `observedAtUtc` | UTC instant | ACTUAL observation time of the source data |
| `rangeLabel` | optional string | applicable date/numeric range, when the rule has one |
| `validity` | enum `active / resolved / stale / sourceUnavailable` | §4 lifecycle |
| `destinationRoute` | non-empty route id | exact, approved destination; messages without a valid destination are NOT emitted |

Message identity for deduplication is the tuple **(ruleId, sourceEntityId, windowKey)** where `windowKey` is the rule's evaluation window (e.g. fiscal day). Repeated evaluation of the same rule/source/window UPDATES the existing message; it never creates a duplicate (smart-assistant-stage1.md §13.3). A resolved event is retained in the in-session lifecycle; a later recurrence of the same condition after resolution is a DISTINCT event (new `messageId`), keeping the previous history intact.

## 3. Storage model and lifecycle

- **Stage 1 storage = derived in-session state.** Messages are recomputed from authoritative module providers on evaluation; nothing is written to the database (the engine holds no database handle at all — read-only by construction). Rationale: the approved migration set 0001–0020 is frozen for this module (Module 2 database prerequisite is "none beyond M1"), and a persistence table would be a schema change requiring its own gate. Nothing in D-150/D-153 requires cross-launch message persistence; requirement §13.3 ("read/open state must not mutate the source record") is honored because there is no source mutation path.
- **Lifecycle states** (smart-assistant-stage1.md §8 contract, retained): `new` (produced this evaluation), `seen` (user opened details in-session), `active`, `resolved` (source condition no longer holds), `stale/expired` (observation older than the rule's validity window), `sourceUnavailable`. `seen` is presentation state only; it never mutates the source record and never resolves a warning.
- **Read/open handling:** marking seen is an in-memory presentation flag; no write occurs anywhere.
- **Upgrade path (documented, not built):** if a later gate authorizes persistence, it must add a versioned table + migration through the approved migration process; this contract document and the rule tests are the reference.

## 4. Validity, staleness and unavailable sources

- Each rule declares a `validityWindow`; an observation older than its window renders the message `stale`. Stale messages are displayed ONLY as non-current information, never counted as active alerts (§13.4: "a stale or unavailable source is not counted as an active alert and is not represented as zero").
- A provider that cannot answer (module not implemented, module disabled, data missing/invalid) yields `sourceUnavailable` for that source and produces NO messages. The UI shows an explicit unavailable state with the last known check time; it never fabricates a zero or a fake count.
- Invalid source data (inconsistent record, missing threshold/date) produces NO message — "داده کافی نیست" replaces any estimate (§13.1/§11 criterion 6).

## 5. Scheduling and resource bounds (CPU/battery)

- **No continuous evaluation.** The engine runs only at explicit trigger points: app launch (after the launch gate), app foreground-resume, and after a source-owner write operation signals invalidation through the engine's invalidation callback. No timers, no background service, no Android Alarm/WorkManager scheduling exists in this build.
- **Bounded work:** evaluation iterates registered providers once per trigger; each provider reads only its own authoritative store through its owner module's read service. Evaluation is synchronous, in-isolate, and expected to complete in milliseconds for Stage 1 data volumes; any provider exceeding its budget (engineering guard: hard cap — evaluation aborts that provider and reports `sourceUnavailable`) is not retried within the same minute.
- **Battery:** no wake-ups; nothing runs when the app is closed. Foreground-resume evaluation is skipped if the last evaluation for the same trigger happened less than 60 s ago (hysteresis, prevents thrash on rapid resume cycles — implemented as `EvaluationThrottle`).
- **Android notifications:** the in-app preference is a stored setting; actual OS notification delivery is NOT engineered in this build (permission row reports its honest unset state). When delivery is engineered later, permission is requested only after the user explicitly enables notifications (D-153) and scheduling must respect the bounds above.

## 6. Offline, disabled-module and failure behavior

- Everything is local and offline-first; network absence changes nothing.
- Module disabled (SKILL rule 9): its provider is unregistered → no messages of that class, no entry points; historical data stays available through approved history routes. Assistant settings hide the disabled category row rather than showing a disabled toggle.
- Assistant disabled by user setting: no evaluation runs at all; no analysis, no notification; the setting is preserved. The dashboard card renders the explicit disabled state (distinct from "no messages").
- Evaluation error in one provider: that provider reports `sourceUnavailable` (or `stale` if last data exists within its window); other providers are unaffected; the UI keeps previously displayed valid messages for unaffected sources and never mimics success for the failing one.

## 7. Testability and rule versioning

- The engine is pure Dart with NO Flutter imports; providers are injected interfaces, so every rule is unit-testable with synthetic sources (see `test/assistant_contract_test.dart`).
- Rule versioning: each rule carries `ruleVersion`; changing trigger semantics requires a version bump recorded in the rule's registered constant. Tests pin the contract: mandatory fields non-null, dedup by identity tuple, resolved→recurrence = distinct event, stale not counted active, disabled module suppressed, no fake counts on empty sources.
- The dashboard card counts include ONLY `active` messages; resolved/stale/unavailable are excluded from counts (§13.4).

## 8. Stop boundaries (open items NOT decided by this document)

- None of the four message classes is actually emitted in this build: their owning modules (products/inventory, cheques, documents) are later Stage 1 modules, so no provider is registered yet. The engine ships with an empty registry and honest empty states.
- Cross-launch message persistence (if ever required) — needs a schema decision through the approved migration process.
- OS notification delivery, scheduling on Android, quiet hours, threshold editors, per-domain permission matrix — explicitly excluded by D-150/D-153 and not engineered here.
- Any new message category — requires a new owner decision; the engine's category enum is closed.
