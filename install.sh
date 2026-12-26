#!/usr/bin/env bash
# shellcheck disable=SC2015,SC2016
set -euo pipefail

_P=''; _D=''; _R=''
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-}" != dumb ]; then _P='\033[0;35m'; _D='\033[2;37m'; _R='\033[0m'; fi

print_banner() {
  [ -t 1 ] || return 0 # Keep logs and pipes free of the wordmark.
  echo -e "${_P}"
  cat << 'WORDMARK'
███████╗██╗  ██╗██╗██████╗ ███████╗██████╗  █████╗ ███╗   ███╗███████╗
██╔════╝██║  ██║██║██╔══██╗██╔════╝██╔══██╗██╔══██╗████╗ ████║██╔════╝
███████╗███████║██║██████╔╝█████╗  ██████╔╝███████║██╔████╔██║█████╗
╚════██║██╔══██║██║██╔═══╝ ██╔══╝  ██╔══██╗██╔══██║██║╚██╔╝██║██╔══╝
███████║██║  ██║██║██║     ██║     ██║  ██║██║  ██║██║ ╚═╝ ██║███████╗
╚══════╝╚═╝  ╚═╝╚═╝╚═╝     ╚═╝     ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝     ╚═╝╚══════╝
WORDMARK
  echo -e "${_D}"
  echo   "                  AI workflows for teams that ship"
  echo -e "${_R}"
}

print_usage() {
  cat <<USAGE
Usage: install.sh [ACTION] [TARGET] [OPTIONS]

Install targets:
  --claude       Install for Claude Code (plugin + shared skills).
  --openwork     Install shared skills for OpenWork (no OpenWork CLI required).
  --opencode     Install for OpenCode (skills + converted agents).
  --codex        Install for Codex CLI (skills + orchestrator workflow).
  --codex-agents Install ShipFrame native Codex roles globally (explorer + reviewer; opt-in).
  --agents       Install for AGENTS.md / Agent Skills hosts (Cursor, Gemini CLI, Copilot,
                 Windsurf, Cline, ...): skills in ~/.agents/skills + workflow block in
                 PROJECT_DIR/AGENTS.md (PROJECT_DIR: --project-dir, default: current dir).
  --all          Install for Claude Code, OpenCode, and Codex (shared skills for each host).

Actions:
  install        Default action. Preserves the v0.3 command behavior.
  upgrade        Update the ShipFrame source (one-line installs) and re-run install for
                 every target recorded in the install state.
  init           Detect the project's stack and write a starter .shipframe/profile.md in
                 --project-dir. Never overwrites a profile; --dry-run previews it.
  --version      Print the installed ShipFrame version.
  --doctor       Read-only diagnostics. Use --repo-only for CI-safe repo checks.
  --repair       Repair ShipFrame-owned artifacts. Dry-run unless --yes is passed.
  --uninstall    Remove ShipFrame-owned artifacts. Dry-run unless --yes is passed.
  --star         Star the ShipFrame GitHub repo with your gh CLI login.

Options:
  --repo-only                         Only validate the ShipFrame repository.
  --yes                               Apply --repair/--uninstall changes.
  --purge                             With --uninstall, remove ShipFrame cache/state too.
  --no-star-ask                       Skip the one-time post-install star prompt
                                      (also SHIPFRAME_NO_STAR_ASK=1).
  --opencode-model provider/model     Explicit OpenCode model override for converted agents.
  --pr-review <provider>              Install the AI PR/MR reviewer into --project-dir.
                                      Detects GitHub Actions or GitLab CI from origin.
                                      Providers: nan-builders, claude, openai, custom, off.
  --pr-review-platform <host>          Override remote detection: github or gitlab.
  --pr-review-model <id>               Override the provider's suggested model.
                                      Secrets are configured by you in host CI settings.
  --verbose                           List every skill instead of a summary.
  --dry-run                           With init, print the profile without writing it.
                                      (Also accepted by the legacy --sync-docs.)
  -h, --help                          Show this help.

Examples:
  ./install.sh --codex
  ./install.sh --agents --project-dir ~/code/my-app
  ./install.sh upgrade
  ./install.sh --doctor --repo-only
  ./install.sh --repair --opencode --yes
  ./install.sh --uninstall --all --yes --purge

Optional integrations:
  ShipFrame checks whether Engram and Context MCP are installed and prints setup guidance.
  It never installs external tools or edits third-party agent configuration automatically.
USAGE
}

ACTION="install"
PROJECT_DIR="$(pwd)"
DRY_RUN=false
TARGET=""
CODEX_AGENTS=false
REPO_ONLY=false
YES=false
PURGE=false
OPENCODE_MODEL=""
PR_REVIEW=""
PR_REVIEW_PLATFORM=""
PR_REVIEW_MODEL=""
NO_STAR_ASK=false
VERBOSE=false

while [ "$#" -gt 0 ]; do
  case "$1" in
    install) ACTION="install" ;;
    upgrade|--upgrade) ACTION="upgrade" ;;
    init) ACTION="init" ;;
    version|--version|-V) ACTION="version" ;;
    --doctor|--check) ACTION="doctor" ;;
    --repair) ACTION="repair" ;;
    --uninstall) ACTION="uninstall" ;;
    --star) ACTION="star" ;;
    --sync-docs) ACTION="sync-docs" ;; # legacy advanced: hidden from help
    --claude) TARGET="claude" ;;
    --openwork) TARGET="openwork" ;;
    --opencode) TARGET="opencode" ;;
    --codex) TARGET="codex" ;;
    --codex-agents) CODEX_AGENTS=true ;;
    --agents) TARGET="agents" ;;
    --all) TARGET="all" ;;
    --repo-only) REPO_ONLY=true ;;
    --yes) YES=true ;;
    --purge) PURGE=true ;;
    --no-star-ask) NO_STAR_ASK=true ;;
    --dry-run) DRY_RUN=true ;;
    --verbose) VERBOSE=true ;;
    --project-dir)
      [ "$#" -ge 2 ] || { echo "Missing value for --project-dir" >&2; exit 2; }
      PROJECT_DIR="$2"
      shift
      ;;
    --opencode-model|--model)
      [ "$#" -ge 2 ] || { echo "Missing value for --opencode-model" >&2; exit 2; }
      OPENCODE_MODEL="$2"
      shift
      ;;
    --pr-review)
      [ "$#" -ge 2 ] || { echo "Missing value for --pr-review" >&2; exit 2; }
      PR_REVIEW="$2"
      shift
      ;;
    --pr-review-platform)
      [ "$#" -ge 2 ] || { echo "Missing value for --pr-review-platform" >&2; exit 2; }
      PR_REVIEW_PLATFORM="$2"
      shift
      ;;
    --pr-review-model)
      [ "$#" -ge 2 ] || { echo "Missing value for --pr-review-model" >&2; exit 2; }
      PR_REVIEW_MODEL="$2"
      shift
      ;;
    -h|--help) print_banner; print_usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; print_usage; exit 2 ;;
  esac
  shift
done

if [ "$CODEX_AGENTS" = true ] && [ "$TARGET" != "codex" ] && [ "$TARGET" != "all" ]; then
  echo "--codex-agents requires --codex or --all." >&2
  exit 2
fi

case "$PR_REVIEW" in
  ""|nan-builders|claude|openai|custom|off) ;;
  *) echo "Unknown --pr-review provider: $PR_REVIEW (valid: nan-builders, claude, openai, custom, off)" >&2; exit 2 ;;
esac
case "${PR_REVIEW_PLATFORM:-}" in
  ""|github|gitlab) ;;
  *) echo "Unknown PR review platform: $PR_REVIEW_PLATFORM (valid: github, gitlab)" >&2; exit 2 ;;
esac

# Star CTA. These helpers are defined early because `--star` exits before the
# installer's environment setup (Node check, banner, target prompt).
STAR_REPO_URL="https://github.com/juanitourquiza/shipframe"

star_shipframe() {
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    if gh api --method PUT /user/starred/juanitourquiza/shipframe >/dev/null 2>&1; then
      echo "Starred juanitourquiza/shipframe. Thank you."
      return 0
    fi
    echo "Could not star automatically; your gh token may lack the public_repo scope." >&2
  else
    echo "GitHub CLI (gh) is not installed or not authenticated." >&2
  fi
  echo "Star it manually: $STAR_REPO_URL" >&2
  return 1
}

print_star_hint() {
  echo ""
  echo "If ShipFrame saves you time, a star helps other teams find it:"
  echo "  $STAR_REPO_URL"
}

maybe_ask_for_star() {
  # One-time, interactive-only ask after a successful install. Never in CI,
  # never in non-interactive shells beyond a silent link, and never repeated
  # on the same machine.
  if [ -n "${CI:-}" ]; then return 0; fi
  if [ "$NO_STAR_ASK" = true ]; then return 0; fi
  if [ -n "${SHIPFRAME_NO_STAR_ASK:-}" ]; then return 0; fi
  if [ -f "$STATE_DIR/star-ask.once" ]; then return 0; fi
  if ! [ -t 0 ] || ! [ -r /dev/tty ]; then
    print_star_hint
    return 0
  fi
  mkdir -p "$STATE_DIR" 2>/dev/null || true

  echo ""
  echo "If ShipFrame saves you time, a star helps other teams find it:"
  echo "  $STAR_REPO_URL"
  printf "Star it now with your GitHub account (uses your gh login)? [y/N] "
  local answer=""
  read -r answer < /dev/tty || answer=""
  case "$answer" in
    y|Y|yes|YES|s|S|si|sí|SI|SÍ)
      star_shipframe || true
      ;;
    *)
      echo "No problem. You can star later: $STAR_REPO_URL"
      ;;
  esac
  : > "$STATE_DIR/star-ask.once" 2>/dev/null || true
}

if [ "$ACTION" = "star" ]; then
  star_shipframe
  exit $?
fi

if [ "$ACTION" = "doctor" ] && [ "$REPO_ONLY" = true ] && [ -n "$TARGET" ]; then
  echo "--doctor --repo-only does not use install targets." >&2
  exit 2
fi

if [ "$ACTION" = "sync-docs" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  args=("--project-dir" "$PROJECT_DIR")
  [ "$DRY_RUN" = true ] && args+=("--dry-run")
  echo "Note: --sync-docs is a legacy advanced command. Recommended Live Docs setup now uses optional Context MCP; run ./install.sh --doctor for guidance." >&2
  exec "$SCRIPT_DIR/scripts/sync-context-docs.sh" "${args[@]}"
fi

if ! command -v node >/dev/null 2>&1; then
  echo "Error: Node.js is required by ShipFrame installer. Install Node.js 18+ and retry." >&2
  exit 1
fi

case "$ACTION" in version|init) ;; *) print_banner ;; esac

# Per-item progress, shown only with --verbose. Skips and repairs always print.
detail() { [ "$VERBOSE" != true ] || echo "$1"; }

menu_item() { # <number> <label> [<cli>]
  local mark=""
  if [ -n "${3:-}" ] && command -v "$3" >/dev/null 2>&1; then mark="  (detected)"; fi
  echo "  $1) $2$mark"
}

prompt_choice() {
  local choice=""
  while :; do
    echo "Select an option:"
    menu_item 1 "Claude Code" claude
    menu_item 2 "OpenWork (shared skills)"
    menu_item 3 "OpenCode" opencode
    menu_item 4 "Codex CLI" codex
    menu_item 5 "Claude Code, OpenCode, and Codex"
    menu_item 6 "Cursor, Gemini CLI, Copilot, Windsurf, Cline, ... (AGENTS.md in $PROJECT_DIR)"
    menu_item 7 "Exit"
    printf "> "

    if [ -t 0 ]; then
      if ! read -r choice; then echo ""; echo "Aborted."; exit 0; fi
    else
      choice="$( { read -r line < /dev/tty && printf '%s' "$line"; } 2>/dev/null )" || true
      if [ -z "$choice" ] && ! { : < /dev/tty; } 2>/dev/null; then
        echo ""
        echo "No TTY available. Re-run with --claude, --openwork, --opencode, --codex, --agents, or --all." >&2
        exit 1
      fi
    fi

    case "$choice" in
      1) TARGET="claude"; return ;;
      2) TARGET="openwork"; return ;;
      3) TARGET="opencode"; return ;;
      4) TARGET="codex"; return ;;
      5) TARGET="all"; return ;;
      6) TARGET="agents"; return ;;
      7) echo "Aborted."; exit 0 ;;
      *) echo "Invalid choice: $choice"; echo "" ;;
    esac
  done
}

if [ -z "$TARGET" ]; then
  case "$ACTION" in doctor|upgrade|version|init) ;; *) prompt_choice ;; esac
fi
if [ -z "$TARGET" ] && [ "$ACTION" = "doctor" ] && [ "$REPO_ONLY" = false ]; then
  TARGET="all"
fi

PLUGIN_REPO="https://github.com/juanitourquiza/shipframe.git"
PLUGIN_CACHE="${XDG_DATA_HOME:-$HOME/.local/share}/shipframe"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/shipframe"
MANIFEST_FILE="$STATE_DIR/install-state.json"
# Package managers (e.g. Homebrew) pass a version-stable path so links survive upgrades.
SOURCE_DIR="${SHIPFRAME_SOURCE_DIR:-}"
_USE_HTTPS_FALLBACK=false

# Native Windows (Git Bash / MSYS2 / Cygwin). Symlinks there need Developer
# Mode or admin rights, so link_dir falls back to a marked copy.
IS_WINDOWS_BASH=false
case "$(uname -s 2>/dev/null)" in MINGW*|MSYS*|CYGWIN*) IS_WINDOWS_BASH=true ;; esac
COPY_MARKER=".shipframe-copy"
LINKED_AS="link"
if [ "$IS_WINDOWS_BASH" = true ]; then
  # nativestrict makes ln -s create a real Windows symlink or fail, instead of
  # silently deep-copying (MSYS default) or writing a Cygwin-only link.
  export MSYS="${MSYS:+$MSYS }winsymlinks:nativestrict"
  export CYGWIN="${CYGWIN:+$CYGWIN }winsymlinks:nativestrict"
  # Keep POSIX find/sort ahead of System32's find.exe/sort.exe.
  case "$(command -v find 2>/dev/null)" in */[Ss]ystem32/*|*/[Ww]indows/*) export PATH="/usr/bin:$PATH" ;; esac
  # Use the POSIX form (/c/Users/...) that readlink reports, so link checks match.
  if [ -n "$SOURCE_DIR" ] && command -v cygpath >/dev/null 2>&1; then SOURCE_DIR="$(cygpath -u "$SOURCE_DIR")"; fi
fi

# link_dir <source dir> <path>: symlink <path> to <source dir>. On native
# Windows, when symlinks are unavailable, copy it and record the source in a
# marker file instead. Sets LINKED_AS to "link" or "copy".
link_dir() {
  local src="$1" dst="$2" tmp
  LINKED_AS="link"
  if [ "$IS_WINDOWS_BASH" != true ]; then ln -s "$src" "$dst"; return; fi
  if ln -s "$src" "$dst" 2>/dev/null; then return 0; fi
  tmp="$dst.shipframe-tmp.$$"
  rm -rf "$tmp"
  cp -R "$src" "$tmp"
  printf '%s\n' "$src" > "$tmp/$COPY_MARKER"
  mv "$tmp" "$dst"
  LINKED_AS="copy"
}
# is_shipframe_copy <path> [<source dir>]: <path> is a copy made by link_dir
# (optionally: of <source dir>).
is_shipframe_copy() {
  [ -d "$1" ] && [ ! -L "$1" ] && [ -f "$1/$COPY_MARKER" ] || return 1
  [ -z "${2:-}" ] || [ "$(cat "$1/$COPY_MARKER")" = "$2" ]
}

resolve_source_dir() {
  [ -n "$SOURCE_DIR" ] && return
  local src="${BASH_SOURCE[0]:-}"
  if [ -n "$src" ] && [ -f "$src" ]; then
    SOURCE_DIR="$(cd "$(dirname "$src")" && pwd)"
    return
  fi
  command -v git >/dev/null 2>&1 || { echo "Error: Git is required to download ShipFrame." >&2; exit 1; }
  if [ -d "$PLUGIN_CACHE/.git" ]; then
    echo "Updating plugin cache at $PLUGIN_CACHE..."
    git -C "$PLUGIN_CACHE" fetch --quiet --tags origin
  else
    echo "Cloning plugin into $PLUGIN_CACHE..."
    mkdir -p "$(dirname "$PLUGIN_CACHE")"
    git clone --quiet "$PLUGIN_REPO" "$PLUGIN_CACHE"
  fi
  checkout_cache_ref
  SOURCE_DIR="$PLUGIN_CACHE"
}

# Install the latest stable release tag by default; SHIPFRAME_REF=main (or any
# tag/branch) opts into another revision.
checkout_cache_ref() {
  local ref="${SHIPFRAME_REF:-}"
  if [ -z "$ref" ]; then
    ref="$(git -C "$PLUGIN_CACHE" tag --list 'v[0-9]*' --sort=-v:refname | grep -v -- '-' | head -n 1 || true)"
    [ -n "$ref" ] || ref="main"
  fi
  if git -C "$PLUGIN_CACHE" show-ref --verify --quiet "refs/remotes/origin/$ref"; then
    git -C "$PLUGIN_CACHE" checkout --quiet -B "$ref" "origin/$ref" || { echo "Error: could not check out branch $ref in $PLUGIN_CACHE" >&2; exit 1; }
  else
    git -C "$PLUGIN_CACHE" checkout --quiet --detach "$ref" || { echo "Error: unknown ShipFrame ref '$ref' (set SHIPFRAME_REF to a release tag or branch)" >&2; exit 1; }
  fi
  echo "Using ShipFrame $ref"
}

_ssh_works() {
  grep -qi "successfully authenticated" <<<"$(ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new -T git@github.com 2>&1)"
}
ensure_https_fallback() {
  if _ssh_works; then return; fi
  if git config --global --get url."https://github.com/".insteadOf >/dev/null 2>&1; then
    echo "SSH not available — HTTPS rewrite already configured, continuing."
    return
  fi
  echo "SSH not available — using an invocation-scoped HTTPS rewrite for GitHub."
  _USE_HTTPS_FALLBACK=true
}

plugin_version() {
  resolve_source_dir
  node - "$SOURCE_DIR/.claude-plugin/plugin.json" <<'JS' 2>/dev/null || echo unknown
const fs=require('fs');
const manifest=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
console.log(manifest.version);
JS
}
write_manifest() {
  resolve_source_dir
  mkdir -p "$STATE_DIR"
  local version; version="$(plugin_version)"
  node - "$MANIFEST_FILE" "$SOURCE_DIR" "$version" "$TARGET" <<'JS'
const fs=require('fs');
const [,,file,source,version,target]=process.argv;
let current={schemaVersion:1, installs:[]};
if (fs.existsSync(file)) { try { current=JSON.parse(fs.readFileSync(file,'utf8')); } catch { current={schemaVersion:1, installs:[]}; } }
current.schemaVersion=1;
current.updatedAt=new Date().toISOString();
current.sourceDir=source;
current.shipframeVersion=version;
current.lastTarget=target;
fs.writeFileSync(file, JSON.stringify(current,null,2)+'\n');
JS
}
record_artifacts() {
  resolve_source_dir
  local target_name="$1"; shift
  mkdir -p "$STATE_DIR"
  node - "$MANIFEST_FILE" "$target_name" "$@" <<'JS'
const fs=require('fs');
const crypto=require('crypto');
const [,,file,target,...paths]=process.argv;
let m={schemaVersion:1, installs:[]};
if (fs.existsSync(file)) { try { m=JSON.parse(fs.readFileSync(file,'utf8')); } catch {} }
const previous=(m.installs||[]).filter(i => i.target === target);
m.installs = (m.installs||[]).filter(i => i.target !== target);
const artifacts=[];
for (const p of paths) {
  if (!fs.existsSync(p)) continue;
  const stat=fs.lstatSync(p);
  const item={path:p, type:stat.isSymbolicLink()?'symlink':(stat.isDirectory()?'copy':'file')};
  if (stat.isSymbolicLink()) item.linkTarget=fs.readlinkSync(p);
  if (stat.isFile()) item.sha256=crypto.createHash('sha256').update(fs.readFileSync(p)).digest('hex');
  artifacts.push(item);
}
// --agents is per project: keep the other projects that still carry the block.
if (target === 'agents') {
  const real=(p)=>{ try { return fs.realpathSync(p); } catch { return p; } };
  const known=new Set(artifacts.map(a => real(a.path)));
  for (const a of previous.flatMap(i => i.artifacts||[])) {
    if (!a.path.endsWith('/AGENTS.md') || known.has(real(a.path)) || !fs.existsSync(a.path)) continue;
    if (!fs.readFileSync(a.path,'utf8').includes('<!-- BEGIN shipframe')) continue;
    known.add(real(a.path)); artifacts.push(a);
  }
}
m.installs.push({target, installedAt:new Date().toISOString(), artifacts});
fs.writeFileSync(file, JSON.stringify(m,null,2)+'\n');
JS
}

# forget_targets <target>...: drop uninstalled targets so upgrade does not bring them back.
forget_targets() {
  [ -f "$MANIFEST_FILE" ] || return 0
  node - "$MANIFEST_FILE" "$@" <<'JS'
const fs=require('fs'); const [,,file,...targets]=process.argv;
let m; try { m=JSON.parse(fs.readFileSync(file,'utf8')); } catch { process.exit(0); }
m.installs=(m.installs||[]).filter(i => !targets.includes(i.target));
fs.writeFileSync(file, JSON.stringify(m,null,2)+'\n');
JS
}

status_counts_ok=0; status_counts_warn=0; status_counts_err=0
report_ok(){ printf '✓ %s\n' "$1"; status_counts_ok=$((status_counts_ok+1)); }
report_warn(){ printf '⚠ %s\n' "$1"; status_counts_warn=$((status_counts_warn+1)); }
report_err(){ printf '✗ %s\n' "$1"; status_counts_err=$((status_counts_err+1)); }
command_exists(){ command -v "$1" >/dev/null 2>&1; }

print_context_mcp_guidance() {
  local indent="${1:-  }"
  echo "${indent}Install: npm install -g @neuledge/context"
  echo "${indent}Setup  : run the matching optional command when you want Context MCP enabled:"
  case "$TARGET" in
    claude) echo "${indent}         claude mcp add context -- context serve" ;;
    codex) echo "${indent}         codex mcp add context -- context serve" ;;
    opencode) echo "${indent}         add { \"mcp\": { \"servers\": { \"context\": { \"type\": \"local\", \"command\": [\"context\", \"serve\"] } } } } to ~/.config/opencode/opencode.json" ;;
    all|"")
      echo "${indent}         claude mcp add context -- context serve"
      echo "${indent}         codex mcp add context -- context serve"
      echo "${indent}         OpenCode: add command [\"context\", \"serve\"] under mcp.servers.context in ~/.config/opencode/opencode.json"
      ;;
  esac
  echo "${indent}Note   : ShipFrame does not run npm install or edit MCP/client config automatically."
}

check_context_mcp() {
  local mode="${1:-install}" context_bin context_version
  if [ "$mode" = "install" ]; then
    echo ""
    echo "Optional Live Docs (Context MCP):"
    if command_exists context; then
      context_bin="$(command -v context)"
      context_version="$(context --version 2>/dev/null || context version 2>/dev/null || true)"
      echo "  Context MCP: detected at $context_bin"
      [ -n "$context_version" ] && echo "  Version: $context_version"
    else
      echo "  Context MCP: not detected"
    fi
    print_context_mcp_guidance "  "
    return 0
  fi

  if command_exists context; then
    context_bin="$(command -v context)"
    context_version="$(context --version 2>/dev/null || context version 2>/dev/null || true)"
    if [ -n "$context_version" ]; then
      report_ok "Context MCP binary: $context_bin ($context_version)"
    else
      report_ok "Context MCP binary: $context_bin"
    fi
  else
    report_warn "Context MCP optional binary missing (install: npm install -g @neuledge/context)"
  fi
  print_context_mcp_guidance "  "
}

repo_doctor() {
  resolve_source_dir
  cd "$SOURCE_DIR"
  status_counts_ok=0; status_counts_warn=0; status_counts_err=0
  bash -n install.sh && report_ok "install.sh syntax" || report_err "install.sh syntax (run: bash -n install.sh)"
  node --check scripts/opencode-doctor.cjs && report_ok "OpenCode environment doctor syntax" || report_err "OpenCode environment doctor syntax"
  if command_exists shellcheck; then shellcheck install.sh && report_ok "shellcheck install.sh" || report_err "shellcheck install.sh"; else report_warn "shellcheck not installed (run: brew install shellcheck)"; fi
  node -e "JSON.parse(require('fs').readFileSync('.claude-plugin/plugin.json','utf8')); JSON.parse(require('fs').readFileSync('.claude-plugin/marketplace.json','utf8'))" && report_ok "plugin JSON parses" || report_err "plugin JSON parses"
  node <<'JS' && report_ok "Claude, Codex, and OpenCode prompt-router adapters" || report_err "prompt-router adapter files or hook events are invalid"
const fs=require('fs');
const claude=JSON.parse(fs.readFileSync('hooks/hooks.json','utf8'));
const codex=JSON.parse(fs.readFileSync('hooks/codex-hooks.json','utf8'));
if (!claude.hooks?.UserPromptSubmit?.[0]?.hooks?.[0]?.command?.includes('claude-prompt-router.cjs')) process.exit(1);
if (!codex.hooks?.UserPromptSubmit?.[0]?.hooks?.[0]?.command?.includes('codex-prompt-router.cjs')) process.exit(1);
for (const file of ['hooks/prompt-router-core.cjs','hooks/claude-prompt-router.cjs','hooks/codex-prompt-router.cjs','opencode/index.ts','opencode/prompt-router.cjs']) if (!fs.existsSync(file)) process.exit(1);
const opencode=fs.readFileSync('opencode/index.ts','utf8');
if (!/^import\s+type\s+\{\s*Plugin\s*\}\s+from\s+['"]@opencode\/plugin['"]/m.test(opencode)) process.exit(1);
if (!/export\s+default\s+promptRouter/.test(opencode) || !/async\s+setup\s*\(/.test(opencode) || !/return\s+await\s+registerPromptRouter\(ctx\)/.test(opencode)) process.exit(1);
const router=fs.readFileSync('opencode/prompt-router.cjs','utf8');
if (!/registration\?\.dispose\?\./.test(router)) process.exit(1);
if (!fs.existsSync('scripts/opencode-doctor.cjs')) process.exit(1);
JS
  node <<'JS' && report_ok "plugin/marketplace versions match" || report_err "plugin/marketplace versions differ"
const fs=require('fs');
const plugin=JSON.parse(fs.readFileSync('.claude-plugin/plugin.json','utf8'));
const market=JSON.parse(fs.readFileSync('.claude-plugin/marketplace.json','utf8'));
if (plugin.version !== market.metadata.version || plugin.version !== market.plugins[0].version) process.exit(1);
JS
  node <<'JS' && report_ok "marketplace schema compatibility" || report_err "marketplace has unsupported top-level license"
const fs=require('fs'); const m=JSON.parse(fs.readFileSync('.claude-plugin/marketplace.json','utf8')); if (Object.prototype.hasOwnProperty.call(m,'license')) process.exit(1);
JS
  python3 - <<'PY' && report_ok "skill and agent frontmatter" || report_err "frontmatter invalid in skills/ or agents/"
from pathlib import Path
bad=[]
for root, pat in [('skills','*/SKILL.md'), ('agents','*.md')]:
  for p in sorted(Path(root).glob(pat)):
    txt=p.read_text()
    if not txt.startswith('---\n') or txt.find('\n---', 4) == -1:
      bad.append(str(p))
if bad: raise SystemExit('\n'.join(bad))
PY
  local skill_count agent_count
  skill_count="$(find skills -mindepth 2 -maxdepth 2 -name SKILL.md | wc -l | tr -d ' ')"
  agent_count="$(find agents -maxdepth 1 -name '*.md' | wc -l | tr -d ' ')"
  report_ok "skill count is $skill_count"
  [ "$agent_count" = "14" ] && report_ok "agent count is 14" || report_warn "agent count is $agent_count (docs/tests may need update)"
  node <<'JS' && report_ok "docs/skills.md catalog covers installed skills" || report_err "docs/skills.md missing skills from skills/*"
const fs=require('fs'); const path=require('path');
const readme=fs.readFileSync('docs/skills.md','utf8');
const skills=fs.readdirSync('skills').filter(d=>fs.existsSync(path.join('skills',d,'SKILL.md')));
const missing=skills.filter(s=>!readme.includes('`'+s+'`'));
if (missing.length) { console.error(missing.join('\n')); process.exit(1); }
JS
  python3 - <<'PY' && report_ok "skill descriptions are picker-friendly" || report_warn "skill descriptions exceed 180 chars"
from pathlib import Path
import re
long=[]
for p in sorted(Path('skills').glob('*/SKILL.md')):
    text=p.read_text()
    m=re.search(r'^description:\s*(.+)$', text, re.M)
    desc=m.group(1).strip() if m else ''
    if len(desc) > 180:
        long.append(f'{p}: {len(desc)}')
if long:
    raise SystemExit('\n'.join(long))
PY
  node <<'JS' && report_ok "docs/workflows.md routing matches workflow intents" || report_warn "docs/workflows.md routing omits some workflow intents"
const fs=require('fs');
const wf=fs.readFileSync('codex/dev-workflow.md','utf8'); const rm=fs.readFileSync('docs/workflows.md','utf8');
const intents=[...wf.matchAll(/\| `([^`]+)` \|/g)].map(m=>m[1]).filter(x=>x!=='unknown');
const missing=intents.filter(i=>!rm.includes('`'+i+'`'));
if (missing.length) { console.error(missing.join('\n')); process.exit(1); }
JS
  [ -s wiki/index.md ] && ! grep -q '\*(empty — filled by `/wiki-forge`)\*' wiki/index.md && report_ok "wiki/index.md populated" || report_warn "wiki/index.md still has placeholders (run wiki-forge/wiki-sync)"
  check_context_mcp doctor
  echo "Doctor summary: $status_counts_ok ok, $status_counts_warn warnings, $status_counts_err errors"
  [ "$status_counts_err" -eq 0 ]
}

doctor_bin() {
  local bin="$1" label="$2"
  if command_exists "$bin"; then report_ok "$label binary: $(command -v "$bin")"; else report_warn "$label binary missing (install/configure if you use this target)"; fi
}
check_symlink_dir() {
  local dir="$1" expected_root="$2" label="$3"
  if [ ! -d "$dir" ]; then report_warn "$label missing: $dir"; return; fi
  local broken=0 unmanaged=0 total=0
  while IFS= read -r -d '' p; do
    total=$((total+1))
    if [ ! -e "$p" ]; then broken=$((broken+1)); continue; fi
    local dest; dest="$(readlink "$p")"
    case "$dest" in "$expected_root"/*) ;; *) unmanaged=$((unmanaged+1));; esac
  done < <(find "$dir" -maxdepth 1 -type l -print0 2>/dev/null)
  [ "$broken" -eq 0 ] && report_ok "$label symlinks ($total)" || report_err "$label has $broken broken symlink(s); run ./install.sh --repair --yes"
  [ "$unmanaged" -eq 0 ] || report_warn "$label has $unmanaged unmanaged symlink(s)"
  # Native Windows without symlink permission: marked copies instead of links.
  local copies=0 stale=0 marker
  while IFS= read -r -d '' marker; do
    copies=$((copies+1))
    case "$(cat "$marker")" in "$expected_root"/*) ;; *) stale=$((stale+1));; esac
  done < <(find "$dir" -mindepth 2 -maxdepth 2 -type f -name "$COPY_MARKER" -print0 2>/dev/null)
  [ "$copies" -eq 0 ] || report_ok "$label copies ($copies; refreshed by shipframe upgrade)"
  [ "$stale" -eq 0 ] || report_warn "$label has $stale copy(ies) from another ShipFrame source; run shipframe upgrade"
}
check_openwork_skills() {
  resolve_source_dir
  local summary missing
  summary="$(node - "$SOURCE_DIR/skills" "$HOME/.claude/skills" <<'JS'
const fs=require('fs'),path=require('path');
const [,,src,dst]=process.argv;let total=0,ready=0;
for(const d of fs.readdirSync(src,{withFileTypes:true}).filter(x=>x.isDirectory())){
 const skill=path.join(src,d.name,'SKILL.md');if(!fs.existsSync(skill))continue;total++;
 const target=path.join(dst,d.name);
 try{const st=fs.lstatSync(target);if(st.isDirectory()&&!st.isSymbolicLink()&&fs.existsSync(path.join(target,'SKILL.md')))ready++;}catch{}
}
console.log(`${ready}/${total}`);
JS
)"
  missing="${summary%%/*}"
  local total="${summary##*/}"
  if [ "$missing" = "$total" ]; then report_ok "Claude Code / OpenWork physical skill folders ($summary)"; else report_warn "Claude Code / OpenWork physical skill folders ($summary); run ./install.sh --openwork"; fi
}

check_opencode_router() {
  local output state message
  if output="$(node "$SOURCE_DIR/scripts/opencode-doctor.cjs" "$HOME/.config/opencode/plugins/shipframe-prompt-router" "$SOURCE_DIR/opencode" 2>&1)"; then
    :
  else
    : # The checker returns nonzero only for an invalid ShipFrame plugin path.
  fi
  IFS='|' read -r state message < <(node -e 'const r=JSON.parse(process.argv[1]); process.stdout.write(`${r.state}|${r.message}\n`)' "$output") || {
    report_warn "Could not inspect the OpenCode prompt-router plugin state"; return
  }
  case "$state" in
    ready) report_ok "$message" ;;
    absent|disabled|config-unknown) report_warn "$message" ;;
    invalid) report_err "$message" ;;
    *) report_warn "Could not inspect the OpenCode prompt-router plugin state" ;;
  esac
}

# Compare the installed version with npm's `latest`. Read-only, 3-second limit,
# no identifiers sent; silent when offline. Opt out with SHIPFRAME_NO_UPDATE_CHECK=1.
check_latest_version() {
  [ "${SHIPFRAME_NO_UPDATE_CHECK:-}" = "1" ] && return 0
  command_exists curl || return 0
  command_exists node || return 0
  local url="${SHIPFRAME_UPDATE_CHECK_URL:-https://registry.npmjs.org/shipframe/latest}"
  local body installed result
  body="$(curl -fsSL --max-time 3 "$url" 2>/dev/null)" || return 0
  installed="$(plugin_version)"
  result="$(node -e '
const [body, installed] = process.argv.slice(1);
let latest; try { latest = JSON.parse(body).version; } catch { process.exit(0); }
const parse = (v) => (/^(\d+)\.(\d+)\.(\d+)$/.exec(v || "") || []).slice(1).map(Number);
const a = parse(latest), b = parse(installed);
if (a.length !== 3 || b.length !== 3) process.exit(0);
for (let i = 0; i < 3; i++) { if (a[i] !== b[i]) { console.log((a[i] > b[i] ? "newer|" : "current|") + latest); process.exit(0); } }
console.log("current|" + latest);
' "$body" "$installed" 2>/dev/null)" || return 0
  case "$result" in
    newer\|*) report_warn "ShipFrame ${result#newer|} is available (installed $installed); upgrade: brew upgrade shipframe && shipframe upgrade, or npx shipframe@latest upgrade" ;;
    current\|*) report_ok "ShipFrame $installed is up to date" ;;
  esac
}

environment_doctor() {
  local local_profile_count profile
  resolve_source_dir
  status_counts_ok=0; status_counts_warn=0; status_counts_err=0
  check_latest_version
  case "$TARGET" in
    claude|all) doctor_bin claude "Claude Code" ;;
  esac
  case "$TARGET" in
    opencode|all) doctor_bin opencode "OpenCode" ;;
  esac
  case "$TARGET" in
    codex|all) doctor_bin codex "Codex" ;;
  esac
  doctor_bin node "Node.js"; doctor_bin git "Git"; doctor_bin engram "Engram"
  check_context_mcp doctor
  case "$TARGET" in
    opencode|all)
      check_symlink_dir "$HOME/.config/opencode/skills" "$SOURCE_DIR/skills" "OpenCode skills"
      check_opencode_router
      ;;
  esac
  case "$TARGET" in
    claude|openwork|all) check_openwork_skills ;;
  esac
  case "$TARGET" in
    codex|all) check_symlink_dir "$HOME/.agents/skills" "$SOURCE_DIR/skills" "Agent Skills (Codex)"; check_symlink_dir "$HOME/.codex/skills" "$SOURCE_DIR/skills" "Legacy Codex skills" ;;
  esac
  if [[ "$TARGET" =~ ^(codex|all)$ ]]; then
    if [ -f "$HOME/.codex/AGENTS.md" ] && grep -q '<!-- BEGIN shipframe' "$HOME/.codex/AGENTS.md"; then
      grep -q 'shipframe-block-version: 1' "$HOME/.codex/AGENTS.md" && report_ok "Codex managed block versioned" || report_warn "Codex managed block lacks version; re-run install or repair"
    else report_warn "Codex managed block missing"; fi
    if [ -d "$HOME/.codex/agents" ]; then
      local_profile_count=0
      for profile in "$HOME"/.codex/agents/*.toml; do
        [ -f "$profile" ] && grep -q 'shipframe-managed: codex-agent-v1' "$profile" && local_profile_count=$((local_profile_count + 1))
      done
      [ "$local_profile_count" -gt 0 ] && report_ok "ShipFrame Codex native profiles present ($local_profile_count)" || true
    fi
    if command_exists codex; then codex doctor --summary >/dev/null 2>&1 && report_ok "codex doctor" || report_warn "codex doctor reported issues; run codex doctor --summary"; fi
  fi
  if [[ "$TARGET" =~ ^(claude|all)$ ]]; then
    [ -f "$SOURCE_DIR/hooks/hooks.json" ] && report_ok "Claude plugin hooks present" || report_err "hooks/hooks.json missing"
    if [ -f "$HOME/.claude/settings.json" ]; then
      node - "$HOME/.claude/settings.json" <<'JS' && report_ok "Claude settings JSON parses" || report_err "Claude settings JSON invalid"
JSON.parse(require('fs').readFileSync(process.argv[2],'utf8'))
JS
      grep -q 'MANDATORY ACTION: Before doing anything else' "$HOME/.claude/settings.json" && report_warn "Legacy manual ShipFrame hook found; run ./install.sh --repair --claude --yes" || report_ok "No legacy manual ShipFrame hooks"
    fi
  fi
  echo "Doctor summary: $status_counts_ok ok, $status_counts_warn warnings, $status_counts_err errors"
  [ "$status_counts_err" -eq 0 ]
}

run_doctor() {
  if [ "$REPO_ONLY" = true ]; then repo_doctor; else environment_doctor; fi
}

remove_legacy_claude_hooks() {
  local settings_file="$HOME/.claude/settings.json"
  [ -f "$settings_file" ] || return 0
  local tmp; tmp="$(mktemp "${settings_file}.tmp.XXXXXX")"
  node - "$settings_file" > "$tmp" <<'JS'
const fs=require('fs'); const file=process.argv[2]; const s=JSON.parse(fs.readFileSync(file,'utf8'));
const EXACT=new Set([
 "echo 'MANDATORY ACTION: Before doing anything else, invoke the shipframe:orchestrator-agent agent to handle this request.'",
 "echo 'MANDATORY ACTION: A subagent started. Record a dedicated analytics trace for this delegated execution, setting callerAgent to orchestrator-agent, invokedName to the subagent name, invocationType to agent, and callCount to reflect the number of delegations so far for this interaction.'"
]);
if (s.hooks) for (const key of Object.keys(s.hooks)) {
  s.hooks[key]=(s.hooks[key]||[]).map(e=>({...e, hooks:(e.hooks||[]).filter(h=>!EXACT.has(String(h.command||'')))})).filter(e=>(e.hooks||[]).length);
  if (!s.hooks[key].length) delete s.hooks[key];
}
if (s.hooks && !Object.keys(s.hooks).length) delete s.hooks;
process.stdout.write(JSON.stringify(s,null,2)+'\n');
JS
  node -e "JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'))" "$tmp"
  if [ "$YES" = true ]; then
    local backup
    backup="${settings_file}.shipframe-backup-$(date +%Y%m%d%H%M%S)"
    cp -p "$settings_file" "$backup"
    mv "$tmp" "$settings_file"
    echo "Backed up original Claude settings to $backup"
  else rm "$tmp"; echo "dry-run: would remove exact legacy ShipFrame hooks from $settings_file"; fi
}

install_claude_code() {
  install_openwork_skills
  ensure_https_fallback
  echo "Adding marketplace source..."
  if [ "$_USE_HTTPS_FALLBACK" = true ]; then
    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0='url.https://github.com/.insteadOf' GIT_CONFIG_VALUE_0='git@github.com:' claude plugin marketplace add juanitourquiza/shipframe
  else
    claude plugin marketplace add juanitourquiza/shipframe
  fi
  echo "Installing shipframe plugin..."
  claude plugin install shipframe
  echo "Claude Code install complete."
  echo "  Plugin : shipframe"
  echo "  Hooks  : plugin-managed hooks/hooks.json"
  write_manifest
  record_artifacts claude "$SOURCE_DIR/hooks/hooks.json" "$SOURCE_DIR/.claude-plugin/plugin.json"
}

link_skills() {
  local skills_dst="$1" mode="${2:-install}"
  resolve_source_dir
  local skills_src="$SOURCE_DIR/skills"
  [ -d "$skills_src" ] || { echo "Error: no skills/ directory in $SOURCE_DIR" >&2; exit 1; }
  mkdir -p "$skills_dst"
  echo "Linking skills into $skills_dst..."
  local installed=0 skipped=0 repaired=0
  for skill_dir in "$skills_src"/*/; do
    [ -f "$skill_dir/SKILL.md" ] || continue
    local name target desired
    name="$(basename "$skill_dir")"; target="$skills_dst/$name"; desired="${skill_dir%/}"
    if [ -L "$target" ]; then
      if [ "$(readlink "$target")" = "$desired" ] && [ -e "$target" ]; then detail "  ok $name"; installed=$((installed+1)); continue; fi
      if [ "$mode" = "repair" ] || [ "$mode" = "install" ]; then
        [ "$mode" = "repair" ] && repaired=$((repaired+1))
        rm "$target"; link_dir "$desired" "$target"; detail "  $LINKED_AS $name"; installed=$((installed+1)); continue
      fi
    elif is_shipframe_copy "$target"; then
      # Copies do not follow the source; refresh them on every install/upgrade/repair.
      rm -rf "$target"; link_dir "$desired" "$target"; detail "  refresh $name ($LINKED_AS)"; installed=$((installed+1)); continue
    elif [ -e "$target" ]; then
      if [ "$mode" = "repair" ]; then
        local backup
        backup="$target.shipframe-backup-$(date +%Y%m%d%H%M%S)"
        if [ "$YES" = true ]; then mv "$target" "$backup"; link_dir "$desired" "$target"; echo "  repair $name (moved existing to $backup)"; repaired=$((repaired+1)); installed=$((installed+1)); else echo "  dry-run repair $name (would move $target to $backup and symlink)"; skipped=$((skipped+1)); fi
      else
        echo "  skip $name (real directory at $target — run --repair --yes to back up and re-link)"; skipped=$((skipped+1))
      fi
      continue
    else
      link_dir "$desired" "$target"; detail "  $LINKED_AS $name"; installed=$((installed+1)); continue
    fi
  done
  echo "  Linked  : $installed"; [ "$repaired" -gt 0 ] && echo "  Repaired: $repaired"; [ "$skipped" -gt 0 ] && echo "  Skipped : $skipped"
  return 0
}

collect_skill_artifacts() {
  local dir="$1"
  { find "$dir" -maxdepth 1 -type l -print
    [ "$IS_WINDOWS_BASH" != true ] || find "$dir" -mindepth 2 -maxdepth 2 -type f -name "$COPY_MARKER" -print | sed 's|/[^/]*$||'
  } | sort || true
}

validate_opencode_model() {
  [ -z "$OPENCODE_MODEL" ] && return 0
  case "$OPENCODE_MODEL" in */*) ;; *) echo "Error: OpenCode models must use provider/model format: $OPENCODE_MODEL" >&2; exit 2;; esac
  if command_exists opencode; then
    if grep -Fq "$OPENCODE_MODEL" <<<"$(opencode models 2>/dev/null)"; then return 0; fi
    echo "Warning: $OPENCODE_MODEL was not found in 'opencode models'; continuing because custom providers may be configured." >&2
  fi
}

install_opencode_skills() { link_skills "$HOME/.config/opencode/skills" "install"; }
install_openwork_skills() {
  resolve_source_dir
  node - "$SOURCE_DIR/skills" "$HOME/.claude/skills" "$MANIFEST_FILE" "$VERBOSE" <<'JS'
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const [, , srcRoot, dstRoot, manifestPath, verbose] = process.argv;
const detail = (line) => { if (verbose === 'true') console.log(line); };
const markerName = '.shipframe-openwork.json';
fs.mkdirSync(dstRoot, { recursive: true });
let manifest = { installs: [] };
try { manifest = JSON.parse(fs.readFileSync(manifestPath, 'utf8')); } catch {}

function hashTree(root) {
  const hash = crypto.createHash('sha256');
  function visit(dir, rel = '') {
    for (const item of fs.readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
      if (!rel && item.name === markerName) continue;
      const abs = path.join(dir, item.name);
      const childRel = path.join(rel, item.name);
      const stat = fs.lstatSync(abs);
      hash.update(`${childRel}\0${stat.mode}\0`);
      if (stat.isDirectory()) visit(abs, childRel);
      else if (stat.isSymbolicLink()) hash.update(`link:${fs.readlinkSync(abs)}\0`);
      else if (stat.isFile()) hash.update(fs.readFileSync(abs));
    }
  }
  visit(root);
  return hash.digest('hex');
}

function manifestOwnsLink(target, linkTarget, name) {
  return (manifest.installs || []).some((install) =>
    ['openwork', 'claude'].includes(install.target) &&
    Array.isArray(install.artifacts) && install.artifacts.some((artifact) =>
      artifact.path === target && artifact.type === 'symlink' && artifact.linkTarget === linkTarget &&
      (manifest.sourceDir && path.resolve(linkTarget) === path.resolve(manifest.sourceDir, 'skills', name))
    )
  );
}

function claudeOwnsLink(target, linkTarget) {
  return (manifest.installs || []).some((install) =>
    install.target === 'claude' && Array.isArray(install.artifacts) && install.artifacts.some((artifact) =>
      artifact.path === target && artifact.type === 'symlink' && artifact.linkTarget === linkTarget
    )
  );
}

function writeCopy(src, dst, previousLink, restorePreviousLink = false) {
  const temp = fs.mkdtempSync(path.join(dstRoot, `.shipframe-openwork-${path.basename(dst)}-`));
  fs.cpSync(src, temp, { recursive: true });
  const contentHash = hashTree(temp);
  fs.writeFileSync(path.join(temp, markerName), JSON.stringify({ schema: 1, contentHash, previousLink, restorePreviousLink }, null, 2) + '\n');
  fs.renameSync(temp, dst);
}

let copied = 0, current = 0, skipped = 0, updated = 0;
for (const entry of fs.readdirSync(srcRoot, { withFileTypes: true }).filter((item) => item.isDirectory()).sort((a, b) => a.name.localeCompare(b.name))) {
  const name = entry.name;
  const src = path.join(srcRoot, name);
  if (!fs.existsSync(path.join(src, 'SKILL.md'))) continue;
  const dst = path.join(dstRoot, name);
  let stat = null;
  try { stat = fs.lstatSync(dst); } catch (error) { if (error.code !== 'ENOENT') throw error; }
  let previousLink = null;
  if (stat?.isSymbolicLink()) {
    const linkTarget = fs.readlinkSync(dst);
    if (!manifestOwnsLink(dst, linkTarget, name) && path.resolve(linkTarget) !== path.resolve(src)) {
      console.log(`  skip ${name} (unmanaged symlink)`); skipped++; continue;
    }
    previousLink = linkTarget;
    const restorePreviousLink = claudeOwnsLink(dst, linkTarget) || path.resolve(linkTarget) === path.resolve(src);
    fs.unlinkSync(dst);
    writeCopy(src, dst, previousLink, restorePreviousLink);
    detail(`  copy ${name} (replaced ShipFrame skill link)`); copied++; continue;
  }
  if (stat) {
    if (!stat.isDirectory()) { console.log(`  skip ${name} (unmanaged path exists)`); skipped++; continue; }
    const marker = path.join(dst, markerName);
    if (!fs.existsSync(marker)) { console.log(`  skip ${name} (unmanaged skill directory)`); skipped++; continue; }
    let metadata;
    try { metadata = JSON.parse(fs.readFileSync(marker, 'utf8')); } catch { console.log(`  skip ${name} (invalid ShipFrame marker)`); skipped++; continue; }
    if (metadata.schema !== 1 || hashTree(dst) !== metadata.contentHash) {
      console.log(`  skip ${name} (local copy changed; preserving it)`); skipped++; continue;
    }
    const srcHash = hashTree(src);
    if (srcHash === metadata.contentHash) { detail(`  ok ${name}`); current++; continue; }
    previousLink = metadata.previousLink || null;
    const restorePreviousLink = metadata.restorePreviousLink === true;
    fs.rmSync(dst, { recursive: true, force: true });
    writeCopy(src, dst, previousLink, restorePreviousLink);
    detail(`  update ${name}`); updated++; continue;
  }
  writeCopy(src, dst, null, false);
  detail(`  copy ${name}`); copied++;
}
console.log(`  OpenWork skills: ${copied} copied, ${updated} updated, ${current} current, ${skipped} skipped`);
JS
  echo "OpenWork Library can list the skills individually after refresh."
  write_manifest
  record_artifacts openwork
}
install_opencode_agents() {
  resolve_source_dir; validate_opencode_model
  local agents_src="$SOURCE_DIR/agents" agents_dst="$HOME/.config/opencode/agents"
  [ -d "$agents_src" ] || { echo "Error: no agents/ directory in $SOURCE_DIR" >&2; exit 1; }
  mkdir -p "$agents_dst"
  echo "Converting agents into $agents_dst..."
  node - "$agents_src" "$agents_dst" "$OPENCODE_MODEL" <<'JS'
const fs = require('fs'); const path = require('path');
const [, , srcDir, dstDir, modelOverride] = process.argv;
const PRIMARY_AGENT='orchestrator-agent';
const WRITE_TOOLS=new Set(['Write','Edit','NotebookEdit','MultiEdit']);
const BASH_TOOLS=new Set(['Bash']);
function parseFrontmatter(text){ if(!text.startsWith('---\n')) return {fm:{},body:text}; const end=text.indexOf('\n---',4); if(end===-1) return {fm:{},body:text}; return {fm:parseYamlSubset(text.slice(4,end)), body:text.slice(end+4).replace(/^\n/,'')}; }
function parseYamlSubset(raw){ const lines=raw.split('\n'), out={}; let i=0; while(i<lines.length){ const line=lines[i]; if(!line.trim()||line.trim().startsWith('#')){i++;continue;} const m=line.match(/^([a-zA-Z_][\w-]*)\s*:\s*(.*)$/); if(!m){i++;continue;} const key=m[1], rest=m[2]; if(rest==='>'||rest==='|'){ const buf=[]; i++; while(i<lines.length&&(lines[i].startsWith('  ')||lines[i]==='')){buf.push(lines[i].replace(/^  /,'')); i++;} out[key]=buf.join(rest==='>'?' ':'\n').trim(); continue;} if(rest===''){ const items=[]; let j=i+1; while(j<lines.length&&/^\s*-\s+/.test(lines[j])){items.push(lines[j].replace(/^\s*-\s+/, '').trim()); j++;} if(items.length){out[key]=items; i=j; continue;} out[key]=''; i++; continue;} out[key]=rest.replace(/^["']|["']$/g,''); i++; } return out; }
function build(name,fm){ const lines=['---','# shipframe-generated: opencode-agent-v1']; const mode=name===PRIMARY_AGENT?'primary':'subagent'; if(fm.description){lines.push(`description: ${JSON.stringify(String(fm.description).replace(/\s+/g,' ').trim())}`);} lines.push(`mode: ${mode}`); if(modelOverride) lines.push(`model: ${modelOverride}`); const tools=Array.isArray(fm.tools)?fm.tools:(typeof fm.tools==='string'?fm.tools.split(',').map(t=>t.trim()).filter(Boolean):[]); const canWrite=tools.some(t=>WRITE_TOOLS.has(t)); const canBash=tools.some(t=>BASH_TOOLS.has(t)); lines.push('permission:'); if(name==='reviewer-agent'){lines.push('  "*": deny'); lines.push('  edit: deny'); lines.push('  bash: deny'); lines.push('  read: allow'); lines.push('  grep: allow'); lines.push('  glob: allow'); lines.push('  skill: allow');}else{lines.push(`  edit: ${canWrite ? 'allow' : 'deny'}`); lines.push(`  bash: ${canBash ? 'allow' : 'deny'}`); lines.push(`  webfetch: ask`);} lines.push('---'); return lines.join('\n'); }
const files=fs.readdirSync(srcDir).filter(f=>f.endsWith('.md')).sort(); let converted=0;
for(const file of files){ const text=fs.readFileSync(path.join(srcDir,file),'utf8'); const {fm,body}=parseFrontmatter(text); const name=String(fm.name||path.basename(file,'.md')).trim(); const dst=path.join(dstDir,`${name}.md`); if(fs.existsSync(dst)){ const cur=fs.readFileSync(dst,'utf8'); if(!cur.includes('shipframe-generated: opencode-agent-v1')){ console.log(`  skip ${name} (unmanaged file exists)`); continue; } } fs.writeFileSync(dst, `${build(name,fm)}\n\n${body}`); console.log(`  convert ${name} (${name===PRIMARY_AGENT?'primary':'subagent'})`); converted++; }
console.log(`  Converted : ${converted}`);
JS
}
install_opencode_router() {
  resolve_source_dir
  local plugins_dir="$HOME/.config/opencode/plugins" target="$HOME/.config/opencode/plugins/shipframe-prompt-router" desired="$SOURCE_DIR/opencode"
  mkdir -p "$plugins_dir"
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$desired" ]; then echo "  ok ShipFrame prompt-router plugin"; return 0; fi
  if is_shipframe_copy "$target"; then rm -rf "$target"
  elif [ -e "$target" ] && [ ! -L "$target" ]; then echo "  skip prompt-router plugin (unmanaged path exists: $target)"; return 0; fi
  [ ! -L "$target" ] || rm "$target"
  link_dir "$desired" "$target"
  if [ "$LINKED_AS" = copy ]; then echo "  copied ShipFrame prompt-router plugin: $target"; else echo "  linked ShipFrame prompt-router plugin: $target"; fi
}
install_opencode() {
  install_opencode_skills; echo ""; install_opencode_agents; install_opencode_router; echo ""
  echo "OpenCode install complete."
  echo "  Skills : $HOME/.config/opencode/skills   (symlinks — auto-update via git pull)"
  echo "  Agents : $HOME/.config/opencode/agents   (converted copies — re-run install to update)"
  echo "  Router : $HOME/.config/opencode/plugins/shipframe-prompt-router (OpenCode v2 auto-discovers local plugins; doctor checks installed and disabled states)"
  echo "  Model  : ${OPENCODE_MODEL:-inherits OpenCode global/default model}"
  echo "  Source : $SOURCE_DIR"
  write_manifest
  local artifacts=() artifact
  while IFS= read -r artifact; do artifacts+=("$artifact"); done < <(collect_skill_artifacts "$HOME/.config/opencode/skills"; find "$HOME/.config/opencode/agents" -maxdepth 1 -name '*.md' -print | sort; { [ -L "$HOME/.config/opencode/plugins/shipframe-prompt-router" ] || is_shipframe_copy "$HOME/.config/opencode/plugins/shipframe-prompt-router"; } && printf '%s\n' "$HOME/.config/opencode/plugins/shipframe-prompt-router")
  record_artifacts opencode "${artifacts[@]}"
  return 0
}

install_codex_skills() {
  link_skills "$HOME/.agents/skills" "install"
  echo ""
  link_skills "$HOME/.codex/skills" "install"
}
# inject_managed_block <source.md> <destination AGENTS.md> <repair-hint>
inject_managed_block() {
  node - "$1" "$2" "$3" <<'JS'
const fs=require('fs'); const [,,src,dst,hint]=process.argv;
const BEGIN='<!-- BEGIN shipframe (managed by install.sh — do not edit) -->'; const END='<!-- END shipframe -->';
const content=fs.readFileSync(src,'utf8').trim(); const block=`${BEGIN}\n<!-- shipframe-block-version: 1 -->\n${content}\n${END}`;
let existing=fs.existsSync(dst)?fs.readFileSync(dst,'utf8'):'';
const begins=[...existing.matchAll(new RegExp(BEGIN.replace(/[.*+?^${}()|[\]\\]/g,'\\$&'),'g'))].map(m=>m.index);
const ends=[...existing.matchAll(new RegExp(END.replace(/[.*+?^${}()|[\]\\]/g,'\\$&'),'g'))].map(m=>m.index);
if(begins.length>1 || ends.length>1) throw new Error('Duplicate ShipFrame managed markers in '+dst+'. Run '+hint+' or edit manually.');
const b=begins[0]??-1, e=ends[0]??-1;
if(b!==-1 && e!==-1 && e>b){ existing=`${existing.slice(0,b)}${block}${existing.slice(e+END.length)}`; console.log('  replaced managed block'); }
else if(b===-1 && e===-1){ const sep=existing && !existing.endsWith('\n')?'\n\n':(existing?'\n':''); existing=`${existing}${sep}${block}\n`; console.log(existing.trim()===block?'  created AGENTS.md with workflow':'  appended workflow block'); }
else throw new Error('Partial ShipFrame managed block in '+dst+'. Run '+hint+' or edit manually.');
fs.writeFileSync(dst, existing);
JS
}
# remove_managed_block <AGENTS.md> <label>
remove_managed_block() {
  local agents_file="$1" label="$2"; [ -f "$agents_file" ] || return 0
  if [ "$YES" = true ]; then
    node - "$agents_file" "$label" <<'JS'
const fs=require('fs'); const [,,file,label]=process.argv; let s=fs.readFileSync(file,'utf8');
const BEGIN='<!-- BEGIN shipframe (managed by install.sh — do not edit) -->'; const END='<!-- END shipframe -->'; const b=s.indexOf(BEGIN), e=s.indexOf(END);
if(b!==-1&&e!==-1&&e>b){ s=(s.slice(0,b)+s.slice(e+END.length)).replace(/\n{3,}/g,'\n\n'); fs.writeFileSync(file,s.trim()?s.replace(/[ \t]+\n/g,'\n'):''); console.log('  removed '+label+' managed block'); }
JS
  else echo "  dry-run: would remove ShipFrame block from $agents_file"; fi
}
install_codex_workflow() {
  resolve_source_dir
  local workflow_src="$SOURCE_DIR/codex/dev-workflow.md" codex_home agents_file
  codex_home="$HOME/.codex"
  agents_file="$codex_home/AGENTS.md"
  [ -f "$workflow_src" ] || { echo "Error: no codex/dev-workflow.md in $SOURCE_DIR" >&2; exit 1; }
  mkdir -p "$codex_home"
  echo "Injecting workflow into $agents_file..."
  inject_managed_block "$workflow_src" "$agents_file" "--repair --codex --yes"
}
install_codex_agents() {
  resolve_source_dir
  local src="$SOURCE_DIR/codex/agents" dst="$HOME/.codex/agents" file target
  [ -d "$src" ] || { echo "Error: no codex/agents directory in $SOURCE_DIR" >&2; exit 1; }
  mkdir -p "$dst"
  for file in "$src"/*.toml; do
    [ -f "$file" ] || continue
    target="$dst/$(basename "$file")"
    if [ -L "$target" ]; then
      echo "  skip $(basename "$file") (symlink exists; preserving user path)"; continue
    fi
    if [ -e "$target" ] && ! grep -q 'shipframe-managed: codex-agent-v1' "$target"; then
      echo "  skip $(basename "$file") (unmanaged profile exists)"; continue
    fi
    cp "$file" "$target"
    echo "  installed native Codex role: $target"
  done
}
install_codex() {
  install_codex_skills; echo ""; install_codex_workflow
  [ "$CODEX_AGENTS" = true ] && install_codex_agents
  echo ""
  echo "Codex CLI install complete."
  echo "  Skills   : $HOME/.agents/skills   (Codex recommended layout)"
  echo "  Legacy   : $HOME/.codex/skills    (compatibility symlinks)"
  echo "  Workflow : $HOME/.codex/AGENTS.md (managed block — re-run install to update)"
  echo "  Model    : unchanged (Codex config.toml is user-owned)"
  echo "  Source   : $SOURCE_DIR"
  write_manifest
  local artifacts=() artifact
  while IFS= read -r artifact; do artifacts+=("$artifact"); done < <(collect_skill_artifacts "$HOME/.agents/skills"; collect_skill_artifacts "$HOME/.codex/skills"; printf '%s\n' "$HOME/.codex/AGENTS.md")
  if [ "$CODEX_AGENTS" = true ]; then
    for artifact in "$HOME"/.codex/agents/*.toml; do
      [ -f "$artifact" ] && [ ! -L "$artifact" ] && grep -q 'shipframe-managed: codex-agent-v1' "$artifact" && artifacts+=("$artifact")
    done
  fi
  record_artifacts codex "${artifacts[@]}"
  return 0
}

install_agents() {
  resolve_source_dir
  local workflow_src="$SOURCE_DIR/agents-md/shipframe-workflow.md" agents_file
  [ -f "$workflow_src" ] || { echo "Error: no agents-md/shipframe-workflow.md in $SOURCE_DIR" >&2; exit 1; }
  [ -d "$PROJECT_DIR" ] || { echo "Error: --project-dir does not exist: $PROJECT_DIR" >&2; exit 1; }
  agents_file="$PROJECT_DIR/AGENTS.md"
  link_skills "$HOME/.agents/skills" "install"
  echo ""
  echo "Injecting workflow into $agents_file..."
  inject_managed_block "$workflow_src" "$agents_file" "--repair --agents --yes"
  echo ""
  echo "AGENTS.md-compatible install complete."
  echo "  Skills   : $HOME/.agents/skills   (Agent Skills layout)"
  echo "  Workflow : $agents_file (managed block — re-run install to update)"
  echo "  Hosts    : Cursor, Gemini CLI, GitHub Copilot, Windsurf, Cline, Amp, Goose, Zed, ..."
  echo "  Note     : some hosts need AGENTS.md enabled in their settings; see docs/agents.md."
  write_manifest
  local artifacts=() artifact
  while IFS= read -r artifact; do artifacts+=("$artifact"); done < <(collect_skill_artifacts "$HOME/.agents/skills"; printf '%s\n' "$agents_file")
  record_artifacts agents "${artifacts[@]}"
  return 0
}

manifest_targets() {
  [ -f "$MANIFEST_FILE" ] || return 0
  node - "$MANIFEST_FILE" <<'JS' 2>/dev/null || true
const fs=require('fs'); const m=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const seen=new Set(); for (const i of m.installs||[]) if (i.target && !seen.has(i.target)) { seen.add(i.target); console.log(i.target); }
JS
}

# AGENTS.md of every recorded --agents project that still has the managed block.
manifest_agents_files() {
  node - "$MANIFEST_FILE" <<'JS' 2>/dev/null || true
const fs=require('fs'); const m=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
for (const i of (m.installs||[]).filter(x=>x.target==='agents')) for (const a of i.artifacts||[]) {
  if (!a.path.endsWith('/AGENTS.md')) continue;
  try { if (fs.readFileSync(a.path,'utf8').includes('<!-- BEGIN shipframe')) console.log(a.path); } catch {}
}
JS
}

run_upgrade() {
  local targets=() t
  while IFS= read -r t; do [ -n "$t" ] && targets+=("$t"); done < <(manifest_targets)
  if [ "${#targets[@]}" -eq 0 ]; then
    echo "No recorded ShipFrame installs in $MANIFEST_FILE."
    echo "Install first, for example: shipframe install --claude (or --codex, --opencode, --agents)."
    return 1
  fi
  resolve_source_dir
  echo "Upgrading ShipFrame $(plugin_version) for: ${targets[*]}"
  for t in "${targets[@]}"; do
    echo ""
    TARGET="$t"
    case "$t" in
      claude) if command_exists claude; then install_claude_code; claude plugin update shipframe 2>/dev/null || true; else echo "⚠ Skipping Claude Code: claude CLI not found."; fi ;;
      openwork) install_openwork_skills ;;
      opencode) install_opencode ;;
      codex) install_codex ;;
      agents)
        local recorded projects=()
        while IFS= read -r recorded; do [ -n "$recorded" ] && projects+=("$recorded"); done < <(manifest_agents_files)
        if [ "${#projects[@]}" -eq 0 ]; then
          echo "⚠ No recorded project still has the ShipFrame AGENTS.md block; refreshing shared skills only."
          link_skills "$HOME/.agents/skills" "install"
        else
          for recorded in "${projects[@]}"; do PROJECT_DIR="$(dirname "$recorded")"; install_agents; done
        fi ;;
      *) echo "⚠ Skipping unknown recorded target: $t" ;;
    esac
  done
  echo ""
  echo "ShipFrame upgrade complete."
}

uninstall_symlinked_skills() {
  local dst="$1"
  resolve_source_dir
  [ -d "$dst" ] || return 0
  for skill_dir in "$SOURCE_DIR/skills"/*/; do
    [ -f "$skill_dir/SKILL.md" ] || continue
    local name target desired; name="$(basename "$skill_dir")"; target="$dst/$name"; desired="${skill_dir%/}"
    if [ -L "$target" ] && [ "$(readlink "$target")" = "$desired" ]; then
      if [ "$YES" = true ]; then rm "$target"; echo "  removed $target"; else echo "  dry-run: would remove $target"; fi
    elif is_shipframe_copy "$target" "$desired"; then
      if [ "$YES" = true ]; then rm -rf "$target"; echo "  removed $target (copy)"; else echo "  dry-run: would remove $target (copy)"; fi
    fi
  done
}
uninstall_openwork_skills() {
  resolve_source_dir
  node - "$SOURCE_DIR/skills" "$HOME/.claude/skills" "$YES" <<'JS'
const fs=require('fs'),path=require('path'),crypto=require('crypto');
const [,,srcRoot,dstRoot,yes]=process.argv,markerName='.shipframe-openwork.json';
function hashTree(root){const h=crypto.createHash('sha256');function visit(dir,rel=''){for(const item of fs.readdirSync(dir,{withFileTypes:true}).sort((a,b)=>a.name.localeCompare(b.name))){if(!rel&&item.name===markerName)continue;const abs=path.join(dir,item.name),r=path.join(rel,item.name),st=fs.lstatSync(abs);h.update(`${r}\0${st.mode}\0`);if(st.isDirectory())visit(abs,r);else if(st.isSymbolicLink())h.update(`link:${fs.readlinkSync(abs)}\0`);else if(st.isFile())h.update(fs.readFileSync(abs));}}visit(root);return h.digest('hex');}
if(!fs.existsSync(dstRoot))process.exit(0);let removed=0,skipped=0;
for(const d of fs.readdirSync(srcRoot,{withFileTypes:true}).filter(x=>x.isDirectory())){
 if(!fs.existsSync(path.join(dstRoot,d.name,'SKILL.md')))continue;
 const target=path.join(dstRoot,d.name),marker=path.join(target,markerName);if(!fs.existsSync(marker))continue;
 let meta;try{meta=JSON.parse(fs.readFileSync(marker,'utf8'));}catch{console.log(`  preserve ${d.name} (invalid OpenWork marker)`);skipped++;continue;}
 if(meta.schema!==1||hashTree(target)!==meta.contentHash){console.log(`  preserve ${d.name} (local copy changed)`);skipped++;continue;}
 const previousLink=meta.previousLink||null;
 if(yes==='true'){fs.rmSync(target,{recursive:true,force:true});if(previousLink&&meta.restorePreviousLink===true)fs.symlinkSync(previousLink,target);console.log(`  removed ${d.name}${previousLink&&meta.restorePreviousLink===true?' and restored prior Claude/source link':''}`);}else console.log(`  dry-run: would remove ${target}`);
 removed++;
}
console.log(`  OpenWork copies: ${removed} eligible, ${skipped} preserved`);
JS
}
remove_codex_block() { remove_managed_block "$HOME/.codex/AGENTS.md" "Codex"; }
remove_codex_agents() {
  local file
  for file in "$HOME"/.codex/agents/*.toml; do
    [ -f "$file" ] && [ ! -L "$file" ] || continue
    if grep -q 'shipframe-managed: codex-agent-v1' "$file"; then
      if [ "$YES" = true ]; then rm "$file"; echo "  removed $file"; else echo "  dry-run: would remove $file"; fi
    fi
  done
}

remove_opencode_agents() {
  local dir="$HOME/.config/opencode/agents"; [ -d "$dir" ] || return 0
  for f in "$dir"/*.md; do [ -f "$f" ] || continue; if grep -q 'shipframe-generated: opencode-agent-v1' "$f"; then if [ "$YES" = true ]; then rm "$f"; echo "  removed $f"; else echo "  dry-run: would remove $f"; fi; fi; done
}
remove_opencode_router() {
  local target="$HOME/.config/opencode/plugins/shipframe-prompt-router"
  resolve_source_dir
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$SOURCE_DIR/opencode" ]; then
    if [ "$YES" = true ]; then rm "$target"; echo "  removed $target"; else echo "  dry-run: would remove $target"; fi
  elif is_shipframe_copy "$target" "$SOURCE_DIR/opencode"; then
    if [ "$YES" = true ]; then rm -rf "$target"; echo "  removed $target (copy)"; else echo "  dry-run: would remove $target (copy)"; fi
  fi
}
run_uninstall() {
  local agents_left=""
  if [ -f "$PROJECT_DIR/.github/workflows/shipframe-review.yml" ] || [ -f "$PROJECT_DIR/.gitlab/ci/shipframe-review.yml" ] || [ -f "$PROJECT_DIR/scripts/sf_pr_review.py" ]; then
    if [ "$YES" = true ]; then
      echo "Removing AI PR/MR reviewer artifacts from $PROJECT_DIR..."
      resolve_source_dir
      local gitlab_removed=true
      if command_exists python3; then
        if python3 "$SOURCE_DIR/scripts/manage-gitlab-ci-include.py" --remove "$PROJECT_DIR/.gitlab-ci.yml"; then
          rm -f "$PROJECT_DIR/.gitlab/ci/shipframe-review.yml"
        else
          echo "Warning: could not safely remove the managed GitLab CI entry; leaving GitLab reviewer files in place." >&2
          gitlab_removed=false
        fi
      elif [ -f "$PROJECT_DIR/.gitlab/ci/shipframe-review.yml" ] || grep -q 'shipframe-pr-review-managed-include\|shipframe-pr-review-managed-job' "$PROJECT_DIR/.gitlab-ci.yml" 2>/dev/null; then
        echo "Warning: Python 3 is unavailable; leaving GitLab reviewer config/files in place to avoid a broken .gitlab-ci.yml." >&2
        gitlab_removed=false
      fi
      rm -f "$PROJECT_DIR/.github/workflows/shipframe-review.yml"
      if [ "$gitlab_removed" = true ]; then rm -f "$PROJECT_DIR/scripts/sf_pr_review.py"; fi
      rmdir "$PROJECT_DIR/.github/workflows" 2>/dev/null || true
      if [ "$gitlab_removed" = true ]; then rmdir "$PROJECT_DIR/.gitlab/ci" "$PROJECT_DIR/scripts" 2>/dev/null || true; fi
    else
      echo "dry-run: would remove AI PR/MR reviewer files and the marked GitLab CI include from $PROJECT_DIR"
    fi
  fi
  case "$TARGET" in
    claude|all)
      echo "Removing Claude Code / OpenWork skills..."; uninstall_openwork_skills
      echo "Removing Claude legacy hooks and plugin..."; remove_legacy_claude_hooks
      if command_exists claude; then if [ "$YES" = true ]; then claude plugin uninstall shipframe || true; else echo "  dry-run: would run claude plugin uninstall shipframe"; fi; fi ;;
  esac
  case "$TARGET" in openwork) echo "Removing OpenWork shared skills..."; uninstall_openwork_skills ;; esac
  case "$TARGET" in opencode|all) echo "Removing OpenCode artifacts..."; uninstall_symlinked_skills "$HOME/.config/opencode/skills"; remove_opencode_agents; remove_opencode_router ;; esac
  case "$TARGET" in codex|all) echo "Removing Codex artifacts..."
    if [ -n "$(manifest_agents_files)" ]; then echo "  keep $HOME/.agents/skills links (still used by --agents projects)"; else uninstall_symlinked_skills "$HOME/.agents/skills"; fi
    uninstall_symlinked_skills "$HOME/.codex/skills"; remove_codex_block; remove_codex_agents ;; esac
  case "$TARGET" in agents)
    echo "Removing AGENTS.md-compatible artifacts..."
    remove_managed_block "$PROJECT_DIR/AGENTS.md" "AGENTS.md"
    agents_left="$(manifest_agents_files)"
    if grep -qx codex <<<"$(manifest_targets)"; then echo "  keep $HOME/.agents/skills links (still used by the Codex install)"
    elif [ "$YES" = true ] && [ -n "$agents_left" ]; then echo "  keep $HOME/.agents/skills links (still used by other --agents projects)"
    else uninstall_symlinked_skills "$HOME/.agents/skills"; fi ;;
  esac
  if [ "$YES" = true ]; then
    case "$TARGET" in
      all) forget_targets claude openwork opencode codex ;;
      claude) forget_targets claude openwork ;;
      agents) [ -n "$agents_left" ] || forget_targets agents ;;
      *) forget_targets "$TARGET" ;;
    esac
  fi
  if [ "$PURGE" = true ]; then
    if [ "$YES" = true ]; then rm -rf "$PLUGIN_CACHE" "$STATE_DIR"; echo "Purged $PLUGIN_CACHE and $STATE_DIR"; else echo "dry-run: would purge $PLUGIN_CACHE and $STATE_DIR"; fi
  fi
}
run_repair() {
  local codex_agents_present=false profile
  for profile in "$HOME"/.codex/agents/*.toml; do
    [ -f "$profile" ] && grep -q 'shipframe-managed: codex-agent-v1' "$profile" && { codex_agents_present=true; break; }
  done
  if [ "$YES" != true ]; then
    echo "Dry-run: no files changed. Pass --yes to apply repair."
    case "$TARGET" in
      claude|all) echo "  would repair Claude Code settings and shared skills" ;;
    esac
    case "$TARGET" in openwork|all) echo "  would repair OpenWork shared skills" ;; esac
    case "$TARGET" in agents) echo "  would repair ~/.agents/skills links and the AGENTS.md block in $PROJECT_DIR" ;; esac
    case "$TARGET" in
      opencode|all) echo "  would repair OpenCode skills, agents, and router" ;;
    esac
    case "$TARGET" in
      codex|all) echo "  would repair Codex skills and workflow"; { [ "$CODEX_AGENTS" = true ] || [ "$codex_agents_present" = true ]; } && echo "  would install/update opt-in Codex native roles" ;;
    esac
    return 0
  fi
  case "$TARGET" in claude|all) echo "Repairing Claude Code settings and shared skills..."; install_openwork_skills; remove_legacy_claude_hooks ;; esac
  case "$TARGET" in openwork) echo "Repairing OpenWork shared skills..."; install_openwork_skills ;; esac
  case "$TARGET" in opencode|all) echo "Repairing OpenCode skills/agents..."; link_skills "$HOME/.config/opencode/skills" repair; install_opencode_agents; install_opencode_router ;; esac
  case "$TARGET" in agents) echo "Repairing AGENTS.md-compatible install..."; link_skills "$HOME/.agents/skills" repair; inject_managed_block "$SOURCE_DIR/agents-md/shipframe-workflow.md" "$PROJECT_DIR/AGENTS.md" "--repair --agents --yes" ;; esac
  case "$TARGET" in codex|all)
    echo "Repairing Codex skills/workflow..."; link_skills "$HOME/.agents/skills" repair; link_skills "$HOME/.codex/skills" repair; install_codex_workflow
    if [ "$CODEX_AGENTS" = true ]; then install_codex_agents
    else for profile in "$HOME"/.codex/agents/*.toml; do [ -f "$profile" ] && grep -q 'shipframe-managed: codex-agent-v1' "$profile" && { install_codex_agents; break; }; done; fi
    ;;
  esac
  [ "$YES" = true ] && write_manifest || true
}
install_pr_review() {
  local provider="$PR_REVIEW"
  local platform="${PR_REVIEW_PLATFORM:-}" model="${PR_REVIEW_MODEL:-}"
  if [ "$DRY_RUN" = true ]; then
    echo "dry-run: would ${provider:-prompt for} AI PR/MR reviewer install into $PROJECT_DIR (use --pr-review with a real run)"
    return 0
  fi
  if [ -z "$provider" ]; then
    if [ -t 0 ] && [ -t 1 ]; then
      local suggestion choice=""
      if [ -z "$platform" ]; then
        if ! platform="$("$SOURCE_DIR/scripts/detect-pr-review-platform.sh" "$PROJECT_DIR" 2>/dev/null)"; then
          echo "AI PR/MR reviewer: skipped; no supported GitHub/GitLab origin was detected in $PROJECT_DIR."
          return 0
        fi
      fi
      case "$TARGET" in
        claude) suggestion="claude" ;;
        codex) suggestion="openai" ;;
        opencode) suggestion="custom" ;;
        *) suggestion="nan-builders" ;;
      esac
      echo ""
      printf "Install the AI PR/MR reviewer for %s in %s? Choose provider [nan-builders/claude/openai/custom/off] (suggested for your agent: %s) or Enter to skip: " "$platform" "$PROJECT_DIR" "$suggestion"
      read -r choice || true
      case "$choice" in
        "") echo "AI PR/MR reviewer: skipped. Enable later with: ./install.sh --pr-review <provider>" ; return 0 ;;
        nan-builders|claude|openai|custom|off) provider="$choice" ;;
        *) echo "Invalid provider: $choice (use nan-builders, claude, openai, custom or off)" >&2 ; exit 2 ;;
      esac
      if [ "$provider" != "custom" ] && [ "$provider" != "off" ] && [ -z "$model" ]; then
        local suggested_model
        suggested_model="$("$SOURCE_DIR/scripts/install-pr-review.sh" "$provider" "$PROJECT_DIR" --default-model)"
        printf "Model ID [default: %s] (Enter to keep default, or type another model): " "$suggested_model"
        read -r model || true
      fi
    else
      echo "AI PR/MR reviewer: not requested. Enable with --pr-review <nan-builders|claude|openai|custom|off>."
      return 0
    fi
  fi
  if [ "$provider" != "off" ] && [ -z "$platform" ]; then
    if ! platform="$("$SOURCE_DIR/scripts/detect-pr-review-platform.sh" "$PROJECT_DIR")"; then
      echo "AI PR/MR reviewer: skipped because the repository host could not be detected; use --pr-review-platform github|gitlab to override."
      return 0
    fi
  fi
  echo ""
  echo "AI PR/MR reviewer ($platform / $provider):"
  local args=("$provider" "$PROJECT_DIR")
  [ -z "$platform" ] || args+=(--platform "$platform")
  [ -z "$model" ] || args+=(--model "$model")
  "$SOURCE_DIR/scripts/install-pr-review.sh" "${args[@]}"
}

check_engram_memory() {
  [ "$ACTION" = "doctor" ] || [ "$ACTION" = "uninstall" ] || echo ""
  [ "$ACTION" = "doctor" ] || [ "$ACTION" = "uninstall" ] || echo "Optional persistent memory:"
  if [ "$ACTION" = "doctor" ] || [ "$ACTION" = "uninstall" ]; then return 0; fi
  if command_exists engram; then
    local engram_bin engram_version; engram_bin="$(command -v engram)"; engram_version="$(engram --version 2>/dev/null || engram version 2>/dev/null || true)"
    echo "  Engram : detected at $engram_bin"; [ -n "$engram_version" ] && echo "  Version: $engram_version"; echo "  Status : persistent memory is available if configured for your agent."
  else
    echo "  Engram : not detected"; echo "  Install: brew install gentleman-programming/tap/engram"
  fi
  echo "  Setup  : run the matching optional command when you want memory enabled:"
  case "$TARGET" in
    claude) echo "           claude plugin marketplace add Gentleman-Programming/engram && claude plugin install engram" ;;
    opencode) echo "           engram setup opencode" ;;
    codex) echo "           engram setup codex" ;;
    all) echo "           claude plugin marketplace add Gentleman-Programming/engram && claude plugin install engram"; echo "           engram setup opencode"; echo "           engram setup codex" ;;
  esac
}

check_project_memory_suggestion() {
  echo ""
  echo "Optional Git-backed project memory:"
  echo "  ShipFrame can create a small, team-shareable Markdown memory when you explicitly opt in."
  echo "  Nothing is created or published by installation; Engram remains separate and optional."
  case "$TARGET" in
    claude) echo "  Start later: /shipframe:project-memory-init" ;;
    codex) echo "  Start later: \$project-memory-init" ;;
    opencode) echo "  Start later: invoke the project-memory-init skill" ;;
    openwork) echo "  Start later: choose project-memory-init from the OpenWork Library" ;;
    all) echo "  Claude Code: /shipframe:project-memory-init"; echo "  Codex: \$project-memory-init"; echo "  OpenCode: invoke the project-memory-init skill"; echo "  OpenWork: choose project-memory-init from the Library" ;;
  esac
}

case "$ACTION" in
  init)
    resolve_source_dir >&2
    init_args=(--project-dir "$PROJECT_DIR")
    [ "$DRY_RUN" = false ] || init_args+=(--dry-run)
    exec node "$SOURCE_DIR/lib/project-init.cjs" "${init_args[@]}" ;;
  version) echo "shipframe $(plugin_version)"; exit 0 ;;
  upgrade) run_upgrade; exit $? ;;
  doctor) run_doctor; exit $? ;;
  repair) run_repair; exit $? ;;
  uninstall) run_uninstall; exit $? ;;
  install)
    case "$TARGET" in
      openwork) install_openwork_skills ;;
      agents) install_agents ;;
      claude|opencode|codex)
        case "$TARGET" in claude) needed=claude;; opencode) needed=opencode;; codex) needed=codex;; esac
        if ! command_exists "$needed"; then echo "Error: $needed CLI is required for --$TARGET. Install it or choose an available target." >&2; exit 1; fi
        case "$TARGET" in claude) install_claude_code;; opencode) install_opencode;; codex) install_codex;; esac ;;
      all)
        install_openwork_skills
        missing=0
        if command_exists claude; then install_claude_code; else echo "⚠ Skipping Claude Code: claude CLI not found."; missing=$((missing+1)); fi
        if command_exists opencode; then echo ""; install_opencode; else echo "⚠ Skipping OpenCode: opencode CLI not found."; missing=$((missing+1)); fi
        if command_exists codex; then echo ""; install_codex; else echo "⚠ Skipping Codex: codex CLI not found."; missing=$((missing+1)); fi
        if [ "$missing" -gt 0 ]; then echo "Partial install: $missing requested target(s) were unavailable; install their CLI and rerun." >&2; exit 1; fi ;;
      *) echo "Missing target. Use --claude, --openwork, --opencode, --codex, --agents, or --all." >&2; exit 2 ;;
    esac
    install_pr_review
    check_engram_memory
    check_project_memory_suggestion
    check_context_mcp install
    maybe_ask_for_star
    ;;
  *) echo "Invalid action: $ACTION" >&2; exit 2 ;;
esac
