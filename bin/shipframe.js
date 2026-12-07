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
  upgrade                Re-run install for every recorded target.
  doctor                 Run diagnostics (install --doctor).
  uninstall              Remove ShipFrame artifacts (dry-run unless --yes).
  version, --version     Print the ShipFrame version.
  star                   Star the ShipFrame GitHub repo (uses your gh login).

Run "shipframe install --help" for every installer option.

Examples:
  npx shipframe install --claude
  npx shipframe install --agents
  npx shipframe@latest upgrade
`;

function findBash() {
  const result = spawnSync('bash', ['-c', 'echo ok'], { encoding: 'utf8' });
  return result.status === 0 && result.stdout.trim() === 'ok';
}

function stageRelease() {
  const target = path.join(releasesDir, version);
  const marker = path.join(target, '.shipframe-npm-release');
  if (packageRoot === target || fs.existsSync(marker)) return target;
  fs.mkdirSync(releasesDir, { recursive: true });
  const staging = `${target}.tmp-${process.pid}`;
  fs.rmSync(staging, { recursive: true, force: true });
  fs.cpSync(packageRoot, staging, {
    recursive: true,
    // Only skip node_modules *inside* the package: npx itself installs the
    // package under …/node_modules/shipframe.
    filter: (src) => !path.relative(packageRoot, src).split(path.sep).includes('node_modules'),
  });
  fs.writeFileSync(path.join(staging, '.shipframe-npm-release'), `${version}\n`);
  fs.rmSync(target, { recursive: true, force: true });
  fs.renameSync(staging, target);
  return target;
}

function pointCurrent(target) {
  const tmpLink = `${currentLink}.tmp-${process.pid}`;
  fs.rmSync(tmpLink, { force: true });
  fs.symlinkSync(target, tmpLink);
  fs.renameSync(tmpLink, currentLink);
}

function runInstaller(args) {
  if (process.platform === 'win32') {
    console.error('ShipFrame needs a POSIX shell. On Windows, run it inside WSL: https://learn.microsoft.com/windows/wsl/');
    return 1;
  }
  if (!findBash()) {
    console.error('ShipFrame needs bash on PATH.');
    return 1;
  }
  pointCurrent(stageRelease());
  const installer = path.join(currentLink, 'install.sh');
  const env = { ...process.env, SHIPFRAME_SOURCE_DIR: currentLink };
  const hasProjectDir = args.includes('--project-dir');
  const finalArgs = hasProjectDir ? args : ['--project-dir', process.cwd(), ...args];
  const result = spawnSync('bash', [installer, ...finalArgs], { stdio: 'inherit', env });
  if (result.error) {
    console.error(result.error.message);
    return 1;
  }
  return result.status ?? 1;
}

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
    case 'install':
      return runInstaller(rest);
    case 'upgrade':
      return runInstaller(['upgrade', ...rest]);
    case 'doctor':
      return runInstaller(['--doctor', ...rest]);
    case 'uninstall':
      return runInstaller(['--uninstall', ...rest]);
    case 'star':
      return runInstaller(['--star']);
    default:
      console.error(`Unknown command: ${command}\n`);
      process.stderr.write(USAGE);
      return 1;
  }
}

if (require.main === module) process.exit(main(process.argv.slice(2)));
module.exports = { main };
