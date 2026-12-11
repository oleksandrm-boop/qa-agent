---
name: design-validation
description: Compare approved designs (hi-fi, lo-fi, Figma, prototype or screenshots) against the running implementation and screenshots to find missing elements, wrong labels, navigation, layout, spacing, typography, state and responsive differences. Use when a story has an approved design to verify.
---

# Design validation

## Purpose
Verify that what was built matches what was approved, and separate real deviations from design gaps or design-vs-requirement conflicts.

## When to use
- A story links a design and visual or flow fidelity matters.
- Lo-fi and hi-fi versions differ and you need to know which governs.
- Before signing off a UI story.

## Required inputs
- Design source reference(s) from config `design_sources` or the ticket: a design-tool file/frame, prototype link, exported images, or PDF. Provider is irrelevant; anything viewable is accepted.
- Target app and environment; screen list or flow to check.
- Which design is authoritative (state it; if unknown, ask).

## Dependencies
- A way to read the design: a design-tool connector if configured, or exported images supplied by the user.
- Screenshot capture via the platform agents (`web-qa`, `ios-qa`, `android-qa`).
- Template for findings: reuse `templates/bug-report.md` for defects and `templates/clarification-report.md` for design/requirement conflicts.

## Supported platforms
Web (multiple viewports), iOS, Android. Design sources: any.

## Workflow
1. Identify design sources and their status (approved, draft, outdated). Record version/date.
2. Build a screen inventory: each design screen/frame -> implemented route/screen, or "not implemented".
3. Capture implementation screenshots for each state: default, empty, loading, error, validation, disabled, hover/focus (web), long text, permission variants.
4. For web, capture at the viewports listed in config or a default set (mobile, tablet, desktop); for mobile use the device sizes available.
5. Compare per screen across these dimensions: presence of elements, labels and copy, navigation and entry/exit points, layout and alignment, spacing, typography, colours/tokens, iconography, states, responsive behaviour, accessibility cues (contrast, tap target, focus order).
6. When exact values are needed, read them from the implementation with the platform inspection tools (computed styles, accessibility tree) and compare with design specs; do not eyeball tolerances: state the tolerance used.
7. Classify each difference:
   - DEVIATION: implementation differs from the authoritative design.
   - DESIGN GAP: design silent (missing state, missing error, missing viewport).
   - DESIGN CONFLICT: lo-fi vs hi-fi, or design vs requirement/AC; raise as REQUIREMENT AMBIGUITY.
   - ACCEPTABLE: differs but within stated tolerance or platform convention.
8. Rate severity (blocker, major, minor, cosmetic) by user impact, not by pixel size.
9. Produce the report: inventory table, findings with side-by-side evidence references, conflicts for clarification, coverage (screens/states checked vs not checked).
10. Draft bugs for deviations; run a duplicate check in the tracker (read-only) before proposing them.

## Output format
Markdown design validation report: scope and design versions, screen inventory, findings table (ID, screen, dimension, expected from design, observed, classification, severity, evidence path), conflicts and gaps, coverage and not-checked list.

## Restrictions
- Read-only on design files; never edit designs or comment in the design tool without authorization.
- Evidence (screenshots) stays local.
- Do not call a deviation a bug if the design is outdated or conflicting; classify it first.
- No production environments; no source edits.

## Example prompt
"Validate the Acme web checkout page against the approved hi-fi frames in design_sources. Check desktop and mobile widths, include error and empty states, and tell me where lo-fi and hi-fi disagree."

## Known limitations
- Automated pixel diffing is not provided; comparison is guided inspection plus measured values.
- Prototype interactions that depend on animation or timing are only described, not verified.
- Fonts and rendering differ between platforms; tolerance must be stated per run.
