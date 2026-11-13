# UX design workflow

**Status:** Approved project-wide UX workflow  
**Applies to:** oniShop UX design and review, beginning with product details and subsequent modules.

## Required design sequence

UX work must proceed in three explicit stages:

1. **Structural wireframe**
   - Define screen regions, information hierarchy, components, and content placement.
   - Use text-based or component-based wireframes where practical; image generation is not required.
   - Keep the wireframe focused on the screen or flow currently being designed.

2. **Behavior and interactions**
   - Specify what controls do, navigation paths, state changes, validation, feedback, and important empty/loading/error/disabled states.
   - Reuse already-approved product and domain rules; do not reopen settled decisions without a genuine conflict.

3. **Visual design**
   - Define visual hierarchy, spacing, sizing, typography, colors, icons, and final component styling.
   - Visual polish follows structural and interaction review rather than replacing it.

## Decision status and approval

- Clearly distinguish **approved product requirements**, **approved UX decisions**, **design proposals**, and **open questions**.
- A proposal must not be treated as an approved requirement until the user explicitly approves it.
- Record approved decisions in the relevant UX document after the design section is complete.
- Keep unresolved details in an explicit open-items section.
- Do not implement code based only on a wireframe or an unapproved proposal; UX approval is required before implementation.
- Before the main Stage 1 implementation assignment begins, the complete Stage 1 design must also pass the read-only D-130 pre-implementation design audit. The audit does not replace approval of each module's UX/UI package.

## Scope discipline

- Design the current screen or flow before moving to a separate module.
- Do not jump from a screen-level task into a full module or unrelated document workflow unless requested.
- Where a screen exposes actions belonging to another module, document only the entry point and its dependency; defer that module's detailed UX to its own design phase.
- Prefer precise text/component wireframes over generating images when the goal is to validate layout or behavior.

## Traceability

The project-wide gate and its report requirements are defined in [Pre-Implementation Design Audit](pre-implementation-design-audit.md); individual screen coverage is tracked in [Stage 1 UI Screen Inventory](ui-screen-inventory.md).

Each UX artifact should state:
- platform and layout context (for example, Android-first, mobile-first, Persian RTL);
- approved decisions;
- proposals and open questions;
- dependencies on existing product/domain rules;
- the next design stage.

