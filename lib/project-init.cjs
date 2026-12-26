'use strict';

// `shipframe init`: detect a project's stack and write a starter
// .shipframe/profile.md. Local files only, no network, no dependencies, and an
// existing profile is never touched. Detection markers mirror
// skills/init-project/SKILL.md ("Optional technology packs").
const fs = require('node:fs');
const path = require('node:path');

const PACKS_DIR = path.join(__dirname, '..', 'project-packs');
// Lookup order of the project-profile skill.
const PROFILE_FILES = ['shipframe.profile.md', '.shipframe/profile.md', '.shipframe/project-profile.md'];
const PROFILE = '.shipframe/profile.md';
const SKIP_DIRS = new Set(['node_modules', 'vendor', 'dist', 'build', 'target', 'coverage', 'venv', 'tmp']);
const LOCKFILES = [['pnpm-lock.yaml', 'pnpm'], ['yarn.lock', 'yarn'], ['bun.lock', 'bun'], ['bun.lockb', 'bun'], ['package-lock.json', 'npm']];
const SCRIPTS = ['lint', 'typecheck', 'type-check', 'check', 'build', 'test', 'test:e2e'];

function read(file) {
  try { return fs.readFileSync(file, 'utf8'); } catch { return ''; }
}
function readJson(file) {
  try {
    const value = JSON.parse(read(file));
    return value && typeof value === 'object' ? value : {};
  } catch { return {}; }
}
function subdirs(dir) {
  try {
    return fs.readdirSync(dir, { withFileTypes: true })
      .filter((entry) => entry.isDirectory() && !entry.name.startsWith('.') && !SKIP_DIRS.has(entry.name))
      .map((entry) => entry.name).sort();
  } catch { return []; }
}

function packsIn(dir) {
  let files;
  try { files = fs.readdirSync(dir); } catch { return []; }
  const has = (...names) => names.some((name) => files.includes(name));
  const ext = (pattern) => files.some((name) => pattern.test(name));
  const text = (pattern) => files.filter((name) => pattern.test(name)).map((name) => read(path.join(dir, name))).join('\n');
  const found = [];
  const add = (name, when) => { if (when) found.push(name); };

  if (has('package.json')) {
    const pkg = readJson(path.join(dir, 'package.json'));
    const deps = { ...pkg.dependencies, ...pkg.devDependencies };
    const dep = (name) => Object.hasOwn(deps, name);
    add('angular', dep('@angular/core'));
    add('nextjs', dep('next'));
    add('react-vite', dep('react') && dep('vite'));
    add('vue-nuxt', dep('vue') || dep('nuxt'));
    add('svelte-kit', dep('@sveltejs/kit'));
    add('nestjs', dep('@nestjs/core'));
    add('nodejs', pkg.engines?.node || has('.nvmrc', '.node-version'));
    add('typescript', has('tsconfig.json'));
    // The generic pack only helps when nothing more specific matched.
    add('javascript', found.length === 0);
  }

  const python = text(/^(requirements.*\.txt|pyproject\.toml|setup\.py|setup\.cfg|Pipfile)$/).replace(/#.*$/gm, '');
  const pyDep = (name) => new RegExp(`(^|["'\\s])${name}(?![\\w.-])`, 'im').test(python);
  add('python', python || has('manage.py', 'requirements.txt', 'pyproject.toml', 'setup.py', 'Pipfile'));
  add('fastapi', pyDep('fastapi'));
  add('django', has('manage.py') || pyDep('django'));

  if (has('composer.json')) {
    add('php', true);
    add('laravel', readJson(path.join(dir, 'composer.json')).require?.['laravel/framework']);
  }
  add('rails', /^\s*gem\s+["']rails["']/m.test(text(/^Gemfile$/)));
  add('spring-boot', /spring-boot|org\.springframework\.boot/.test(text(/^(pom\.xml|build\.gradle(\.kts)?)$/)));
  add('dotnet', ext(/\.(slnx?|csproj|fsproj|vbproj)$/));
  add('go', has('go.mod'));
  add('rust', has('Cargo.toml'));
  add('flutter', /sdk:\s*flutter/.test(text(/^pubspec\.yaml$/)));
  add('terraform', has('.terraform.lock.hcl') || ext(/\.tf$/));
  return found;
}

// The project root, its direct children, and one level below them
// (apps/web, packages/ui, services/api).
function detect(root) {
  const dirs = ['.'];
  for (const child of subdirs(root)) {
    dirs.push(child);
    for (const nested of subdirs(path.join(root, child))) dirs.push(`${child}/${nested}`);
  }
  const byPack = new Map();
  for (const dir of dirs) {
    for (const name of packsIn(path.join(root, dir))) byPack.set(name, [...(byPack.get(name) || []), dir]);
  }
  // A bare workspace root (package.json only) adds nothing next to real packs.
  if (byPack.size > 1) byPack.delete('javascript');

  const manager = LOCKFILES.find(([file]) => fs.existsSync(path.join(root, file)))?.[1] || 'npm';
  const scripts = readJson(path.join(root, 'package.json')).scripts || {};
  return {
    packs: [...byPack].map(([name, paths]) => ({ name, paths })),
    commands: SCRIPTS.filter((name) => Object.hasOwn(scripts, name)).map((name) => `${manager} run ${name}`),
  };
}

function section(markdown, heading) {
  const start = markdown.indexOf(`\n## ${heading}\n`);
  if (start === -1) return '';
  const body = markdown.slice(start + heading.length + 5);
  const end = body.indexOf('\n## ');
  return (end === -1 ? body : body.slice(0, end)).trim();
}

function render({ packs, commands }) {
  const todo = (text) => `- TODO: ${text}`;
  const lines = [
    '# ShipFrame project profile', '',
    'Project rules that ShipFrame skills read before planning, reviewing, and releasing.',
    'Generated by `shipframe init`: review it, replace each TODO, delete what does not apply, and commit it.', '',
    '## Repo topology', '',
    ...(packs.length ? packs.map((p) => `- ${p.name}: ${p.paths.map((dir) => `\`${dir}\``).join(', ')}`) : [todo('describe the apps and packages in this repository.')]), '',
    '## Verification', '',
    ...(commands.length ? commands.map((command) => `- \`${command}\``) : [todo('list the lint, test, and build commands CI runs.')]),
    todo('list the routes or endpoints to smoke-test.'), '',
    '## Release process', '',
    todo('base branch, version and tag policy, who approves, and how a deploy is triggered.'),
    todo('evidence required before a release is declared done.'), '',
    '## Project-specific constraints', '',
    todo('i18n, approved copy, access control, or client rules. Delete this section if there are none.'), '',
  ];
  if (packs.length) {
    lines.push('## Stack guidance', '');
    for (const { name } of packs) {
      const pack = read(path.join(PACKS_DIR, name, 'README.md'));
      lines.push(`### ${name}`, '');
      for (const heading of ['Review focus', 'Release/verify']) {
        const body = section(pack, heading);
        if (body) lines.push(`**${heading}**`, '', body, '');
      }
    }
  }
  return `${lines.join('\n').trimEnd()}\n`;
}

function init(root, { dryRun = false } = {}) {
  const existing = PROFILE_FILES.find((file) => fs.existsSync(path.join(root, file)));
  if (existing) return { status: 'exists', file: existing };
  const detected = detect(root);
  const content = render(detected);
  if (dryRun) return { status: 'dry-run', file: PROFILE, content, ...detected };
  fs.mkdirSync(path.join(root, '.shipframe'), { recursive: true });
  // wx: fail instead of overwriting if the file appeared in the meantime.
  fs.writeFileSync(path.join(root, PROFILE), content, { flag: 'wx' });
  return { status: 'created', file: PROFILE, ...detected };
}

const USAGE = `Usage: shipframe init [--dry-run] [--project-dir DIR]

Detects the project's stack and writes a starter ${PROFILE} with its
verification commands and stack-specific review and release guidance.
An existing profile is never changed.
`;

function main(args) {
  let root = process.cwd();
  let dryRun = false;
  for (let i = 0; i < args.length; i++) {
    if (args[i] === '--dry-run') dryRun = true;
    else if (args[i] === '--project-dir' && args[i + 1]) root = path.resolve(args[++i]);
    else if (args[i] === '-h' || args[i] === '--help') { process.stdout.write(USAGE); return 0; }
    else { process.stderr.write(`Unknown or incomplete option: ${args[i]}\n\n${USAGE}`); return 2; }
  }
  if (!fs.existsSync(root) || !fs.statSync(root).isDirectory()) {
    console.error(`Not a directory: ${root}`);
    return 1;
  }
  let result;
  try { result = init(root, { dryRun }); } catch (error) {
    console.error(`Could not write the profile: ${error.message}`);
    return 1;
  }
  if (result.status === 'exists') {
    console.log(`This project already has a ShipFrame profile: ${result.file} (left unchanged).`);
    return 0;
  }
  if (result.status === 'dry-run') {
    process.stdout.write(result.content);
    console.error(`\nDry run: ${result.file} was not written.`);
    return 0;
  }
  console.log(`Created ${result.file}`);
  console.log(`  Stack    : ${result.packs.map((p) => p.name).join(', ') || 'not detected'}`);
  console.log(`  Commands : ${result.commands.join(', ') || 'none found in package.json'}`);
  console.log('\nNext: replace the TODO lines, commit the file, and ask your agent for a plan or a review.');
  return 0;
}

module.exports = { detect, init, main };
if (require.main === module) process.exitCode = main(process.argv.slice(2));
