'use strict';

// Exercises the npm/npx entry point against a packed tarball in an isolated HOME.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync, spawnSync } = require('node:child_process');

const root = path.resolve(__dirname, '..');
const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
const plugin = JSON.parse(fs.readFileSync(path.join(root, '.claude-plugin/plugin.json'), 'utf8'));
assert.equal(pkg.version, plugin.version, 'package.json and plugin.json versions must match');

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'shipframe-npm-'));
try {
  const tarball = execFileSync('npm', ['pack', '--silent', '--pack-destination', tmp], { cwd: root, encoding: 'utf8' }).trim().split('\n').pop();
  // Mirror npx's layout (…/_npx/<hash>/node_modules/shipframe): a node_modules
  // segment above the package root must not filter out the package itself.
  const unpack = path.join(tmp, '_npx', 'node_modules');
  fs.mkdirSync(unpack, { recursive: true });
  execFileSync('tar', ['-xzf', path.join(tmp, tarball), '-C', unpack]);
  fs.renameSync(path.join(unpack, 'package'), path.join(unpack, 'shipframe'));
  const pkgDir = path.join(unpack, 'shipframe');
  const cli = path.join(pkgDir, 'bin', 'shipframe.js');
  for (const required of ['install.sh', 'agents-md/shipframe-workflow.md', 'skills/code-review/SKILL.md', '.claude-plugin/plugin.json']) {
    assert.ok(fs.existsSync(path.join(pkgDir, required)), `tarball is missing ${required}`);
  }
  assert.ok(!fs.existsSync(path.join(pkgDir, 'tests')), 'tests must not ship in the npm package');

  const home = path.join(tmp, 'home');
  const project = path.join(tmp, 'project');
  fs.mkdirSync(home);
  fs.mkdirSync(project);
  const env = { ...process.env, HOME: home, XDG_DATA_HOME: path.join(tmp, 'data'), XDG_STATE_HOME: path.join(tmp, 'state'), CI: 'true' };
  const run = (args) => spawnSync(process.execPath, [cli, ...args], { cwd: project, env, encoding: 'utf8', input: '' });

  const version = run(['--version']);
  assert.equal(version.status, 0);
  assert.equal(version.stdout.trim(), `shipframe ${pkg.version}`);

  const install = run(['install', '--agents']);
  assert.equal(install.status, 0, install.stderr || install.stdout);
  const current = path.join(tmp, 'data', 'shipframe', 'releases', 'current');
  assert.equal(fs.realpathSync(current), fs.realpathSync(path.join(tmp, 'data', 'shipframe', 'releases', pkg.version)));
  const link = fs.readlinkSync(path.join(home, '.agents', 'skills', 'code-review'));
  assert.ok(link.startsWith(current), `skill link should use the stable current path, got ${link}`);
  assert.match(fs.readFileSync(path.join(project, 'AGENTS.md'), 'utf8'), /BEGIN shipframe/);

  // Removing the unpacked npx copy must not break installed links.
  fs.rmSync(pkgDir, { recursive: true, force: true });
  assert.ok(fs.existsSync(path.join(home, '.agents', 'skills', 'code-review', 'SKILL.md')));

  console.log('npm CLI ok');
} finally {
  fs.rmSync(tmp, { recursive: true, force: true });
}
