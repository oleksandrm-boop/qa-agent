#!/usr/bin/env node
'use strict';
// Convert a YAML project config to JSON: node yaml_to_json.cjs in.yaml [out.json]  (stdout if no out)
const fs = require('fs');
const [, , input, output] = process.argv;
if (!input || input === '-h' || input === '--help') {
  console.log('Usage: node yaml_to_json.cjs <input.yaml> [output.json]');
  process.exit(input ? 0 : 2);
}
let YAML;
try { YAML = require('yaml'); } catch { console.error("the 'yaml' package is missing - run npm install in scripts/web"); process.exit(2); }
const json = JSON.stringify(YAML.parse(fs.readFileSync(input, 'utf8')), null, 2) + '\n';
if (output) fs.writeFileSync(output, json); else process.stdout.write(json);
