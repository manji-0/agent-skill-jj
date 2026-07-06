# Task Workspaces (Worktree-Style)

Every feature/fix runs in a **dedicated jj workspace**. The **main workspace** is for fetch/sync only — not for `@` feature work.

Aligns with layouts like `example-service/.worktrees/<task-slug>/`.

## Roles

| Workspace | Path (default) | Purpose |
|-----------|----------------|---------|
| **Main** | repo root (clone) | `jj git fetch`, inspect `main@origin`, `jj-task` admin |
| **Task** | `<repo>/.worktrees/<task-slug>/` | all edits, commits, bookmarks, PR work |

One task ↔ one workspace ↔ one bookmark (usually same slug). **Default: one PR.** For stacked PRs, one layer per bookmark with dependent bases — see [stacked-prs.md](stacked-prs.md).

## Global Task Map

Path (default): `~/.config/jj/task-workspaces.json`

Override: `JJ_TASK_MAP=/path/to/map.json`

Per-repo entry:

```json
{
  "version": 1,
  "repos": {
    "acme-corp/example-service": {
      "main_workspace": "/home/dev/src/example-service",
      "tasks_root": "/home/dev/src/example-service/.worktrees",
      "trunk": "main@origin",
      "tasks": {
        "fix-rate-limit-42": {
          "workspace": "/home/dev/src/example-service/.worktrees/fix-rate-limit-42",
          "jj_workspace_name": "fix-rate-limit-42",
          "bookmark": "fix-rate-limit-42",
          "phase": "draft",
          "pr_url": null,
          "created_at": "2026-07-06T12:00:00+09:00"
        }
      }
    }
  }
}
```

**Repo key**: normalized `origin` URL (`owner/repo`, lowercase). Fallback: absolute `main_workspace` path.

**`phase`**: `draft` | `in_review` | `merged` — ties to [two-phase-pr.md](two-phase-pr.md).

Agents **must read the map** before creating a workspace or guessing paths. Use [../scripts/jj-task.sh](../scripts/jj-task.sh).

## Lifecycle

### 0. One-time: colocate jj on main repo

```bash
cd /path/to/repo
jj git init --colocate   # if not already
jj-task repo init
```

Registers repo in the map; default `tasks_root` = `<main>/.worktrees`.

### 1. Start a task (from main workspace)

```bash
cd "$MAIN_REPO"
jj git fetch
jj-task start fix-rate-limit-42
cd "$(jj-task path fix-rate-limit-42)"
```

What `jj-task start` does:

1. `jj workspace add --name <slug> -r main@origin <tasks_root>/<slug>`
2. Registers task in the global map (`phase: draft`)
3. Creates `.worktrees/<slug>/` if missing

Then begin [two-phase PR work](two-phase-pr.md) **inside the task workspace only**.

### 2. Daily work

```bash
cd "$(jj-task path fix-rate-limit-42)"
# or: jj-task cd fix-rate-limit-42  (spawns subshell)
jj log -r '@'
# ... edit, jj commit, bookmark move, push ...
```

From any workspace in the repo, `jj git fetch` updates shared remotes.

### 3. Phase transitions (update map)

```bash
jj-task set fix-rate-limit-42 --phase in_review --pr 'https://github.com/acme-corp/example-service/pull/123'
jj-task set fix-rate-limit-42 --phase draft    # back to draft if review withdrawn
```

Run `gh pr ready` / review request in GitHub; keep `phase` in sync for agents.

### 4. After merge — archive

```bash
jj-task done fix-rate-limit-42
```

Sets `phase: merged`. Optionally remove disk workspace:

```bash
jj-task done fix-rate-limit-42 --forget
```

(`jj workspace forget` + drop map entry; delete directory manually if empty.)

## Agent Rules

1. **Never** start feature work in `main_workspace` — only in a registered task workspace.
2. **Look up** `jj-task list` / `jj-task show <slug>` before assuming a path.
3. **Reuse** an existing task workspace if the slug is already in the map; do not duplicate.
4. **New task** → `jj-task start <slug>` from main, then two-phase PR inside task ws.
5. **Record** `pr_url` and `phase` when PR state changes.
6. Slug naming: `{topic}-{issue}` or `{topic-short}` (match bookmark name).

## Main Workspace Hygiene

Keep main `@` clean — only sync operations:

```bash
cd "$MAIN_REPO"
jj git fetch
jj new main@origin   # optional: empty wc on trunk — do not commit features here
```

If `@` has accidental edits, abandon or move them into the correct task workspace with `jj squash --into` / `jj rebase`.

## jj-task Commands

```bash
jj-task repo init [--tasks-root PATH] [--trunk REV]
jj-task start <slug> [--bookmark NAME]
jj-task list [--all]
jj-task show <slug>
jj-task path <slug>          # print workspace dir (for cd)
jj-task set <slug> [--phase PHASE] [--pr URL] [--bookmark NAME]
jj-task done <slug> [--forget]
```

Install: symlink or add `skills/jj/scripts` to `PATH`.

## Git Worktree Migration Note

Repos already using **git worktrees** under `.worktrees/` can:

1. `jj git init --colocate` on main once
2. `jj workspace add` into the **same directory** as an existing git worktree only if that directory is not already a jj workspace — prefer **new jj workspaces** in `.worktrees/<slug>` and retire old git worktrees gradually.

Do not mix git-worktree-only and jj-workspace on the same path without understanding colocation.

## With Two-Phase PR

| Step | Where |
|------|-------|
| `jj-task start` | main workspace |
| Draft squash / split | task workspace, `phase: draft` |
| `gh pr ready` | update `phase: in_review` |
| Review follow-up commits | task workspace, Phase 2 rules |
| `jj-task done` | after merge |
| `prek` before `jj commit` | task workspace, when hook config exists — [pre-commit.md](pre-commit.md) |
