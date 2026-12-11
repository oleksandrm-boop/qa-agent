# Example prompts

Synthetic project **Acme** (`acme-mobile`, `acme-admin`, `acme-web`, `acme-api`), tickets `PROJ-123`, environment `qa`. Adjust names to your config. All prompts assume the safety defaults: non-production, no tracker writes unless stated.

1. **Test a tracker story**
   "Use qa-orchestrator: test PROJ-123 in the qa environment on web and API. Analyze the AC first, show me the checklist, run the checks, draft any bugs. Do not post anything to the tracker."
2. **Analyze acceptance criteria**
   "Use requirements-analyst on PROJ-210: decompose the AC, compare with openapi.yaml, produce the clarification report and list questions. No ticket comments."
3. **Review a story before development**
   "Review PROJ-301 for testability before development starts: missing AC, ambiguities, edge cases, permissions per role. Output the clarification report only."
4. **Compare implementation with approved designs**
   "Use the design-validation skill: compare the acme-web checkout page on qa with the approved hi-fi frames in design_sources at mobile and desktop widths. Include error and empty states; tell me where lo-fi and hi-fi disagree."
5. **Test a feature on a physical iPhone**
   "Use ios-qa to run the login and checkout smoke flows of acme-mobile on the attached iPhone against qa (PROJ-123, PROJ-130). Report only; give me the session report."
6. **Test on Android**
   "Use android-qa on the connected phone to verify PROJ-210 (offline banner) in acme-mobile on qa. Capture logcat and a recording; report only."
7. **Test a web portal**
   "Use web-qa: on qa, as role admin in acme-admin verify that creating an item shows it in the list, and as role member in acme-web verify it is visible. Record video for any failing case."
8. **Validate an API endpoint**
   "Use api-qa on qa: verify GET /orders filters and pagination, and that a user of tenant B cannot read tenant A orders (PROJ-123). Read-only; token references from the config."
9. **Retest a bug fix**
   "Retest PROJ-456 on qa. Confirm the fix commit is deployed, repeat the original steps, check neighbouring flows, and give me the retest report and a draft comment."
10. **Smoke test**
    "Run a smoke check of build 1.4.0-rc2 on qa: login, create item, list items on web and API. Give a go/no-go input limited to what was exercised."
11. **Prepare a regression suite**
    "Use regression-qa: plan a regression for release 2.4 touching checkout and profile; audit examples/sample-cases.json; list which cases need validation before any run."
12. **Targeted regression**
    "Plan a targeted regression for PR 482 on the web app and the API: analyze the change impact from the diff (read-only), select cases by risk, and state what is excluded."
13. **Create test-management cases**
    "Using QA Sphere project ACME, discover the schema, check whether cases for PROJ-123 already exist, and draft (do not create) the missing ones in folder Checkout."
14. **Investigate suspected defects**
    "Investigate the intermittent 500 on POST /orders reported in PROJ-480: gather the reproduction attempts with counts, check duplicates in the tracker, correlate with recent changes, label hypotheses as hypotheses."
15. **Generate a QA report**
    "Use qa-reporter: validate results/proj-123.json, build md and xlsx, add the coverage matrix, and list every BLOCKED and NOT TESTED case with its reason."
16. **Release readiness report**
    "Build a release readiness report for 2.4 from the recorded results: open critical and high defects, blocked and unexecuted areas, risks. State that the decision belongs to the release owner."
17. **Record a feature demo**
    "Use demo-video: record a demo of PROJ-123 on acme-web in qa, silent with English captions, 720p, under one minute. A failed step must stop the demo and be reported."
18. **Record a bug reproduction**
    "Record a bug repro for the cart total mismatch on Android (acme-mobile) in qa: silent, English captions, then the same steps on the fix build."
19. **Client-facing instructional video**
    "Create a client tutorial: install acme-mobile, sign in and pair a device. Silent, English captions, title and completion screens, plus written steps and an SRT."
20. **Onboard a new project**
    "Onboard the project 'Acme': walk me through scripts/setup/init_project.sh, fill qa.project.yaml for acme-admin and acme-api with credential references only, validate it, and run the smoke check."
