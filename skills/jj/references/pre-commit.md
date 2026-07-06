# pre-commit via prek

When a repo defines pre-commit hooks, **always run them with `prek`** — never `pre-commit`.

[prek](https://github.com/j178/prek) is a Rust reimplementation compatible with `.pre-commit-config.yaml` and `prek.toml`.

## Detection (required check)

From the **task workspace root** (`jj workspace root`), if **either** file exists:

- `.pre-commit-config.yaml`
- `prek.toml`

…then **`prek` is mandatory** before every `jj commit` that includes code changes.

```bash
root="$(jj workspace root)"
[[ -f "$root/.pre-commit-config.yaml" || -f "$root/prek.toml" ]]
```

Docs-only commits (no hook-relevant files) may skip when hooks are path-scoped — but when unsure, run `prek`.

## Do Not

- `pre-commit run …` — use `prek` instead
- `jj commit` while hooks are failing
- `--no-verify` / skipping hooks unless the user explicitly requests it

## When to Run

| Timing | Action |
|--------|--------|
| Before **`jj commit`** | Run targeted or full hooks |
| Before **Phase 1 → Phase 2** (`gh pr ready`) | Run full or package hooks — match CI |
| Before **`jj git push`** (optional sanity) | Re-run if large edits since last hook run |

Typical sequence:

```bash
# ... edit files ...
prek run api-lint api-format -a    # or prek -a
jj commit -m 'feat(api): add validation'
```

## Commands

```bash
prek -a                              # all hooks, all files (-a = --all-files)
prek run HOOK [HOOK...] -a           # selected hooks, all files
prek list                            # hooks in current workspace
prek validate-config                 # config sanity check
```

`-a` / `--all-files` runs on the whole project (matches CI-style hooks with `pass_filenames: false`).

## Scoping Hooks to Changed Packages

Prefer **named hooks** over blind `prek -a` when the touched package is clear:

```bash
prek run web-typecheck web-lint web-format -a
prek run api-lint api-format -a
```

If changes span multiple packages or you're unsure, use `prek -a`.

Discover hook names: `prek list` or read `.pre-commit-config.yaml`.

## Repo-Specific Rules

Some repos document hook ↔ package ↔ CI mapping in project rules (e.g. `.claude/rules/pre-commit.md`, `AGENTS.md`). **Read those first** when present — they override generic hook guessing.

Example pattern (monorepo with package-scoped hooks):

| Area | Example hooks |
|------|----------------|
| `api` | `api-lint`, `api-format` |
| `web` | `web-typecheck`, `web-lint`, `web-format` |
| `worker` | `worker-lint`, `worker-format`, `worker-typecheck` |

## Task Workspaces

Run `prek` from the **task workspace** where edits live (`jj workspace root`). Config is usually at that root (git worktree / jj workspace checkout).

Main workspace: only run `prek` when you actually changed files there (discouraged for feature work).

## Install

If `prek` is missing:

```bash
uv tool install prek
# or: cargo install prek
prek install    # optional: git shim hooks in .git/hooks/
```

jj colocated repos: `prek install` uses the workspace's `.git` directory.

## Agent Checklist

Before proposing or running `jj commit`:

1. `jj workspace root` — confirm task workspace
2. Check for `.pre-commit-config.yaml` or `prek.toml`
3. If present → run `prek` (scoped or `-a`); fix failures
4. Then `jj commit` / `jj bookmark move` / push
