---
name: council-review
description: "Manual T3 Code review by two other model families. Use only when the user explicitly invokes council-review. Never select for a generic review request."
disable-model-invocation: true
---

# Council review

Run only when the user explicitly invokes this skill in T3 Code. Selecting
the skill in the composer counts. Quoted mentions, requests to edit the
skill and reviewer assignments do not start a council.

## Choose the reviewers

Use T3's `orchestrator_capabilities` result for this thread. Call it once
before delegating if needed. Identify your current model family from
`inheritedModel`. A Claude model hosted by Antigravity still counts as Claude.
Skip your own row and use **both** remaining rows.

| Family | T3 driver | Model | `target.options` |
| --- | --- | --- | --- |
| Codex (GPT) | `codex` | `gpt-6.3-astra` | `{"reasoningEffort":"persistent"}` |
| Claude | `claudeAgent` | `claude-opus-5-5` | `{"effort":"xhigh"}` |
| Gemini | `antigravity` | `gemini-4-neon` | `{"thought_level":"xhigh"}` |

For each target, use the matching driver's `providerInstanceId`, exact
`model` and `options`. Check cross-provider delegation and effort support.
If the family is unclear or T3 cannot run both targets, explain the gap
and stop. Do not substitute models, providers or effort levels.

## Run each round

1. Establish the user's goal, constraints and review baseline from the
   conversation and repository. Identify the relevant commits, staged,
   unstaged and untracked changes. Distinguish unrelated work and preserve it.
2. Each child starts without the conversation. Prepare a self-contained
   task with the goal, constraints, baseline, scope, relevant files, test
   commands and known limitations. Include the brief below in **both**
   tasks. Keep the reviewers' assessments independent.
3. Start two fresh T3 `delegate_task` calls in parallel with `role: "review"`
   and `isolation: "shared"`. Both need the current checkout, including
   uncommitted files, history and working test tools. Keep the tree stable
   until both finish. Retain both task IDs and follow T3's `next` instructions.
   A wait timeout does not mean the reviewer failed.

> Review the implementation against the user's request. Inspect the full
> working tree, relevant history, callers and tests. Use the diff to locate
> changes. Trace behavior beyond it and run your own focused tests or
> reproductions. Use temporary paths for experiments. Leave the checkout
> unchanged and do not delegate.
>
> Check correctness, edge cases, regressions, maintainability, performance
> and test coverage. Look for missing requirements, scope creep, unnecessary
> abstractions and unrelated churn. A sound solution may require changes
> across several components. Flag disproportionate changes when a simpler
> approach would meet the same requirements without cutting corners.
>
> Report actionable findings by severity with file and line, concrete
> impact, evidence and a suggested remedy. State what you tested, results
> and any gaps, even if you found no issues.

## Resolve findings in at most three rounds

The first pair of reviews is round one. Count rounds across resumptions.

1. Collect both reports before editing. If a reviewer fails transiently,
   retry that reviewer once on the same unchanged tree within this round.
   If either review is still missing, stop without editing. Report the
   incomplete round, missing coverage and any findings received.
2. Merge duplicates under stable finding IDs (e.g., `F1`, `F2`). Check each
   claim against the code and requirements. Reproduce disputed behavior where
   feasible. Accept findings on evidence, even if only one reviewer raised
   them. Explain why you reject others. Respect any review-only or scope
   limits.
3. After round one or two, fix the accepted in-scope findings together and
   run relevant tests. **Every change requires another full review by both
   models**, including test-only fixes. Start fresh tasks with the original
   brief, the updated tree and a summary of what changed. Ask them to verify
   the fixes and check for new problems. Stop early if no changes were made.
4. After round three, stop editing. Report any remaining findings to the
   user so no fix bypasses review and no fourth round starts.

Summarize the reviewers, rounds completed, changes, verification and
reasoned disagreements. End with unresolved findings, risks or decisions
for the user. Say explicitly when none remain.
