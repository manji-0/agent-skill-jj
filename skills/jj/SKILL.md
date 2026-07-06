---
name: jj
description: |
  Jujutsu (jj) workflows: one task per jj workspace from main, global task↔workspace map,
  two-phase PR (squash in Draft, stack commits after review request), bookmarks, and
  optional jj-spr. Use when the user mentions jj, Jujutsu, workspaces, worktrees,
  task map, draft PR, review follow-up commits, prek/pre-commit hooks, stacked PRs,
  or Conventional Commits / commit message format.
---

# Jujutsu (jj) for PR Workflows

**Layout:** one **task workspace** per task from `main@origin`; **main workspace** is sync-only.  
**Map:** `~/.config/jj/task-workspaces.json` (see [task-workspaces.md](references/task-workspaces.md)).  
**Commits:** [Conventional Commits](references/conventional-commits.md) — type, scope, What/Why; no process-only messages.  
**PR:** two-phase — squash in Draft, stack commits after review request ([two-phase-pr.md](references/two-phase-pr.md)).  
**Split:** default single PR; stacked PRs only when [stacked-prs.md](references/stacked-prs.md) criteria met.

## Workflow Stack

```
1. jj-task repo init          (once per repo)
2. jj-task start <slug>       (from main → .worktrees/<slug>/)
3. two-phase PR in task ws    (prek → jj commit → draft squash → open → stack fixes)
4. jj-task set / done         (phase + PR URL; archive after merge)
```

## Two Phases (PR)

| Phase | When | jj style |
|-------|------|----------|
| **1 — Draft** | PR is Draft, review **not** requested | `jj squash`, `jj split`, rebase, force push OK |
| **2 — In review** | Ready for review / review requested | `jj commit` on top only, append push, **no force push** |

```
Draft PR, WIP                    Review requested
─────────────                    ────────────────
jj squash / split ✓              jj commit (stack) ✓
reshape stack ✓                  squash into old commits ✗
force push OK                    force push ✗
gh pr create --draft             reply with hash + re-request review
```

## Reference Files

| Topic | File |
|-------|------|
| **Task workspaces + global map** | [references/task-workspaces.md](references/task-workspaces.md) |
| **Two-phase PR** | [references/two-phase-pr.md](references/two-phase-pr.md) |
| **Conventional Commits** | [references/conventional-commits.md](references/conventional-commits.md) |
| **Stacked PR — split or not** | [references/stacked-prs.md](references/stacked-prs.md) |
| `@`, `@-`, bookmarks | [references/concepts.md](references/concepts.md) |
| Fetch/rebase, gh CLI | [references/github-integration.md](references/github-integration.md) |
| `jj-task` map script | [scripts/jj-task.sh](scripts/jj-task.sh) |
| Aliases (`tug`, etc.) | [references/config-aliases.md](references/config-aliases.md) |
| Optional: jj-spr | [references/jj-spr.md](references/jj-spr.md) |
| **prek / pre-commit** | [references/pre-commit.md](references/pre-commit.md) |

## Agent Behavior

1. **Task workspace first** — read `~/.config/jj/task-workspaces.json` via `jj-task list` / `show`; never feature-work in main workspace.
2. **New task** — `jj-task start <slug>` from main; reuse existing slug if already mapped.
3. **Single vs stacked PR** — default one PR; split only per [stacked-prs.md](references/stacked-prs.md); plan layers before coding.
4. **Determine PR phase** — Draft vs in review (see map `phase` + GitHub); commands depend on this.
5. **Phase 1:** squash/split/rebase in task ws; force push OK.
6. **Phase 2:** only new commits on top in task ws; no force push.
7. **Bookmark moves** — `jj bookmark move BOOKMARK --to @-` before push.
8. **Sync map** — `jj-task set` when PR opens, review starts, or merges.
9. **jj-spr** only when explicitly requested.
10. **prek** — if `.pre-commit-config.yaml` or `prek.toml` exists in `jj workspace root`, run **`prek`** (never `pre-commit`) before `jj commit`; see [pre-commit.md](references/pre-commit.md).
11. **Commit messages** — follow [conventional-commits.md](references/conventional-commits.md); type + scope + What/Why; never process-only subjects.

## Quick Reference

### Register repo + start task

```bash
cd /path/to/repo          # main workspace
jj git init --colocate    # once
jj-task repo init
jj git fetch
jj-task start my-feature-slug
cd "$(jj-task path my-feature-slug)"
```

### Phase 1 — Draft WIP squash (in task workspace)

```bash
jj new my-feature
# ... edit ...
prek run … -a                # if hook config exists
jj squash                    # or jj squash --into REV
jj bookmark move my-feature --to @-
jj git push --bookmark my-feature
```

### Phase 1 → Phase 2 transition

```bash
# polish stack, then:
jj bookmark move my-feature --to @-
jj git push --bookmark my-feature
gh pr ready
```

### Phase 2 — review follow-up

```bash
jj new my-feature
# ... fix ...
prek run … -a                # required if pre-commit config exists
jj commit -m "$(cat <<'EOF'
fix(api): reject expired refresh tokens at validation

Expired tokens were accepted when clock skew exceeded 30s.
EOF
)"
jj bookmark move my-feature --to @-
jj git push
# comment with commit hash; re-request review
```

## Anti-patterns

- **Feature work in main workspace** — use `jj-task start` instead.
- **Guessing `.worktrees/` paths** — read the global map.
- **Squashing into pre-review commits after review was requested** — breaks incremental diff expectation.
- **Force push in Phase 2** — conflicts with reviewer-friendly append model.
- **`jj describe` only** when Phase 2 needs a **separate** commit — use `jj commit`.
- **Forgetting `jj bookmark move`** before push.
- **Splitting into stacked PRs without layer boundaries** — see [stacked-prs.md](references/stacked-prs.md).
- **Defaulting to jj-spr** when two-phase plain jj is sufficient.
- **`pre-commit run`** when the repo has hook config — use **`prek`** only.
- **`jj commit` without prek`** when `.pre-commit-config.yaml` or `prek.toml` exists.
- **Process-only commit subjects** — see [conventional-commits.md](references/conventional-commits.md).

## External Docs

- [jj GitHub guide](https://docs.jj-vcs.dev/latest/github/)
- [jj bookmarks](https://docs.jj-vcs.dev/latest/bookmarks/)
