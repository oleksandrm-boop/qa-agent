# Bug retesting

Skill: `.claude/skills/bug-retest`. Templates: `templates/retest-report.md`, `templates/bug-report.md`.

## Flow
Read bug -> duplicate/relation check -> identify environment and deployed build -> confirm the fix is in that build -> reproduce -> retest original steps -> variations and related regression -> classify cause -> report -> draft tracker action.

## Cause classes
Product defect, test-data issue, environment issue, requirement issue. Retest with fresh `QA-` data before calling something a product defect.

## Outcomes
PASSED (fix verified), FAILED (still reproducible or new regression), NOT REPRODUCED (could not reproduce with the stated setup; not the same as fixed), NEEDS RETEST (fix not confirmed in build or data missing), BLOCKED, REQUIREMENT AMBIGUITY.

## Build confirmation
Preferred: version endpoint or in-app build id compared with the fix commit/PR. If the product exposes no version, say so in the report and mark confirmation partial.

## Troubleshooting
- Fix appears absent: check deploy status and cache before failing the bug.
- Intermittent bug: report number of attempts; one pass is not proof.

## Limitations
Status changes, comments and reopening are drafts until the user approves that specific action. Not verified against a real tracker on a new machine.
