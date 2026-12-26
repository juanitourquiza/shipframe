#!/usr/bin/env bash
# Runs the Hermes catalog bump against a fake gh that records every write.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir "$TMP/bin"
cat > "$TMP/bin/gh" <<'SH'
#!/usr/bin/env bash
echo "$*" >> "$LOG"
case "$*" in
  "api user "*) echo me ;;
  *"/commits/v9.9.9 "*) echo newsha ;;
  "repo fork "*) ;;
  *"hermes-agent/git/ref/heads/main"*) case "$*" in *NousResearch*) echo upstreambase ;; *) echo forkbase ;; esac ;;
  *"/contents/"*) printf 'name: shipframe\nsha: oldsha\nversion: "1.0.0"\n' | base64 ;;
  *"/git/commits/"*) echo "tree-of-${2##*/}" ;;
  *"/git/trees "*) cat > "$LOG.tree"; echo newtree ;;
  *"/git/commits "*) case "$*" in *upstreambase*) echo commit-on-upstream ;; *) echo commit-on-fork ;; esac ;;
  *"/git/refs"*) case "$*" in *commit-on-upstream*) [ -z "${REFUSE_UPSTREAM:-}" ] ;; esac ;;
  "pr list "*) case "$*" in *"--head"*) echo "${OPEN_PR:-}" ;; *) echo 7 ;; esac ;;
  "pr create "*) echo https://example.test/pull/8 ;;
  "pr close "*) ;;
  *) echo "unexpected gh call: $*" >&2; exit 1 ;;
esac
SH
chmod +x "$TMP/bin/gh"
bump() { # <log name> [VAR=value ...]
  export LOG="$TMP/$1"; shift
  env "$@" PATH="$TMP/bin:$PATH" GITHUB_REPOSITORY=me/shipframe "$ROOT/.github/scripts/bump-hermes-catalog.sh"
}

# The commit sits on upstream main and changes only sha and version.
bump ok GH_TOKEN=x TAG=v9.9.9 >/dev/null
grep -Fq 'parents[]=upstreambase' "$TMP/ok"
if grep -Fq 'forkbase' "$TMP/ok"; then echo "must not build on the fork's main" >&2; exit 1; fi
[ "$(jq -r .base_tree "$TMP/ok.tree")" = tree-of-upstreambase ]
[ "$(jq -r '.tree[0].path' "$TMP/ok.tree")" = plugin-catalog/shipframe.yaml ]
[ "$(jq -j '.tree[0].content' "$TMP/ok.tree")" = "$(printf 'name: shipframe\nsha: newsha\nversion: "9.9.9"')" ]
grep -Fq 'pr create -R NousResearch/hermes-agent --base main --head me:catalog/shipframe-9-9-9' "$TMP/ok"
grep -Fq 'pr close 7 ' "$TMP/ok"

# A token that may not push upstream commits still gets a PR, with a warning.
bump refused GH_TOKEN=x TAG=v9.9.9 REFUSE_UPSTREAM=1 > "$TMP/refused.out"
grep -Fq '::warning::' "$TMP/refused.out"
grep -Fq 'sha=commit-on-fork' "$TMP/refused"
grep -Fq 'pr create ' "$TMP/refused"

# Nothing is written for a missing token, a pre-release, or an open PR.
expect_no_write() {
  : > "$TMP/skip"
  bump skip "$@" >/dev/null
  if grep -Eq 'pr create|-X (POST|PATCH)' "$TMP/skip"; then echo "unexpected write with: $*" >&2; exit 1; fi
}
expect_no_write GH_TOKEN= TAG=v9.9.9
expect_no_write GH_TOKEN=x TAG=v9.9.9-rc.1
expect_no_write GH_TOKEN=x TAG=v9.9.9 OPEN_PR=https://example.test/pull/5

echo "Hermes catalog bump ok"
