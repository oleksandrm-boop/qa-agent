# Design validation

Skill: `.claude/skills/design-validation`. Uses `web-qa`, `ios-qa`, `android-qa` for screenshots.

## What it does
Compares approved designs (hi-fi, lo-fi, design-tool frames, prototypes, exported images) with implementation screenshots and measured values. Differences are classified: DEVIATION, DESIGN GAP, DESIGN CONFLICT (raised as requirement ambiguity), ACCEPTABLE.

## Setup
- List sources under `design_sources` in the project config, or give exported images.
- Declare which design is authoritative; if unknown the skill asks.
- For web, define viewports (config or defaults mobile/tablet/desktop).

## Usage
"Validate the Acme web checkout against the approved hi-fi frames, desktop and mobile, include error and empty states."

## Comparison dimensions
Elements, labels/copy, navigation, layout, spacing, typography, colours/tokens, icons, states (default, empty, loading, error, disabled), responsive behaviour, basic accessibility cues.

## Troubleshooting
- Design not readable: provide exports; the report lists unreviewed screens.
- Many cosmetic findings: state a tolerance and rerun; severity follows user impact.

## Limitations
No automated pixel diff is included. Prototype animation and timing are described, not verified. Platform font rendering differs; tolerance must be stated.
