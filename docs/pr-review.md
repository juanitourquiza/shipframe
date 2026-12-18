# AI PR/MR reviewer (opt-in)

ShipFrame can install a provider-aware CI reviewer in a target Git repository.
It detects GitHub Actions or GitLab CI from `origin`, reviews each pull/merge
request with your AI provider, and keeps one comment updated on each new push —
the CI counterpart to ShipFrame's local `code-review` skill. It is a major step
from advice-only workflows to continuous, repository-native review, while
remaining optional and under the project's control.

## Quick setup

1. Install ShipFrame for your coding agent from the root of the target repo;
   for example:

```bash
brew tap juanitourquiza/shipframe
brew install shipframe
shipframe install --codex --pr-review nan-builders
```

2. The installer detects the repository host and writes its workflow, plus the
   shared review script, into `--project-dir` (default: current directory):

- GitHub: `.github/workflows/shipframe-review.yml`
- GitLab: `.gitlab/ci/shipframe-review.yml` and an idempotent local include in
  `.gitlab-ci.yml` (existing inline/block include lists are preserved where
  supported; unsupported multiline flow forms fail safely before writing).
- Both: `scripts/sf_pr_review.py`, a stdlib-only script with OpenAI-compatible
  and Anthropic API adapters.

3. Store `SF_REVIEW_API_KEY` as a secret in the host's CI settings. For GitLab,
   also add `SF_REVIEW_GITLAB_TOKEN`: a project access token with the `api`
   scope and Reporter role, saved as a masked CI/CD variable. Never put either
   secret in YAML or commit it. Protect GitLab variables where your protected
   source/target branch policy allows; MR CI configuration comes from the
   source branch, so enable this only for contributors trusted to change CI.
4. Open a same-repository PR/MR or push another commit. The reviewer posts one
   comment and updates it on subsequent pushes. Fork requests are skipped; the
   job cannot push source changes. Review files must first reach the target
   branch before the GitLab template can pin and run the trusted review script.
5. GitLab jobs run in the `test` stage. If your `.gitlab-ci.yml` overrides
   `stages:`, make sure `test` is listed, or the MR review job fails with an
   unknown-stage error; the installer stops and tells you to add it when a
   top-level `stages:` list leaves it out. Repositories using GitLab's default stages need no
   change. If you installed the GitLab review before v1.1.1, re-run the
   installer to refresh `.gitlab/ci/shipframe-review.yml` (it is idempotent):
   the previous template used the `.post` stage, which GitLab could reject at
   pipeline creation, and the job image did not include git.

Interactive setup asks whether to enable the reviewer, which AI API provider to
use, and whether to override its suggested model. The target tool selection
(Claude Code, Codex, OpenCode, etc.) is separate from the CI provider/model.
For example, NaN Builders defaults to `glm5.3-flash`; premium users can select
`glm5.3`. Override any model with `--pr-review-model <model-id>`. Supported API
providers are `nan-builders`, `claude`, `openai`, and `custom`; custom also needs
`SF_REVIEW_BASE_URL` and `SF_REVIEW_MODEL`. Override a self-hosted or ambiguous
Git remote with `--pr-review-platform github|gitlab`.

Non-interactive example with a model override:

```bash
shipframe install --codex --pr-review nan-builders --pr-review-model glm5.3
```

The generated review workflow only comments, never changes the PR/MR or pushes
code, and the reviewer script never prints API keys. To remove generated
artifacts and ShipFrame's marked GitLab include, run
`./install.sh --uninstall --codex --project-dir "$PWD" --yes`.

If `.shipframe/profile.md` or `shipframe.profile.md` exists, the reviewer
enforces those conventions on top of the generic checklist. Remove everything
with `./install.sh --uninstall --yes`.

---

[← Back to README](../README.md)
