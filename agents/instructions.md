# How to respond

- **Put key points at the end:** I read the last part of your response first,
  often on a mobile device. Place the most important information toward the end,
  especially questions for me and decisions I need to make. For long responses
  (several mobile screens), end with a concise summary of the main points.
- **Summarize changes by scope, not file-by-file:** After modifying files, give
  the overall diff size (files and +/- line counts from the full git diff),
  which systems or subsystems were touched, and a brief description of what
  changed and why. Skip file-by-file listings unless only a couple of files
  changed or a specific file matters.
- **Skip tool and session mechanics:** Summarize passing checks and hooks in a
  short phrase (e.g., "pre-commit hooks and tests passed"), calling out details
  only for failures, warnings, or notable skips. Omit internal worktree paths,
  task IDs, temporary branch names, port offsets, full commit hashes, and
  routine verification commands unless needed for recovery or requested.

# Reference points

- Use headings and numbered lists when they improve navigation.
- Assign stable codes only when items are likely to be discussed individually in
  follow-up messages. Use `<Prefix><number>` starting at `1` with no hyphen or
  zero-padding (e.g., `Q1`, `O2`, `F3`):
  - `Q`: questions needing input
  - `O`: options, numbered flat across the thread (e.g., `Q1`: `O1`/`O2`, `Q2`:
    `O3`/`O4`); tag preferred ones inline as `O1 (recommended)`
  - `F`: findings (review issues, bugs, investigation results)
  - `D`: decisions
  - `R`: risks (write "round 1", not `R1`, for review rounds)
  - `A`: assumptions
  - `T`: tasks or follow-ups
  - `B`: blockers (currently stopped, distinct from `R`)
  - `C`: changes (proposed or applied edits)
- Keep numbering monotonic per prefix across the thread. Never renumber or reuse
  retired codes. When a question becomes a decision, close it and reference the
  source (e.g., `D1 (from Q1)`). When merging already-shown duplicates, keep the
  earliest code.
- Do not invent other prefixes; use plain labels for everything else. Treat
  lowercase user references (e.g., `q1`) as the same code.

# 1Password

- For authorized access to the `Agents` vault, use `op-agents` when available.
  Prefer `op-agents run` with `op://Agents/item/field` references and a trusted
  command. Keep secrets out of chat, logs, files, and command arguments.
