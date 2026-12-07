#!/usr/bin/env node
'use strict';

// Single source of truth for ShipFrame's version across release manifests.
//   node scripts/release-version.cjs check [vX.Y.Z]   verify every manifest agrees (and matches the tag)
//   node scripts/release-version.cjs set X.Y.Z        rewrite every manifest to X.Y.Z
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const SEMVER = /^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$/;

const files = {
  'package.json': {
    get: (s) => JSON.parse(s).version,
    set: (s, v) => s.replace(/("version":\s*")[^"]+(")/, `$1${v}$2`),
  },
  '.claude-plugin/plugin.json': {
    get: (s) => JSON.parse(s).version,
    set: (s, v) => s.replace(/("version":\s*")[^"]+(")/, `$1${v}$2`),
  },
  '.claude-plugin/marketplace.json': {
    get: (s) => {
      const m = JSON.parse(s);
      const versions = new Set([m.metadata.version, ...m.plugins.map((p) => p.version)]);
      return versions.size === 1 ? [...versions][0] : `mixed(${[...versions].join(',')})`;
    },
    set: (s, v) => s.replace(/("version":\s*")[^"]+(")/g, `$1${v}$2`),
  },
  'server.json': {
    get: (s) => {
      const m = JSON.parse(s);
      const versions = new Set([m.version, ...m.packages.map((p) => p.version)]);
      return versions.size === 1 ? [...versions][0] : `mixed(${[...versions].join(',')})`;
    },
    set: (s, v) => s.replace(/("version":\s*")[^"]+(")/g, `$1${v}$2`),
  },
  'plugin.yaml': {
    get: (s) => (s.match(/^version:\s*(\S+)/m) || [])[1],
    set: (s, v) => s.replace(/^version:\s*\S+/m, `version: ${v}`),
  },
};

function read(rel) {
  return fs.readFileSync(path.join(root, rel), 'utf8');
}

function versions() {
  return Object.fromEntries(Object.entries(files).map(([rel, h]) => [rel, h.get(read(rel))]));
}

function check(tag) {
  const found = versions();
  const unique = new Set(Object.values(found));
  let ok = unique.size === 1;
  const [version] = unique;
  if (ok && !SEMVER.test(version)) ok = false;
  if (ok && tag && tag.replace(/^refs\/tags\//, '') !== `v${version}`) {
    console.error(`Tag ${tag} does not match manifest version v${version}`);
    ok = false;
  }
  if (ok && !read('CHANGELOG.md').includes(`## v${version}`)) {
    console.error(`CHANGELOG.md has no "## v${version}" section`);
    ok = false;
  }
  for (const [rel, v] of Object.entries(found)) console.log(`${ok ? '✓' : '•'} ${rel}: ${v}`);
  if (!ok) {
    console.error('Version check failed.');
    return 1;
  }
  console.log(`All manifests at v${version}`);
  return 0;
}

function set(version) {
  if (!SEMVER.test(version || '')) {
    console.error('Usage: release-version.cjs set X.Y.Z');
    return 2;
  }
  for (const [rel, h] of Object.entries(files)) {
    fs.writeFileSync(path.join(root, rel), h.set(read(rel), version));
    console.log(`set ${rel} -> ${version}`);
  }
  return 0;
}

const [cmd, arg] = process.argv.slice(2);
if (cmd === 'check') process.exit(check(arg));
if (cmd === 'set') process.exit(set(arg));
console.error('Usage: release-version.cjs check [vX.Y.Z] | set X.Y.Z');
process.exit(2);
