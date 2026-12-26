#!/usr/bin/env node
'use strict';

// npm/npx entry point. npx runs packages from a disposable cache, so the CLI
// first copies itself into a version-stable directory and points the installer
// there; skill symlinks then survive cache cleanup and package upgrades.
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const packageRoot = path.resolve(__dirname, '..');
const { version } = require(path.join(packageRoot, 'package.json'));
const dataHome = process.env.XDG_DATA_HOME || path.join(os.homedir(), '.local', 'share');
const releasesDir = path.join(dataHome, 'shipframe', 'releases');
const currentLink = path.join(releasesDir, 'current');

const USAGE = `Usage: shipframe <command> [options]

Commands:
  install --claude       Install for Claude Code (plugin + shared skills).
  install --codex        Install for Codex CLI (skills + workflow).
  install --opencode     Install for OpenCode (skills + agents + prompt router).
  install --agents       Install for AGENTS.md agents (Cursor, Gemini CLI, Copilot,
                         Windsurf, Cline, ...) in the current project.
  install --openwork     Install shared skills for OpenWork.
  install --all          Install for Claude Code, OpenCode, and Codex.
  init                   Detect this project's stack and write .shipframe/profile.md
                         (--dry-run to preview).
  upgrade                Re-run install for every recorded target.
  doctor                 Run diagnostics (install --doctor).
  uninstall              Remove ShipFrame artifacts (dry-run unless --yes).
  version, --version     Print the ShipFrame version.
  star                   Star the ShipFrame GitHub repo (uses your gh login).
  mcp                    Run the ShipFrame MCP server on stdio (skills, prompts,
                         and the route tool for any MCP client).

Run "shipframe install --help" for every installer option.

Examples:
  npx shipframe install --claude
  npx shipframe install --agents
  npx shipframe init --dry-run
  npx shipframe@latest upgrade

See a real run (Codex fixes an issue test-first and opens a PR with evidence):
  https://github.com/juanitourquiza/shipframe-demo
`;

const DEMO_HINT = `
Try it on a real issue: clone https://github.com/juanitourquiza/shipframe-demo
and ask your agent "Fix issue #2 — tests first, then open a draft PR with the evidence."
`;

function findBash() {
  const result = spawnSync('bash', ['-c', 'echo ok'], { encoding: 'utf8' });
  return result.status === 0 && result.stdout.trim() === 'ok';
}

// Native Windows: use Git for Windows bash (MSYS). C:\Windows\System32\bash.exe
// is the WSL launcher and would install into the Linux filesystem instead.
function findWindowsBash() {
  const env = process.env;
  const pathDirs = (env.PATH || '').split(path.delimiter).filter(Boolean);
  // Prefer Git\bin\bash.exe: unlike Git\usr\bin\bash.exe it puts the POSIX
  // tools ahead of System32 (find.exe, sort.exe) on PATH.
  const candidates = [env.SHIPFRAME_BASH];
  for (const dir of pathDirs) {
    if (fs.existsSync(path.join(dir, 'git.exe'))) candidates.push(path.join(dir, '..', 'bin', 'bash.exe')); // Git\cmd
  }
  for (const root of [env.ProgramFiles, env['ProgramFiles(x86)'], env.LOCALAPPDATA && path.join(env.LOCALAPPDATA, 'Programs')]) {
    if (root) candidates.push(path.join(root, 'Git', 'bin', 'bash.exe'));
  }
  for (const dir of pathDirs) candidates.push(path.join(dir, 'bash.exe'));
  const windowsDir = (env.SystemRoot || env.windir || 'C:\\Windows').toLowerCase();
  const seen = new Set();
  for (const candidate of candidates.filter(Boolean)) {
    const resolved = path.resolve(candidate);
    const key = resolved.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    // Skip the WSL launchers (System32\bash.exe, WindowsApps\bash.exe).
    if (key.startsWith(`${windowsDir}\\`) || key.includes('\\windowsapps\\')) continue;
    if (!fs.existsSync(resolved)) continue;
    const probe = spawnSync(resolved, ['-c', 'uname -s'], { encoding: 'utf8' });
    if (probe.status === 0 && /^(MINGW|MSYS|CYGWIN)/.test(probe.stdout.trim())) return resolved;
  }
  return null;
}

// Git Bash accepts C:/Users/... but treats backslashes as escapes.
const toBashPath = (p) => (process.platform === 'win32' ? p.replace(/\\/g, '/') : p);

function stageRelease() {
  const target = path.join(releasesDir, version);
  const marker = path.join(target, '.shipframe-npm-release');
  if (packageRoot === target || fs.existsSync(marker)) return target;
  fs.mkdirSync(releasesDir, { recursive: true });
  const staging = `${target}.tmp-${process.pid}`;
  fs.rmSync(staging, { recursive: true, force: true });
  fs.cpSync(packageRoot, staging, {
    recursive: true,
    // Skip node_modules entries by name only. Comparing full paths breaks
    // because npx installs the package under …/node_modules/shipframe, and
    // Windows may report the same directory in another form (8.3 short names).
    filter: (src) => path.basename(src) !== 'node_modules',
  });
  if (!fs.existsSync(staging)) throw new Error(`Could not stage ShipFrame into ${staging}`);
  fs.writeFileSync(path.join(staging, '.shipframe-npm-release'), `${version}\n`);
  fs.rmSync(target, { recursive: true, force: true });
  fs.renameSync(staging, target);
  return target;
}

function pointCurrent(target) {
  if (process.platform === 'win32') {
    // Junctions need no Developer Mode; rename cannot replace a directory link.
    try { fs.unlinkSync(currentLink); } catch (error) { if (error.code !== 'ENOENT') throw error; }
    fs.symlinkSync(target, currentLink, 'junction');
    return;
  }
  const tmpLink = `${currentLink}.tmp-${process.pid}`;
  fs.rmSync(tmpLink, { force: true });
  fs.symlinkSync(target, tmpLink);
  fs.renameSync(tmpLink, currentLink);
}

function runInstaller(args) {
  let bash = 'bash';
  const env = { ...process.env, SHIPFRAME_SOURCE_DIR: toBashPath(currentLink) };
  if (process.platform === 'win32') {
    bash = findWindowsBash();
    if (!bash) {
      console.error([
        'ShipFrame needs Git Bash on Windows.',
        'Install Git for Windows (https://git-scm.com/download/win) and re-run, set SHIPFRAME_BASH to its bin\\bash.exe,',
        'or run ShipFrame inside WSL: https://learn.microsoft.com/windows/wsl/',
      ].join('\n'));
      return 1;
    }
    for (const key of ['HOME', 'XDG_DATA_HOME', 'XDG_STATE_HOME']) if (env[key]) env[key] = toBashPath(env[key]);
  } else if (!findBash()) {
    console.error('ShipFrame needs bash on PATH.');
    return 1;
  }
  pointCurrent(stageRelease());
  const installer = toBashPath(path.join(currentLink, 'install.sh'));
  const hasProjectDir = args.includes('--project-dir');
  const finalArgs = hasProjectDir
    ? args.map((arg, i) => (args[i - 1] === '--project-dir' ? toBashPath(arg) : arg))
    : ['--project-dir', toBashPath(process.cwd()), ...args];
  const result = spawnSync(bash, [installer, ...finalArgs], { stdio: 'inherit', env });
  if (result.error) {
    console.error(result.error.message);
    return 1;
  }
  return result.status ?? 1;
}

const MCP_RUNNING = Symbol('mcp-running');

function main(argv) {
  const [command, ...rest] = argv;
  switch (command) {
    case undefined:
    case 'help':
    case '-h':
    case '--help':
      process.stdout.write(USAGE);
      return 0;
    case 'version':
    case '--version':
    case '-V':
      console.log(`shipframe ${version}`);
      return 0;
    case 'install': {
      const status = runInstaller(rest);
      const quiet = rest.some((arg) => /^--(doctor|uninstall|repair|help)$|^-h$/.test(arg));
      if (status === 0 && !quiet) process.stdout.write(DEMO_HINT);
      return status;
    }
    case 'init':
      return require(path.join(packageRoot, 'lib', 'project-init.cjs')).main(rest);
    case 'upgrade':
      return runInstaller(['upgrade', ...rest]);
    case 'doctor':
      return runInstaller(['--doctor', ...rest]);
    case 'uninstall':
      return runInstaller(['--uninstall', ...rest]);
    case 'star':
      return runInstaller(['--star']);
    case 'mcp':
      if (rest.length) console.error(`shipframe mcp takes no options; ignoring: ${rest.join(' ')}`);
      // stdout carries JSON-RPC only. The server returns MCP_RUNNING and the
      // process exits on its own (flushing stdout) when the client closes stdin.
      require(path.join(packageRoot, 'lib', 'mcp-server.cjs')).serve();
      return MCP_RUNNING;
    default:
      console.error(`Unknown command: ${command}\n`);
      process.stderr.write(USAGE);
      return 1;
  }
}

if (require.main === module) {
  const status = main(process.argv.slice(2));
  if (status !== MCP_RUNNING) process.exit(status);
}
module.exports = { main };
