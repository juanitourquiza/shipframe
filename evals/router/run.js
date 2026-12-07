#!/usr/bin/env node
'use strict';

// Behavioral eval for the advisory prompt fast path.
// Runs every case in cases.json through classifyPrompt (the function the
// Claude Code, Codex, and OpenCode adapters call) and reports accuracy.
// Exits non-zero when accuracy drops below MIN_ACCURACY or a `must` case fails.
// See docs/evals.md.

const fs = require('node:fs');
const path = require('node:path');
const { classifyPrompt } = require('../../hooks/prompt-router-core.cjs');

// Measured accuracy rounded down to the nearest 5%. Never set below 0.60.
// Raise it when the router improves; do not lower it to make a change pass.
const MIN_ACCURACY = 0.75;

const DECISIONS = ['route', 'suggest', 'bypass'];
const routing = JSON.parse(fs.readFileSync(path.join(__dirname, '..', '..', 'routing.json'), 'utf8'));
const { cases } = JSON.parse(fs.readFileSync(path.join(__dirname, 'cases.json'), 'utf8'));

const knownIntents = new Set([...Object.keys(routing.intents), 'none']);
const problems = [];
const ids = new Set();
for (const c of cases) {
  if (ids.has(c.id)) problems.push(`duplicate id ${c.id}`);
  ids.add(c.id);
  if (!knownIntents.has(c.intent)) problems.push(`${c.id}: unknown intent ${c.intent}`);
  const expected = [].concat(c.expected);
  if (!expected.length || expected.some((d) => !DECISIONS.includes(d))) problems.push(`${c.id}: invalid expected ${JSON.stringify(c.expected)}`);
}
for (const intent of Object.keys(routing.intents)) {
  if (cases.filter((c) => c.intent === intent).length < 2) problems.push(`intent ${intent} has fewer than 2 cases`);
}
if (problems.length) {
  console.error(`cases.json is invalid:\n  ${problems.join('\n  ')}`);
  process.exit(2);
}

const results = cases.map((c) => {
  const expected = [].concat(c.expected);
  const got = classifyPrompt(c.prompt).decision;
  return { ...c, expected, got, pass: expected.includes(got) };
});

const pad = (value, width) => String(value).padEnd(width);
const padStart = (value, width) => String(value).padStart(width);

const intents = [...Object.keys(routing.intents), 'none'];
console.log('Per-intent results (columns = router decision)\n');
console.log(`${pad('intent', 22)}${padStart('pass', 7)}  ${DECISIONS.map((d) => padStart(d, 7)).join('')}`);
for (const intent of intents) {
  const rows = results.filter((r) => r.intent === intent);
  if (!rows.length) continue;
  const passed = rows.filter((r) => r.pass).length;
  const counts = DECISIONS.map((d) => padStart(rows.filter((r) => r.got === d).length, 7)).join('');
  console.log(`${pad(intent, 22)}${padStart(`${passed}/${rows.length}`, 7)}  ${counts}${passed < rows.length ? '  <' : ''}`);
}

console.log('\nConfusion (rows = documented outcome, columns = router decision)\n');
const expectedKey = (r) => r.expected.join('|');
const expectedKeys = [...new Set(results.map(expectedKey))].sort();
console.log(`${pad('expected', 16)}${DECISIONS.map((d) => padStart(d, 9)).join('')}`);
for (const key of expectedKeys) {
  const rows = results.filter((r) => expectedKey(r) === key);
  console.log(`${pad(key, 16)}${DECISIONS.map((d) => padStart(rows.filter((r) => r.got === d).length, 9)).join('')}`);
}

const byLang = {};
for (const r of results) {
  byLang[r.lang] ??= { pass: 0, total: 0 };
  byLang[r.lang].total += 1;
  if (r.pass) byLang[r.lang].pass += 1;
}

const failures = results.filter((r) => !r.pass);
if (failures.length) {
  console.log('\nMisroutes\n');
  for (const r of failures) {
    console.log(`${r.must ? 'MUST ' : '     '}${pad(r.id, 26)} got ${pad(r.got, 8)} expected ${pad(r.expected.join('|'), 14)} ${JSON.stringify(r.prompt)}`);
  }
}

const passed = results.length - failures.length;
const accuracy = passed / results.length;
const mustFailures = failures.filter((r) => r.must);
const percent = (value) => `${(value * 100).toFixed(1)}%`;

console.log(`\nLanguages: ${Object.entries(byLang).map(([lang, v]) => `${lang} ${v.pass}/${v.total}`).join(', ')}`);
console.log(`Must cases: ${results.filter((r) => r.must).length - mustFailures.length}/${results.filter((r) => r.must).length} passing`);
console.log(`Accuracy: ${passed}/${results.length} = ${percent(accuracy)} (threshold ${percent(MIN_ACCURACY)})`);

let exitCode = 0;
if (accuracy < MIN_ACCURACY) {
  console.error(`FAIL: accuracy ${percent(accuracy)} is below the ${percent(MIN_ACCURACY)} threshold.`);
  exitCode = 1;
}
if (mustFailures.length) {
  console.error(`FAIL: ${mustFailures.length} must case(s) misrouted: ${mustFailures.map((r) => r.id).join(', ')}`);
  exitCode = 1;
}
process.exit(exitCode);
