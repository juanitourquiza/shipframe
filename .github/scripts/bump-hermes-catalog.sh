#!/usr/bin/env bash
# Open a sha-bump PR for ShipFrame on the Hermes plugin catalog (release.yml).
# Needs GH_TOKEN, TAG (vX.Y.Z) and GITHUB_REPOSITORY.
set -euo pipefail

if [ -z "$GH_TOKEN" ]; then
  echo "::notice::HERMES_CATALOG_TOKEN is not set; the post-release issue lists the Hermes catalog bump."
  exit 0
fi
if [[ ! "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "::notice::${TAG} is not a stable vX.Y.Z tag; the Hermes catalog only tracks stable releases."
  exit 0
fi
version="${TAG#v}"
sha="$(gh api "repos/${GITHUB_REPOSITORY}/commits/${TAG}" --jq .sha)"
login="$(gh api user --jq .login)"
fork="${login}/hermes-agent"
gh repo fork NousResearch/hermes-agent --clone=false >/dev/null 2>&1 || true
branch="catalog/shipframe-${version//./-}"
file=plugin-catalog/shipframe.yaml
upstream="$(gh api repos/NousResearch/hermes-agent/git/ref/heads/main --jq .object.sha)"
current="$(gh api "repos/NousResearch/hermes-agent/contents/${file}?ref=${upstream}" --jq .content | base64 -d)"
if ! grep -q '^sha: ' <<<"$current" || ! grep -q '^version: ' <<<"$current"; then
  echo "::error::${file} has no top-level sha/version lines; update the bump job."
  exit 1
fi
updated="$(sed -E "s/^sha: .*/sha: ${sha}/; s/^version: .*/version: \"${version}\"/" <<<"$current")"
if [ "$updated" = "$current" ]; then
  echo "::notice::The Hermes catalog already pins ${TAG}; nothing to bump."
  exit 0
fi
existing="$(gh pr list -R NousResearch/hermes-agent --state open --head "$branch" --json url --jq '.[0].url // empty')"
if [ -n "$existing" ]; then
  echo "::notice::Hermes catalog PR already open: ${existing}"
  exit 0
fi
# publish_branch <base commit>: put one commit with the bump on top of it and
# point the fork's branch there. Fork and upstream share objects, so the REST
# API can build on an upstream commit without cloning or syncing the fork.
publish_branch() {
  local base="$1" base_tree tree commit
  base_tree="$(gh api "repos/${fork}/git/commits/${base}" --jq .tree.sha)" || return 1
  tree="$(jq -n --arg base "$base_tree" --arg path "$file" --arg content "$updated"$'\n' \
    '{base_tree: $base, tree: [{path: $path, mode: "100644", type: "blob", content: $content}]}' |
    gh api -X POST "repos/${fork}/git/trees" --input - --jq .sha)" || return 1
  commit="$(gh api -X POST "repos/${fork}/git/commits" -f "message=plugin-catalog: shipframe ${version}" \
    -f "tree=${tree}" -f "parents[]=${base}" --jq .sha)" || return 1
  gh api -X POST "repos/${fork}/git/refs" -f "ref=refs/heads/${branch}" -f "sha=${commit}" >/dev/null 2>&1 ||
    gh api -X PATCH "repos/${fork}/git/refs/heads/${branch}" -f "sha=${commit}" -F force=true >/dev/null
}
# Start from upstream main: a branch cut from a stale fork conflicts as soon as
# the entry has changed upstream. GitHub may require the token's `workflow`
# scope for this, because upstream commits touch .github/workflows.
if ! publish_branch "$upstream"; then
  echo "::warning::Could not branch from upstream main (does HERMES_CATALOG_TOKEN have the workflow scope?). Using the fork's main instead; the PR may show conflicts."
  publish_branch "$(gh api "repos/${fork}/git/ref/heads/main" --jq .object.sha)"
fi
notes_url="https://github.com/${GITHUB_REPOSITORY}/releases/tag/${TAG}"
body="Sha-bump the existing \`shipframe\` catalog entry to the ${TAG} release.

**Source:** ${notes_url} (commit \`${sha}\`)

The plugin surface is unchanged: a \`plugin.yaml\` manifest plus a dependency-free Python entrypoint that registers every skill through \`ctx.register_skill\` — no tools, hooks, middleware, or env vars; no network calls, no processes, no telemetry, no self-updater. Release notes: ${notes_url}

No other catalog entries are touched."
new_pr="$(gh pr create -R NousResearch/hermes-agent --base main --head "${login}:${branch}" \
  --title "plugin-catalog: shipframe ${version}" --body "$body")"
echo "Opened ${new_pr}"
# Close our older, still-open bump PRs so maintainers review only the latest.
gh pr list -R NousResearch/hermes-agent --state open --author "$login" \
  --search "plugin-catalog: shipframe in:title" --json number,headRefName \
  --jq ".[] | select(.headRefName != \"${branch}\") | .number" |
  while read -r old_pr; do
    gh pr close "$old_pr" -R NousResearch/hermes-agent --comment "Superseded by ${new_pr} (shipframe ${version})."
  done
