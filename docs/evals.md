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

126 cases (66 English, 58 Spanish, 2 mixed) covering all 23 intents plus 30
negative cases, 9 of them held-out prompts added after tuning (`*-heldout-*`).
Accuracy: **126/126 = 100%**; threshold 95%. All 34 `must` cases pass.

The first version of this eval measured 93/117 = 79.5%. The misroutes came from
three gaps, now fixed in `hooks/prompt-router-core.cjs`:

- **Missing vocabulary.** Verbs such as `rename`, `audit`, `bump`, `sync`,
  `proofread`, `audita`, `renombra`, `corrígelo`, and nouns such as `handoff`,
  `wiki`, `accessibility`, `storybook`, `copy`. Generic verbs (`write`, `run`,
  `check`, `haz`, `escribe`, …) live in a separate `WEAK_ACTION` list and only
  count next to a work noun, so "write a haiku" stays a bypass.
- **Problem reports without a request** ("checkout returns 502", "tests are
  failing") now get a `suggest`.
- **Questions about work.** A short question (`what`, `how`, `explain`, `qué`,
  `cómo`, including a leading `¿`) is answered directly unless it also asks for
  a change or investigation ("can you fix…", "find out why…").

## Known limits

100% on this set does not mean the router is perfect: the cases were written to
cover documented behavior and the router was tuned on them. Add every real
misroute you see as a new case (and keep the held-out negatives honest by
writing new ones before changing the router).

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
