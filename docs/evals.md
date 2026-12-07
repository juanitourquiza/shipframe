# Prompt router evals

ShipFrame's prompt fast path (`hooks/prompt-router-core.cjs`) decides, for each
user prompt, whether the host agent should get advisory workflow guidance. The
Claude Code, Codex CLI, and OpenCode adapters all call the same
`classifyPrompt` function. This eval measures how often that decision matches
the documented behavior.

```bash
node evals/router/run.js
```

CI runs it in the Linux installer job.

## What is measured

Each case in [`evals/router/cases.json`](../evals/router/cases.json) is a
realistic prompt in English, Spanish, or a mix of both (typos included), labelled
with:

- `intent`: the [`routing.json`](../routing.json) intent it belongs to, or `none`
  for prompts that must not trigger a workflow.
- `expected`: the documented fast-path outcome. Either one value or a list when
  the docs allow both:
  - `bypass`: ordinary questions, greetings, trivial requests, explicit skill
    invocations (`$skill`, `/shipframe:skill`), and explicit "don't use
    ShipFrame" instructions. The hook emits nothing.
  - `suggest`: the need for a workflow is ambiguous.
  - `route`: substantive repository, implementation, review, or release work,
    or an explicit request to use ShipFrame.
- `must` (optional): clear-cut cases that may never regress.

Expectations come from [workflows](workflows.md), `codex/dev-workflow.md`, and
`agents/orchestrator-agent.md`, not from what the router currently returns. When
the router disagrees with the docs, the case stays as written and shows up as a
misroute below.

The router does not pick an intent; it only decides `bypass` / `suggest` /
`route`. Intent labels are used to report where misroutes cluster. The runner
also checks that every routing.json intent has at least two cases.

The runner prints a per-intent table, a confusion table (documented outcome vs
router decision), the misroutes, and overall accuracy. It exits non-zero when:

- accuracy falls below `MIN_ACCURACY` in `evals/router/run.js` (the measured
  accuracy rounded down to the nearest 5%; the floor is 60%), or
- any `must` case is misrouted.

## Current results

117 cases (61 English, 54 Spanish, 2 mixed) covering all 23 intents plus 21
negative cases. Accuracy: **93/117 = 79.5%**; threshold 75%. All 34 `must` cases
pass.

## Known misroutes

Most misroutes are prompts without a verb or noun the router's word lists know,
so they fall through to `bypass`:

| Prompt | Got | Expected |
|---|---|---|
| rename the getUsr helper to getUser across the codebase | bypass | route or suggest |
| Cambia el texto del botón de guardar en el formulario de perfil del proyecto | bypass | route or suggest |
| The payment service is a 900-line god class, can you split it into smaller modules? | bypass | route or suggest |
| Tests are failing on main since yesterday's merge, can you find out why? | bypass | route or suggest |
| hay un error en el login cuando el usuario tiene tildes en el correo, corrígelo porfa | bypass | route |
| Audit this handoff report and tell me which delivery claims actually have evidence | bypass | route or suggest |
| audita el informe del agente, ¿de verdad pasaron las pruebas? | bypass | route or suggest |
| Document our design tokens and audit the Storybook in the repo | bypass | route or suggest |
| Run an accessibility audit on the signup form components in this repo | bypass | route or suggest |
| Haz una auditoría de accesibilidad del formulario de registro del proyecto | bypass | route or suggest |
| Proofread the onboarding emails for tone and clarity | bypass | route or suggest |
| my github mcp tools return 401 even though I'm logged in | bypass | route or suggest |
| Write end-to-end tests for the checkout flow with Playwright | suggest | route |
| haz pruebas e2e del login con playwright | bypass | route or suggest |
| bump all the outdated npm dependencies in the repo | bypass | route |
| We're renaming a field in the public REST API response, check the consumer impact | bypass | route or suggest |
| we have an outage: checkout returns 502 for every user right now | bypass | route or suggest |
| clean up the project memory, there are outdated notes in it | bypass | route or suggest |
| Write a handoff for the next session summarizing what we did on this feature | bypass | route or suggest |
| Compact this conversation into a handoff doc for another agent | bypass | route or suggest |
| Haz un handoff del trabajo en este proyecto para la próxima sesión | bypass | route or suggest |
| Sync the project wiki with the latest changes in the repo | bypass | route or suggest |
| What does the deploy script do? | route | bypass |
| Explain how the release workflow works in this repo | route | bypass |

Patterns:

- Missing verbs: `rename`, `split`, `write`, `run`, `audit`, `document`,
  `proofread`, `bump`, `sync`, `clean up`, `compact`, `haz`, `cambia`,
  `audita`, and accented or suffixed imperatives like `corrígelo`.
- Missing nouns: `handoff`, `wiki`, `accessibility`/`accesibilidad`, `copy`,
  `design tokens`, `storybook`.
- Problem reports without a request ("tests are failing", "we have an outage")
  fall through to `bypass`.
- Questions about work ("What does the deploy script do?") are routed because a
  work noun disables the simple-question bypass and the noun also matches the
  verb list (`deploy`, `release`).

## Adding a case

1. Add an object to `cases` in `evals/router/cases.json` with a unique `id`
   (`<intent>-<lang>-<n>`), `lang` (`en`, `es`, or `mixed`), `intent`,
   `prompt`, and `expected`.
2. Set `expected` from the documented behavior above, not from the router's
   current output. Use a list only when the docs genuinely allow both outcomes.
3. Add `"must": true` only for clear-cut cases that pass today or that your
   change fixes.
4. Run `node evals/router/run.js`. If a router change raises accuracy past the
   next 5% step, raise `MIN_ACCURACY` and update the results and misroutes
   above. Never lower the threshold to make a change pass.
