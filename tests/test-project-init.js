'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { test } = require('node:test');
const { detect, init } = require('../lib/project-init.cjs');

function project(t, files) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'shipframe-init-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  for (const [name, content] of Object.entries(files)) {
    fs.mkdirSync(path.dirname(path.join(dir, name)), { recursive: true });
    fs.writeFileSync(path.join(dir, name), typeof content === 'string' ? content : JSON.stringify(content));
  }
  return dir;
}
const packs = (dir) => detect(dir).packs.map((p) => p.name);

const CASES = [
  ['angular', { 'package.json': { dependencies: { '@angular/core': '20' } } }],
  ['nextjs', { 'package.json': { dependencies: { next: '16', react: '19' } } }],
  ['react-vite', { 'package.json': { dependencies: { react: '19' }, devDependencies: { vite: '7' } } }],
  ['vue-nuxt', { 'package.json': { dependencies: { nuxt: '4' } } }],
  ['svelte-kit', { 'package.json': { devDependencies: { '@sveltejs/kit': '2' } } }],
  ['nestjs', { 'package.json': { dependencies: { '@nestjs/core': '11' } } }],
  ['nodejs', { 'package.json': { engines: { node: '>=18' } } }],
  ['javascript', { 'package.json': {} }],
  ['typescript', { 'package.json': {}, 'tsconfig.json': '{}' }],
  ['python', { 'pyproject.toml': '[project]\nname = "app"\n' }],
  ['fastapi', { 'requirements.txt': 'fastapi[standard]==0.115\n' }],
  ['django', { 'manage.py': '' }],
  ['php', { 'composer.json': {} }],
  ['laravel', { 'composer.json': { require: { 'laravel/framework': '^12' } } }],
  ['rails', { Gemfile: "gem 'rails', '~> 8.0'\n" }],
  ['spring-boot', { 'build.gradle.kts': 'plugins { id("org.springframework.boot") }' }],
  ['dotnet', { 'App.csproj': '<Project/>' }],
  ['go', { 'go.mod': 'module x\n' }],
  ['rust', { 'Cargo.toml': '[package]\n' }],
  ['flutter', { 'pubspec.yaml': 'dependencies:\n  flutter:\n    sdk: flutter\n' }],
  ['terraform', { 'main.tf': '' }],
];
for (const [pack, files] of CASES) {
  test(`detects ${pack}`, (t) => assert.ok(packs(project(t, files)).includes(pack)));
}

test('every technology pack has a detection case', () => {
  const root = path.join(__dirname, '..', 'project-packs');
  const technology = fs.readdirSync(root).filter((name) => {
    const readme = path.join(root, name, 'README.md');
    return fs.existsSync(readme) && /^## Detect$/m.test(fs.readFileSync(readme, 'utf8'));
  });
  assert.deepEqual(technology.sort(), CASES.map(([name]) => name).sort());
});

test('does not mistake similar names for a framework', (t) => {
  assert.deepEqual(packs(project(t, { 'requirements.txt': '# django later\nfastapi-utils==1\n' })), ['python']);
  assert.deepEqual(packs(project(t, { Gemfile: "gem 'rails-html-sanitizer'\n" })), []);
  assert.deepEqual(packs(project(t, { 'pubspec.yaml': 'name: cli\n' })), []);
});

test('scans workspaces and skips dependency folders', (t) => {
  const dir = project(t, {
    'package.json': { private: true },
    'apps/web/package.json': { dependencies: { next: '16' } },
    'services/api/go.mod': 'module api\n',
    'node_modules/x/Cargo.toml': '',
    'vendor/y/go.mod': '',
  });
  const found = detect(dir).packs;
  assert.deepEqual(found.map((p) => p.name).sort(), ['go', 'nextjs']);
  assert.deepEqual(found.find((p) => p.name === 'nextjs').paths, ['apps/web']);
});

test('uses the lockfile package manager and only scripts that exist', (t) => {
  const dir = project(t, { 'package.json': { scripts: { test: 'vitest', build: 'vite build', deploy: 'x' } }, 'pnpm-lock.yaml': '' });
  assert.deepEqual(detect(dir).commands, ['pnpm run build', 'pnpm run test']);
});

test('writes a self-contained profile without machine paths', (t) => {
  const dir = project(t, { 'go.mod': 'module x\n' });
  const result = init(dir);
  assert.equal(result.status, 'created');
  const text = fs.readFileSync(path.join(dir, '.shipframe', 'profile.md'), 'utf8');
  assert.match(text, /^## Release process$/m);
  assert.match(text, /^### go$/m);
  assert.match(text, /^\*\*Review focus\*\*$/m);
  assert.ok(!text.includes(path.resolve(__dirname, '..')) && !text.includes(dir));
});

test('never overwrites an existing profile, in any supported location', (t) => {
  for (const file of ['shipframe.profile.md', '.shipframe/profile.md', '.shipframe/project-profile.md']) {
    const dir = project(t, { [file]: 'mine', 'go.mod': '' });
    assert.deepEqual(init(dir), { status: 'exists', file });
    assert.equal(fs.readFileSync(path.join(dir, file), 'utf8'), 'mine');
  }
});

test('dry run writes nothing; malformed or unknown projects still work', (t) => {
  const dir = project(t, { 'package.json': '{broken' });
  assert.equal(init(dir, { dryRun: true }).status, 'dry-run');
  assert.ok(!fs.existsSync(path.join(dir, '.shipframe')));
  assert.equal(init(dir).status, 'created');
  assert.equal(init(project(t, {})).status, 'created');
});
