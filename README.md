# agent-skill-jj

Cursor Agent Skill for **Jujutsu (jj)** GitHub PR workflows.

## Workflows

### Task workspaces (worktree-style)

- **Main workspace** = repo root; fetch/sync only
- **Task workspace** = `<repo>/.worktrees/<slug>/` per task
- **Global map** = `~/.config/jj/task-workspaces.json` (`jj-task` script)

### Two-phase PR

| Phase | PR state | Behavior |
|-------|----------|----------|
| **1 — Draft** | Draft, review not requested | Squash, split, rebase freely; force push OK |
| **2 — In review** | Open / review requested | Stack new commits only; no force push |

### Stacked PRs

Default **one PR per task**. Split into dependent PRs only when layers are cohesive, reviewable, and CI-valid on each base — [stacked-prs.md](skills/jj/references/stacked-prs.md).

### Conventional Commits

All commits: type + scope + What/Why — [conventional-commits.md](skills/jj/references/conventional-commits.md).

### prek (pre-commit)

If `.pre-commit-config.yaml` or `prek.toml` exists → run **`prek`** before `jj commit` (never `pre-commit`).

## Skill: `jj`

Agent skill name **`jj`** (invoke as `$jj` in Codex). Plugin package name **`agent-skill-jj`**.

## Install

### Cursor (symlink)

```bash
ln -s "$(pwd)/skills/jj" ~/.cursor/skills/jj
ln -s "$(pwd)/skills/jj/scripts/jj-task.sh" ~/.local/bin/jj-task
```

### Claude Code plugin

```bash
claude plugin marketplace add ./.claude-plugin/marketplace.json
claude plugin install agent-skill-jj@agent-skill-jj
```

Or add this repo's `.claude-plugin/marketplace.json` as a marketplace source, then install `agent-skill-jj`.

### Codex plugin

Point Codex at `.codex-plugin/plugin.json` or install via `.agents/plugins/marketplace.json` (local path `./`).

## Packaging

Manifests (same layout as [kamae-rs](https://github.com/manji-0/kamae-rs)):

| Path | Purpose |
|------|---------|
| `.claude-plugin/plugin.json` | Claude Code plugin manifest |
| `.claude-plugin/marketplace.json` | Claude marketplace entry |
| `.codex-plugin/plugin.json` | Codex plugin manifest |
| `.agents/plugins/marketplace.json` | Codex agents marketplace entry |

Validate before publish:

```bash
python3 scripts/validate_package.py
# or
./scripts/ci.sh
```

CI: [`.github/workflows/ci.yml`](.github/workflows/ci.yml)

## Quick Start (jj workflow)

```bash
cd /path/to/repo
jj git init --colocate
jj-task repo init
jj-task start my-feature
cd "$(jj-task path my-feature)"
```

## Repository layout

```text
.claude-plugin/          Claude Code plugin + marketplace
.codex-plugin/           Codex plugin manifest
.agents/plugins/         Codex agents marketplace
scripts/                 validate_package.py, ci.sh
skills/jj/               Agent skill (SKILL.md + references)
```

## Map file

Default: `~/.config/jj/task-workspaces.json`  
Override: `JJ_TASK_MAP=/path/to/map.json`

## License

MIT — see [LICENSE](LICENSE).

## References

- [jj workspaces](https://docs.jj-vcs.dev/latest/workspaces/)
- [jj GitHub guide](https://docs.jj-vcs.dev/latest/github/)
