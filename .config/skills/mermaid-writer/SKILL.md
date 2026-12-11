---
name: mermaid-writer
description: |
  Validate mermaid diagrams before any reader sees them. Use when writing, editing,
  or emitting markdown (or other text) containing mermaid diagrams: TDDs, READMEs,
  docs, MR descriptions, or chat and console output with fenced mermaid blocks.
---

# Skill: mermaid-writer

## Why

Pi's console renders mermaid through lovely-mermaid, the same Unicode art
renderer mermaid-validate runs. A broken diagram, one the renderer had to trim, or
one wider than the terminal degrades to raw source or a not-drawn note. Validation
is a pre-flight step, per document, not a later polish pass.

## Rules

- Before finalizing any markdown that contains mermaid (a file, MR text, a chat
  answer), run `mermaid-validate <file>`; for a block not yet saved anywhere, pipe it
  as `... | mermaid-validate -`. Every diagram must reach `PASS`. Fix and re-run
  until it does.
- A `WARN width` verdict means the diagram will not draw in the console. Shorten
  node labels, switch `flowchart LR` to `TB`, split it into multiple diagrams, or
  shorten participant names in sequence diagrams.
- Use kinds the pi renderer draws: graph/flowchart (including subgraph),
  stateDiagram, classDiagram, erDiagram, sequenceDiagram, pie, mindmap, timeline,
  gitGraph. Unsupported kinds (journey, gantt, quadrantChart, requirementDiagram,
  block-beta, and the rest) show as raw code in pi output; avoid them in
  console-facing text.
- Re-validate after any edit to a mermaid block, and validate the whole file, not
  just the diagram that changed.
- Treat `SKIP` verdicts consciously: the pi renderer cannot check those kinds.
  Review them by eye, or use a supported kind instead.

## Recipe

Validate a TDD file:

```sh
mermaid-validate ~/development/worktrees/monorepo-worktree/<branch>/docs/internal/TDDs/storage/<tdd>.md
```

Validate text you are about to paste, without saving a file:

```sh
printf '%s\n' '```mermaid' 'flowchart LR' '  A --> B' '```' | mermaid-validate -
```

## Reference

- Verdicts: `PASS` renders clean and fits; `WARN` renders with parse warnings
  (something was dropped or altered); `WARN width` clean but too wide for the
  console; `FAIL` the source is broken; `SKIP` a kind the pi renderer does not draw.
- Exit codes: `0` = no FAIL and, with `--strict`, no WARN; `1` = any FAIL, any WARN
  with `--strict`, or an unreadable file.
- Tools: `mermaid-validate` (`~/.local/bin/mermaid-validate`, a symlink into the
  applications repo worktree `~/development/worktrees/work-applications-worktree`;
  repoint it at `main` once the branch is merged) checks diagrams. `leaf` previews
  documents (installed via the nix profile; in Neovim run `:Preview` in a markdown
  buffer to open a live split preview).
