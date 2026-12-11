---
name: bug-retest
description: Retest a reported bug after a fix - read the bug, reproduce, identify the environment and build, verify the fix is included, retest, check related regression, and classify the outcome including test-data versus environment versus product causes. Use when a bug returns to QA.
---

# Bug retest

## Purpose
Decide with evidence whether a reported defect is fixed, still present, or was never a product defect, and avoid closing bugs on the wrong build.

## When to use
- A bug moved to a "ready for QA / ready for retest" state.
- A user asks "is PROJ-456 fixed?".
- A fix was deployed and related areas need a quick regression check.

## Required inputs
- Bug key/URL or pasted report (steps, expected, actual, build, environment, attachments).
- Project config (`QA_PROJECT_CONFIG`); target environment (non-production).
- Fix reference if known: PR/commit/build number.

## Dependencies
- Tracker read access; code-host read access to confirm the fix is in the build (optional but preferred).
- Execution agents: `web-qa`, `api-qa`, `ios-qa`, `android-qa`.
- Templates: `templates/retest-report.md`, `templates/bug-report.md`.

## Supported platforms
Web, API, iOS, Android.

## Workflow
1. Read the bug fully: steps, expected vs actual, original build/environment, comments, linked issues, attachments, status history.
2. Duplicate and relation check: search the tracker for same-symptom issues (open and closed); list parents, duplicates, regressions.
3. Identify the target environment and the deployed build/version there (version endpoint, build id in app, deploy log). Record it.
4. Verify the fix is included: compare the fix commit/PR with the deployed build or commit. If it cannot be confirmed, classify NEEDS RETEST (fix not confirmed in build) and stop or ask before declaring results.
5. Reproduce first when feasible: run the original steps on the old behaviour if an older build is available, or confirm preconditions at least. Note data and account used.
6. Retest the exact original steps on the fixed build. Capture before/after evidence.
7. Test variations around the fix: neighbouring inputs, other roles, other platforms/apps sharing the code path, boundary values.
8. Run related regression: the checks listed in the retest report template, chosen from areas the fix touches.
9. If behaviour is unexpected, determine cause class:
   - Product defect: reproducible with clean valid data on a correct build.
   - Test-data issue: depends on stale, corrupted or missing data; reproduce with fresh `QA-` data.
   - Environment issue: wrong build, config, outage, third-party sandbox, device state.
   - Requirement issue: expected result was never defined or changed.
10. Classify with the vocabulary: PASSED (fix verified), FAILED (still reproducible or regression), REPRODUCED / NOT REPRODUCED (for the original report), NEEDS RETEST, BLOCKED, REQUIREMENT AMBIGUITY.
11. Fill `templates/retest-report.md`. For still-failing or new defects, draft a bug with `templates/bug-report.md` after the duplicate check.
12. Clean up test data. Present the draft; status changes and comments happen only on explicit approval.

## Output format
Retest report: bug summary, environment and build (with how the fix was confirmed), steps executed, results table per check, evidence links, cause classification, regression checks, verdict, recommended tracker action (as a draft).

## Restrictions
- Do not change bug status, comment or reopen without explicit approval for that action.
- Do not close a bug as fixed on a build that does not contain the fix.
- Do not rewrite the original bug's expected result to match current behaviour.
- Non-production only; no code edits; recordings and evidence stay local.

## Example prompt
"Retest PROJ-456 on the qa environment. Confirm the fix commit is deployed, repeat the original steps, check the neighbouring flows, and give me a retest report and a draft comment."

## Known limitations
- Build identification depends on the product exposing a version; otherwise confirmation is partial and must be stated.
- Intermittent bugs cannot be proven fixed by one pass; the report states the number of attempts.
- Device- or data-specific bugs may not reproduce on the available setup (report as NOT REPRODUCED with the setup used, not as fixed).
