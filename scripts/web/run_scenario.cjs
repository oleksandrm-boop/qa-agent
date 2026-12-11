#!/usr/bin/env node
'use strict';
/*
 * Config-driven Playwright scenario runner (qa-agent framework).
 * Usage: node run_scenario.cjs --scenario <file.json> [options]   (see --help)
 */
const fs = require('fs');
const path = require('path');

const HELP = `run_scenario.cjs - run a JSON web scenario with Playwright

Usage:
  node run_scenario.cjs --scenario <scenario.json> [options]

Options:
  --scenario <file>      Scenario JSON (required)
  --config <file>        Project config (JSON, or YAML if the 'yaml' package is installed).
                         Default: $QA_PROJECT_CONFIG, then ./qa.project.json|yaml|yml
  --env <name>           Environment name from config.environments (default: scenario.env,
                         then config.default_environment)
  --app <name>           App name (default: scenario.app)
  --role <name>          Role/account alias (default: scenario.role)
  --base-url <url>       Override the resolved base URL
  --evidence-dir <dir>   Override evidence root (default: config.output_dirs.evidence or ./evidence)
  --headed               Show the browser (default: headless)
  --chromium-path <p>    Use a specific Chromium/Chrome binary ($QA_CHROMIUM_PATH also works)
  --video | --no-video   Force video capture on/off (overrides scenario.capture.video)
  --trace | --no-trace   Force Playwright trace on/off
  --dry-run              Validate and print the resolved plan; do not launch a browser
  --allow-production     Allow a production-like environment (read-only scenarios only)
  -h, --help             Show this help

Exit codes: 0 all steps passed, 1 a step failed, 2 usage/config error.
Credentials: only via {{env:VAR}} placeholders or {{cred:username|password}} (see docs/web-setup.md).
Values resolved from environment are masked as *** in all logs and result files.`;

function parseArgs(argv) {
  const o = { flags: {} };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    const val = () => { if (i + 1 >= argv.length) die(`missing value for ${a}`); return argv[++i]; };
    switch (a) {
      case '--scenario': o.scenario = val(); break;
      case '--config': o.config = val(); break;
      case '--env': o.env = val(); break;
      case '--app': o.app = val(); break;
      case '--role': o.role = val(); break;
      case '--base-url': o.baseUrl = val(); break;
      case '--evidence-dir': o.evidenceDir = val(); break;
      case '--chromium-path': o.chromiumPath = val(); break;
      case '--headed': o.headed = true; break;
      case '--video': o.video = true; break;
      case '--no-video': o.video = false; break;
      case '--trace': o.trace = true; break;
      case '--no-trace': o.trace = false; break;
      case '--dry-run': o.dryRun = true; break;
      case '--allow-production': o.allowProd = true; break;
      case '-h': case '--help': console.log(HELP); process.exit(0); break;
      default: die(`unknown argument: ${a}`);
    }
  }
  return o;
}

function die(msg, code = 2) { console.error(`error: ${msg}`); process.exit(code); }

function loadStructured(file) {
  const text = fs.readFileSync(file, 'utf8');
  if (/\.ya?ml$/i.test(file)) {
    let YAML;
    try { YAML = require('yaml'); } catch { die(`${file} is YAML but the 'yaml' package is not installed (npm install in scripts/web) - or convert with yaml_to_json.cjs`); }
    return YAML.parse(text);
  }
  try { return JSON.parse(text); } catch (e) { die(`invalid JSON in ${file}: ${e.message}`); }
}

function findConfig(explicit) {
  const cands = [explicit, process.env.QA_PROJECT_CONFIG, 'qa.project.json', 'qa.project.yaml', 'qa.project.yml'].filter(Boolean);
  for (const c of cands) if (fs.existsSync(c)) return c;
  return null;
}

// ---- placeholder resolution -------------------------------------------------
const secrets = new Set();
function mask(s) {
  let out = String(s);
  for (const sec of secrets) if (sec && sec.length >= 3) out = out.split(sec).join('***');
  return out;
}

function resolveCred(kind, ctx) {
  const { config, role } = ctx;
  const acc = (config.test_accounts || {})[role];
  const upper = String(role || '').toUpperCase().replace(/[^A-Z0-9]/g, '_');
  let varName;
  if (acc && typeof acc === 'object') varName = acc[`${kind}_env`] || acc[kind];
  else if (typeof acc === 'string') varName = `${acc}_${kind.toUpperCase()}`;
  if (!varName) varName = `QA_${upper}_${kind.toUpperCase()}`;
  const v = process.env[varName];
  if (v === undefined) throw new Error(`credential variable ${varName} is not set (role "${role}")`);
  secrets.add(v);
  return v;
}

function interpolate(str, ctx) {
  if (typeof str !== 'string') return str;
  return str.replace(/\{\{\s*(env|cred|var)\s*:\s*([^}\s]+)\s*\}\}/g, (_, kind, name) => {
    if (kind === 'env') {
      const v = process.env[name];
      if (v === undefined) throw new Error(`environment variable ${name} is not set`);
      secrets.add(v);
      return v;
    }
    if (kind === 'cred') return resolveCred(name, ctx);
    const v = (ctx.vars || {})[name];
    if (v === undefined) throw new Error(`scenario variable ${name} is not defined`);
    return String(v);
  });
}

function checkPlaceholders(str, ctx, issues, where) {
  // Dry-run: verify placeholders are resolvable without keeping values.
  if (typeof str !== 'string') return;
  const re = /\{\{\s*(env|cred|var)\s*:\s*([^}\s]+)\s*\}\}/g;
  let m;
  while ((m = re.exec(str))) {
    try { interpolate(m[0], ctx); } catch (e) { issues.push(`${where}: ${e.message}`); }
  }
}

function selector(sel) {
  if (typeof sel !== 'string') return sel;
  const m = /^testid:(.+)$/.exec(sel);
  return m ? `[data-testid="${m[1]}"]` : sel;
}

const READ_ONLY = new Set(['goto', 'wait', 'expect', 'screenshot', 'hover']);
const KNOWN = new Set(['goto', 'click', 'fill', 'press', 'select', 'hover', 'wait', 'expect', 'screenshot']);

function validate(scn, issues) {
  if (!Array.isArray(scn.steps) || !scn.steps.length) issues.push('scenario.steps must be a non-empty array');
  (scn.steps || []).forEach((s, i) => {
    const w = `step ${i + 1}`;
    if (!KNOWN.has(s.action)) return issues.push(`${w}: unknown action "${s.action}"`);
    const need = { goto: ['url|path'], click: ['selector'], fill: ['selector', 'value'], press: ['key'],
      select: ['selector', 'value'], hover: ['selector'], expect: [] }[s.action] || [];
    for (const n of need) if (!n.split('|').some((k) => s[k] !== undefined)) issues.push(`${w}: ${s.action} requires "${n}"`);
    if (s.action === 'wait' && !['ms', 'selector', 'url', 'state'].some((k) => s[k] !== undefined)) issues.push(`${w}: wait needs ms, selector, url or state`);
    if (s.action === 'expect' && !['visible', 'hidden', 'text', 'contains', 'value', 'count', 'url', 'title', 'enabled', 'disabled'].some((k) => s[k] !== undefined)) issues.push(`${w}: expect needs an assertion key`);
    if (s.action === 'screenshot' && !s.name) issues.push(`${w}: screenshot requires "name"`);
  });
}

function slug(s) { return String(s).toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'x'; }

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!args.scenario) die('--scenario is required (see --help)');
  if (!fs.existsSync(args.scenario)) die(`scenario not found: ${args.scenario}`);
  const scn = loadStructured(args.scenario);

  const cfgFile = findConfig(args.config);
  const config = cfgFile ? loadStructured(cfgFile) : {};
  if (!cfgFile && !args.baseUrl && !/^https?:/.test(scn.base_url || '')) {
    die('no project config found (set QA_PROJECT_CONFIG or pass --config) and no --base-url / scenario.base_url');
  }

  const envName = args.env || scn.env || config.default_environment || 'default';
  const appName = args.app || scn.app;
  const role = args.role || scn.role;
  const ctx = { config, role, vars: scn.vars || {} };

  // Base URL resolution: CLI > scenario.base_url > config.environments[env].web_urls[app]
  let baseUrl = args.baseUrl || scn.base_url;
  const envCfg = (config.environments || {})[envName];
  if (!baseUrl) {
    baseUrl = envCfg && envCfg.web_urls && envCfg.web_urls[appName];
    if (!baseUrl) die(`no web URL for app "${appName}" in environment "${envName}" (config.environments.${envName}.web_urls)`);
  }
  baseUrl = String(baseUrl).replace(/\/+$/, '');

  const app = (config.apps || []).find((a) => a.name === appName);
  if (app && Array.isArray(app.roles) && role && !app.roles.includes(role)) {
    die(`role "${role}" is not listed for app "${appName}" (roles: ${app.roles.join(', ')})`);
  }

  // Production guard
  const looksProd = /^(prod|production|live)/i.test(envName);
  const readOnlyScn = (scn.steps || []).every((s) => READ_ONLY.has(s.action));
  if (looksProd) {
    const allowWrites = config.production_restrictions && config.production_restrictions.allow_writes === true;
    if (!args.allowProd) die(`environment "${envName}" looks like production; pass --allow-production for a read-only scenario`);
    if (!readOnlyScn && !allowWrites) die('production environment: scenario contains non-read-only steps and production_restrictions.allow_writes is not true');
  }

  const issues = [];
  validate(scn, issues);
  (scn.steps || []).forEach((s, i) => {
    for (const k of ['url', 'path', 'value', 'selector', 'text', 'contains']) checkPlaceholders(s[k], ctx, issues, `step ${i + 1}.${k}`);
  });
  if (issues.length) { issues.forEach((m) => console.error(`  - ${mask(m)}`)); die('scenario validation failed'); }

  const cap = Object.assign({ video: false, trace: false, screenshots: 'on-failure', console: true, network: false }, scn.capture || {});
  if (args.video !== undefined) cap.video = args.video;
  if (args.trace !== undefined) cap.trace = args.trace;

  const evRoot = args.evidenceDir || (config.output_dirs && config.output_dirs.evidence) || 'evidence';
  const stamp = new Date().toISOString().replace(/[-:]/g, '').replace(/\..*/, '');
  const runId = `${slug(scn.name || path.basename(args.scenario, '.json'))}-${stamp}`;
  const outDir = path.join(evRoot, runId);

  const storageDir = path.join(evRoot, '.storage');
  const storageUse = scn.storage_state && scn.storage_state.use;
  const storageSave = scn.storage_state && scn.storage_state.save;
  const storagePath = (n) => path.join(storageDir, `${slug(envName)}__${slug(appName || 'app')}__${slug(n)}.json`);

  const plan = {
    run_id: runId, scenario: scn.name || args.scenario, environment: envName, app: appName || null, role: role || null,
    base_url: baseUrl, headless: !args.headed, capture: cap, evidence_dir: outDir,
    storage_state: { use: storageUse ? storagePath(storageUse) : null, save: storageSave ? storagePath(storageSave) : null },
    steps: scn.steps.map((s, i) => `${i + 1}. ${s.action}${s.selector ? ' ' + s.selector : ''}${s.url || s.path ? ' ' + (s.url || s.path) : ''}`),
  };
  if (args.dryRun) {
    console.log(JSON.stringify(plan, null, 2));
    console.log('dry-run: scenario is valid; no browser launched');
    return 0;
  }

  let chromium;
  try { ({ chromium } = require('playwright')); } catch { die("the 'playwright' package is missing - run: npm install (in scripts/web), then npx playwright install chromium"); }

  fs.mkdirSync(outDir, { recursive: true });
  const launchOpts = { headless: !args.headed };
  const exe = args.chromiumPath || process.env.QA_CHROMIUM_PATH;
  if (exe) launchOpts.executablePath = exe;
  const browser = await chromium.launch(launchOpts);

  const ctxOpts = { viewport: scn.viewport || { width: 1280, height: 800 }, locale: scn.locale || 'en-US' };
  if (cap.video) ctxOpts.recordVideo = { dir: path.join(outDir, 'video'), size: ctxOpts.viewport };
  if (storageUse) {
    if (!fs.existsSync(storagePath(storageUse))) die(`storage state "${storageUse}" not found at ${storagePath(storageUse)} - run a scenario with storage_state.save first`);
    ctxOpts.storageState = storagePath(storageUse);
  }
  const context = await browser.newContext(ctxOpts);
  context.setDefaultTimeout(scn.timeout_ms || 10000);
  if (cap.trace) await context.tracing.start({ screenshots: true, snapshots: true });
  const page = await context.newPage();

  const consoleLog = []; const netLog = [];
  if (cap.console) {
    page.on('console', (m) => consoleLog.push({ type: m.type(), text: mask(m.text()) }));
    page.on('pageerror', (e) => consoleLog.push({ type: 'pageerror', text: mask(e.message) }));
  }
  if (cap.network) {
    // Method, URL (query stripped), status only: no headers, no bodies.
    page.on('response', (r) => netLog.push({ method: r.request().method(), url: mask(r.url().split('?')[0]), status: r.status() }));
  }

  const results = [];
  let failed = false;
  const target = (u) => (/^https?:/i.test(u) ? u : baseUrl + (u.startsWith('/') ? '' : '/') + u);

  for (let i = 0; i < scn.steps.length; i++) {
    const raw = scn.steps[i];
    const label = raw.label || `${raw.action}${raw.selector ? ' ' + raw.selector : ''}`;
    const t0 = Date.now();
    let status = 'PASSED'; let detail = '';
    try {
      const s = {};
      for (const [k, v] of Object.entries(raw)) s[k] = interpolate(v, ctx);
      const sel = selector(s.selector);
      const loc = () => page.locator(sel);
      const to = s.timeout_ms ? { timeout: s.timeout_ms } : {};
      switch (s.action) {
        case 'goto': await page.goto(target(s.url || s.path), to); break;
        case 'click': await loc().click(to); break;
        case 'fill': await loc().fill(String(s.value), to); break;
        case 'press': s.selector ? await loc().press(s.key, to) : await page.keyboard.press(s.key); break;
        case 'select': await loc().selectOption(s.value, to); break;
        case 'hover': await loc().hover(to); break;
        case 'wait':
          if (s.ms !== undefined) await page.waitForTimeout(s.ms);
          else if (s.selector) await loc().waitFor({ state: s.state || 'visible', ...to });
          else if (s.url) await page.waitForURL(s.url.includes('*') ? s.url : (u) => u.href.includes(s.url), to);
          else if (s.state) await page.waitForLoadState(s.state, to);
          break;
        case 'expect': {
          const { expect } = require('playwright/test');
          const o = to;
          if (s.url !== undefined) await expect(page).toHaveURL(new RegExp(String(s.url).replace(/[.*+?^${}()|[\]\\]/g, '\\$&')), o);
          if (s.title !== undefined) await expect(page).toHaveTitle(s.title, o);
          if (s.selector) {
            if (s.visible === true) await expect(loc()).toBeVisible(o);
            if (s.hidden === true || s.visible === false) await expect(loc()).toBeHidden(o);
            if (s.enabled === true) await expect(loc()).toBeEnabled(o);
            if (s.disabled === true) await expect(loc()).toBeDisabled(o);
            if (s.text !== undefined) await expect(loc()).toHaveText(s.text, o);
            if (s.contains !== undefined) await expect(loc()).toContainText(s.contains, o);
            if (s.value !== undefined) await expect(loc()).toHaveValue(s.value, o);
            if (s.count !== undefined) await expect(loc()).toHaveCount(Number(s.count), o);
          }
          break;
        }
        case 'screenshot': {
          const f = path.join(outDir, `${String(i + 1).padStart(2, '0')}-${slug(s.name)}.png`);
          await page.screenshot({ path: f, fullPage: !!s.full_page });
          detail = path.basename(f);
          break;
        }
      }
    } catch (e) {
      status = 'FAILED'; failed = true;
      detail = mask(String(e.message).split('\n')[0]);
      if (cap.screenshots !== 'off') {
        try { await page.screenshot({ path: path.join(outDir, `${String(i + 1).padStart(2, '0')}-FAILED.png`) }); } catch { /* page may be closed */ }
      }
    }
    if (status === 'PASSED' && cap.screenshots === 'always' && raw.action !== 'screenshot') {
      try { await page.screenshot({ path: path.join(outDir, `${String(i + 1).padStart(2, '0')}-${slug(raw.action)}.png`) }); } catch { /* ignore */ }
    }
    const rec = { n: i + 1, action: raw.action, label: mask(label), status, ms: Date.now() - t0 };
    if (detail) rec.detail = detail;
    results.push(rec);
    console.log(`${String(i + 1).padStart(2)}. [${status}] ${rec.label}${detail ? ' - ' + detail : ''}`);
    if (failed && !scn.continue_on_failure) {
      for (let j = i + 1; j < scn.steps.length; j++) results.push({ n: j + 1, action: scn.steps[j].action, label: scn.steps[j].label || scn.steps[j].action, status: 'NOT TESTED', ms: 0 });
      break;
    }
  }

  if (storageSave && !failed) {
    fs.mkdirSync(storageDir, { recursive: true });
    await context.storageState({ path: storagePath(storageSave) });
  }
  if (cap.trace) await context.tracing.stop({ path: path.join(outDir, 'trace.zip') });
  const videoHandle = cap.video ? page.video() : null;
  await context.close();
  let videoFile = null;
  if (videoHandle) {
    try {
      const vp = await videoHandle.path();
      if (fs.existsSync(vp)) videoFile = path.relative(outDir, vp);
      else console.warn('warning: video requested but no file was produced (Playwright ffmpeg missing or mismatched - run: npx playwright install ffmpeg)');
    } catch { /* ignore */ }
  }
  await browser.close();

  if (cap.console) fs.writeFileSync(path.join(outDir, 'console.json'), JSON.stringify(consoleLog, null, 2));
  if (cap.network) fs.writeFileSync(path.join(outDir, 'network.json'), JSON.stringify(netLog, null, 2));
  const summary = {
    run_id: runId, scenario: plan.scenario, environment: envName, app: plan.app, role: plan.role, base_url: baseUrl,
    result: failed ? 'FAILED' : 'PASSED',
    counts: { passed: results.filter((r) => r.status === 'PASSED').length, failed: results.filter((r) => r.status === 'FAILED').length, not_tested: results.filter((r) => r.status === 'NOT TESTED').length },
    video: videoFile, console_errors: consoleLog.filter((c) => c.type === 'error' || c.type === 'pageerror').length,
    steps: results,
  };
  fs.writeFileSync(path.join(outDir, 'result.json'), JSON.stringify(summary, null, 2));
  console.log(`\nresult: ${summary.result}  evidence: ${outDir}`);
  return failed ? 1 : 0;
}

main().then((c) => process.exit(c)).catch((e) => { console.error(`fatal: ${mask(e.stack || e.message)}`); process.exit(2); });
