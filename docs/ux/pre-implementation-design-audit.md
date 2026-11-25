# Pre-Implementation Design Audit

**Status:** Mandatory project gate approved under D-130  
**Applies to:** The complete Stage 1 oniShop product design, before the main implementation assignment  
**Audit mode:** Read-only; no code or approved decision changes

## 1. Purpose

The audit determines whether the complete Stage 1 product design is coherent, sufficiently specified, technically plausible, testable, and ready to be handed to the implementation agent.

This is a project-wide gate. It supplements—not replaces—the requirement to approve the UX/UI specification of each module before that module is implemented. Existing database and infrastructure groundwork is not retroactively invalidated.

## 2. Entry criteria

Run the audit only after:

- The Stage 1 scope and exclusions are reflected consistently in product and stage documents.
- The Stage 1 screen inventory has been reviewed and every in-scope screen has an explicit design status.
- Required user flows, structural wireframes, interaction behavior, exceptional states, and visual specifications have been completed and approved to the level required for implementation.
- Relevant business rules, architecture decisions, data contracts, and acceptance criteria are linked from the UX artifacts.
- Open questions that could change scope, financial behavior, stock behavior, or document lifecycle are resolved or explicitly marked as blockers.

A document existing in the repository does not, by itself, prove that its screens are complete.

## 3. Auditor and skill-use requirements

The implementation agent performs the first audit using the skills actually available in its own environment.

At the start of the report, the agent must:

1. Inventory the relevant installed skills and their exact names/identifiers.
2. Identify which skills were actually invoked and for what audit activity.
3. Identify relevant skills that were unavailable or not used, with a short reason.
4. Never claim a skill was used merely because it exists or because its guidance was copied.
5. Use specialist skills where relevant (for example, UX/accessibility review, architecture review, security/privacy, testing strategy, and codebase/documentation review), but do not force irrelevant skills into the audit.

Skill guidance supports the review; it does not override approved oniShop decisions or replace evidence from the repository.

## 4. Required audit domains

### 4.1 Product scope and traceability
- Stage 1 versus Stage 2/3 boundaries are consistent.
- Every Stage 1 capability maps to an approved requirement, decision, UX artifact, and acceptance criteria.
- No unapproved feature or implicit scope expansion is introduced.
- Each screen has a clear user task and entry/exit path.

### 4.2 Screen and workflow coverage
- The screen inventory covers primary, secondary, detail, form, dialog, and exceptional-state surfaces.
- Real store workflows are end-to-end: onboarding, product setup, purchase, receipt, stock movement, sales, fulfillment, returns, payment/collection, customer/supplier accounts, reports, backup, and recovery.
- Partial, interrupted, reversed, cancelled, and corrected workflows are covered where applicable.
- Navigation, back behavior, context preservation, and deep links/drill-downs are consistent.

### 4.3 UX and interaction consistency
- Shared components and interaction patterns behave consistently.
- Forms define required/optional fields, defaults, validation, keyboard/focus order, and unsaved-change behavior.
- Loading, empty, offline, error, success, disabled, permission, and destructive-action states are specified.
- High-frequency tasks minimize unnecessary steps without weakening financial or inventory safeguards.

### 4.4 Visual design and design system
- Every in-scope screen has a defined visual hierarchy, layout, typography, spacing, color roles, icon use, and component states.
- Light, dark, and system appearance behavior is coherent where included in scope.
- RTL, Persian typography/digits, Jalali date entry/display, and Rial/Toman presentation are consistent.
- Touch targets, contrast, text scaling, and small-screen behavior are reviewed.
- Visual mockups are not treated as implementation-ready specifications unless their behavior and states are also documented.

### 4.5 Business rules and data integrity
- UI behavior agrees with approved accounting, inventory, pricing, document, payment, cheque, installment, and return rules.
- The UI does not calculate authoritative financial or stock values independently of domain/application logic.
- Finalized documents, corrections, reversals, allocations, and audit history preserve approved invariants.
- No screen implies an operation that the underlying domain cannot safely support.

### 4.6 Architecture and technical feasibility
- Screen responsibilities align with the approved architecture and application/domain boundaries.
- Offline-first behavior, local persistence, transaction boundaries, idempotency, and recovery expectations are realistic.
- The design does not require unsupported platform capabilities or hidden network dependencies.
- Performance expectations are reasonable for the target Android devices.
- Accessibility, printing, barcode scanning, file access, and backup behavior are technically feasible or have explicit implementation dependencies.

### 4.7 Localization, privacy, and security
- Persian RTL and Jalali behavior are complete, not limited to static labels.
- Amounts, quantities, dates, identifiers, and mixed-direction text are unambiguous.
- Sensitive data, permissions, app lock, backup encryption choices, and destructive actions are handled consistently with approved policy.
- User-facing errors do not expose secrets or internal implementation details.

### 4.8 Testability and acceptance
- Every important flow has observable acceptance criteria.
- Critical business invariants have positive, negative, boundary, reversal, and recovery scenarios.
- UI states can be tested without relying on fake or hard-coded production data.
- Test responsibilities are assigned to the appropriate UI, application, domain, database, and integration layers.

## 5. Severity classification

- **Blocker:** A missing or contradictory requirement that makes safe implementation impossible, or risks corrupting financial, stock, or document data. Must be resolved before the main implementation starts.
- **Major:** A substantial gap or inconsistency that affects a screen or workflow. Must be resolved before implementing the affected module; if it affects shared architecture or multiple modules, treat it as a project blocker.
- **Minor:** A low-risk refinement that does not change scope, business rules, data integrity, or the ability to implement safely. May be deferred with an owner and target stage.
- **Observation:** A traceable note or future consideration, not a defect.

Every finding must include severity, evidence, affected screen/workflow, consequence, recommended correction, and the source document/section or design reference.

## 6. Required report structure

The auditor must deliver:

1. Executive summary and overall readiness recommendation.
2. Scope and repository revision/branch audited.
3. Skill inventory: available, invoked, purpose, and limitations.
4. Screen inventory with status per screen—not only per module.
5. Workflow coverage matrix with source and destination screens.
6. Findings grouped by Blocker, Major, Minor, and Observation.
7. Cross-document contradictions and stale references.
8. Architecture, domain, localization, accessibility, privacy, performance, and testability review.
9. Evidence references for every finding.
10. Recommended remediation order and a final Go / Conditional Go / No-Go recommendation.

The report must distinguish verified evidence from assumptions and must not claim that a screen, test, or behavior exists without repository evidence.

## 7. Read-only constraints

During the audit, the agent must not:

- Modify application code, tests, migrations, or production configuration.
- Rewrite or silently reinterpret approved product decisions.
- Change the screen inventory or UX specifications to hide a finding.
- Start implementation, scaffolding, or dependency installation.
- Mark a finding as resolved without verifiable evidence.

The agent may propose edits, but the owner reviews and authorizes them separately.

## 8. Exit gate

- **No-Go:** One or more Blockers remain, or the report lacks sufficient evidence.
- **Conditional Go:** No project-wide Blocker remains, but a clearly isolated Major is allowed to be resolved before the affected module starts. The affected module remains blocked.
- **Go:** All Blockers are resolved, Major findings are resolved or explicitly bounded to later modules, the screen inventory is complete, and the owner explicitly approves the final report.

The implementation agent may begin the main Stage 1 implementation only after the owner grants explicit approval following review of the report.

## 9. Relationship to project documents

- Decision authority: [D-130](../decisions/decisions.md#d-130--ممیزی-جامع-طراحی-پیش-از-شروع-پیادهسازی-اصلی).
- Stage scope: [development stages](../development/stages.md).
- UX design sequence: [design workflow](design-workflow.md).
- Screen-level baseline: [UI screen inventory](ui-screen-inventory.md).
- Product and visual design sequencing: [UI/UX roadmap](../product/ui-ux-roadmap.md).
