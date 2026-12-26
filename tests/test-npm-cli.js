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

// npm and npx refuse to install (EBADPLATFORM) on any platform missing here.
for (const platform of ['darwin', 'linux', 'win32']) {
  assert.ok(pkg.os.includes(platform), `package.json "os" must include ${platform}`);
}

const isWindows = process.platform === 'win32';
// realpath resolves Windows 8.3 short names (RUNNER~1) so path checks compare like with like.
const tmp = fs.realpathSync.native(fs.mkdtempSync(path.join(os.tmpdir(), 'shipframe-npm-')));
try {
  // npm is npm.cmd on Windows, which needs a shell.
  const tarball = execFileSync('npm', ['pack', '--silent', '--pack-destination', tmp], { cwd: root, encoding: 'utf8', shell: isWindows }).trim().split(/\r?\n/).pop().trim();
  // Install the tarball with npm itself, so platform limits are enforced as they
  // are for users; unpacking it by hand below would hide them.
  const npmProject = path.join(tmp, 'npm-project');
  fs.mkdirSync(npmProject);
  fs.writeFileSync(path.join(npmProject, 'package.json'), '{"private":true}\n');
  execFileSync('npm', ['install', `../${tarball}`, '--no-audit', '--no-fund', '--offline'], { cwd: npmProject, encoding: 'utf8', shell: isWindows });
  assert.ok(fs.existsSync(path.join(npmProject, 'node_modules', 'shipframe', 'bin', 'shipframe.js')));

  // Mirror npx's layout (…/_npx/<hash>/node_modules/shipframe): a node_modules
  // segment above the package root must not filter out the package itself.
  const unpack = path.join(tmp, '_npx', 'node_modules');
  fs.mkdirSync(unpack, { recursive: true });
  // Relative archive path: GNU tar (Git Bash) reads "C:" as a remote host.
  execFileSync('tar', ['-xzf', `../../${tarball}`], { cwd: unpack });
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
  const env = { ...process.env, HOME: home, USERPROFILE: home, XDG_DATA_HOME: path.join(tmp, 'data'), XDG_STATE_HOME: path.join(tmp, 'state'), CI: 'true' };
  const run = (args) => spawnSync(process.execPath, [cli, ...args], { cwd: project, env, encoding: 'utf8', input: '' });

  const version = run(['--version']);
  assert.equal(version.status, 0);
  assert.equal(version.stdout.trim(), `shipframe ${pkg.version}`);

  // init runs from the package without staging a release or needing bash.
  fs.writeFileSync(path.join(project, 'go.mod'), 'module example.com/app\n');
  const init = run(['init']);
  assert.equal(init.status, 0, init.stderr || init.stdout);
  assert.match(fs.readFileSync(path.join(project, '.shipframe', 'profile.md'), 'utf8'), /^### go$/m);

  const install = run(['install', '--agents']);
  assert.equal(install.status, 0, install.stderr || install.stdout);
  const current = path.join(tmp, 'data', 'shipframe', 'releases', 'current');
  assert.equal(fs.realpathSync(current), fs.realpathSync(path.join(tmp, 'data', 'shipframe', 'releases', pkg.version)));
  const skill = path.join(home, '.agents', 'skills', 'code-review');
  if (fs.lstatSync(skill).isSymbolicLink()) {
    const link = fs.readlinkSync(skill);
    if (isWindows) {
      assert.equal(fs.realpathSync(skill), fs.realpathSync(path.join(current, 'skills', 'code-review')));
    } else {
      assert.ok(link.startsWith(current), `skill link should use the stable current path, got ${link}`);
    }
  } else {
    // Native Windows without symlink permission: a copy marked by the installer.
    assert.ok(isWindows, 'skills are copied only on native Windows');
    assert.ok(fs.existsSync(path.join(skill, '.shipframe-copy')), 'copied skill must carry the .shipframe-copy marker');
  }
  assert.match(fs.readFileSync(path.join(project, 'AGENTS.md'), 'utf8'), /BEGIN shipframe/);

  // Removing the unpacked npx copy must not break installed links.
  fs.rmSync(pkgDir, { recursive: true, force: true });
  assert.ok(fs.existsSync(path.join(home, '.agents', 'skills', 'code-review', 'SKILL.md')));

  console.log('npm CLI ok');
} finally {
  fs.rmSync(tmp, { recursive: true, force: true });
}
