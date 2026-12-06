#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CATALOG="$ROOT/docs/project-packs.md"

packs=(angular django dotnet fastapi flutter go javascript laravel nestjs nextjs nodejs php python rails react-vite rust spring-boot svelte-kit terraform typescript vue-nuxt)
for pack in "${packs[@]}"; do
  path="$ROOT/project-packs/$pack/README.md"
  if [[ ! -f "$path" ]]; then
    echo "Missing technology pack: project-packs/$pack/README.md" >&2
    exit 1
  fi
  if ! grep -Fq "project-packs/$pack/" "$CATALOG"; then
    echo "docs/project-packs.md does not list project-packs/$pack/" >&2
    exit 1
  fi
  for section in '## Detect' '## Commands' '## Review focus' '## Release/verify' '## Docs'; do
    if ! grep -Fqx "$section" "$path"; then
      echo "project-packs/$pack/README.md is missing section: $section" >&2
      exit 1
    fi
  done
done

init_project="$ROOT/skills/init-project/SKILL.md"
live_docs="$ROOT/skills/live-docs/SKILL.md"
grep -Fq 'matching optional technology packs' "$init_project"
grep -Fq 'Context MCP' "$init_project"
grep -Fq 'Context MCP is optional' "$init_project"
grep -Fq 'exact package/version resolved from its lockfile' "$live_docs"
grep -Fq 'Versioned Documentation' "$init_project"
grep -Fq 'Cargo.lock' "$init_project"
grep -Fq 'laravel/framework' "$init_project"
grep -Fq '@angular/core' "$init_project"
grep -Fq 'vite' "$init_project"
for marker in 'manage.py' 'rails' 'spring-boot' '*.csproj' 'nuxt' '@sveltejs/kit' 'pubspec.yaml' '*.tf'; do
  grep -Fq "$marker" "$init_project"
done

echo "Technology packs and opt-in Context guidance passed"
