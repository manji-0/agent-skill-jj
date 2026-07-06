# Two-Phase PR Workflow (Default)

Run inside a **task workspace** — not main. See [task-workspaces.md](task-workspaces.md).

Split PR work by **GitHub PR state**, not by tooling preference.

| Phase | PR state | Local jj | Push to remote |
|-------|----------|----------|----------------|
| **1 — Draft** | Draft, review **not** requested yet | Squash, split, reorder freely | Rewrite history OK (force push) |
| **2 — In review** | Open (Ready for review) or review requested | **Add commits on top only** | Append only — **no force push** |

This matches teams that polish history before review, then preserve incremental diffs for reviewers.

## Phase 1: Draft (Before Review Request)

Goal: reach a clean, logical commit stack **before** reviewers look.

### Start work

```bash
# From main workspace — create or reuse task ws
cd "$MAIN_REPO"
jj git fetch
jj-task start fix-rate-limit-42   # skip if already in map
cd "$(jj-task path fix-rate-limit-42)"

jj new main@origin

# ... implement ...
jj commit -m 'feat(api): add rate limit validation'
# ... more WIP ...
jj commit -m 'test(api): cover limit edge cases'

jj bookmark create my-feature -r @-
jj bookmark track my-feature
jj git push

export GIT_DIR=$(jj git root)   # if needed for gh
gh pr create --draft --base main ...
jj-task set fix-rate-limit-42 --pr 'https://github.com/acme-corp/example-service/pull/N'
```

### While still Draft — reshape freely

All of these are allowed **until review is requested**:

```bash
# Fold WIP into parent
jj squash
jj squash --into REV

# Split an oversized change
jj split -i

# Move edits between revisions
jj squash --into feat-base-rev

# Rebase onto latest main
jj rebase -b my-feature -d main@origin

# Update bookmark and push (may force-push)
jj bookmark move my-feature --to @-
jj git push --bookmark my-feature
```

Use `jj log -r 'my-feature'` to inspect the stack before opening.

### Exit Phase 1 — open for review

When self-review is done and CI is green:

1. Squash/split until each commit follows [conventional-commits.md](conventional-commits.md).
2. Run **`prek -a`** (or package-scoped hooks) if pre-commit config exists — see [pre-commit.md](pre-commit.md).
3. Push final draft stack (force push OK).
3. Mark PR **Ready for review** and request review (`gh pr ready`, re-request as needed).

```bash
jj bookmark move my-feature --to @-
jj git push --bookmark my-feature
gh pr ready
jj-task set my-feature --phase in_review
```

**Phase 1 ends here.** Do not squash into commits that were already part of the reviewed baseline.

## Phase 2: In Review (After Review Request)

Goal: each fix is a **new commit on top** so reviewers can diff incrementally.

### Each review round

```bash
jj new my-feature

# Apply feedback — split into multiple commits if changes are logically separate
prek run … -a                # if .pre-commit-config.yaml or prek.toml exists
jj commit -m 'fix(api): validate token expiry edge case'
# optional second commit:
# jj commit -m 'refactor(scope): extract validator helper'

jj bookmark move my-feature --to @-
jj git push
```

Then on GitHub:

- Reply to review comments with the **commit hash** (or change ID from `jj log`).
- **Re-request review** when ready.

Repeat for every round. **Never** go back to Phase 1 squash on the reviewed baseline.

### Commit messages in Phase 2

Follow [conventional-commits.md](conventional-commits.md). Logically separate fixes → separate `jj commit` (or `jj split` before committing).

### When main moves forward during review

```bash
jj git fetch
jj rebase -b my-feature -d main@origin
jj bookmark move my-feature --to @-
jj git push --bookmark my-feature
```

Rebase rewrites remote history. Prefer doing this **before** heavy review or coordinate with reviewers. After review has started, prefer **merge main into branch** via GitHub "Update branch" when the team uses that — otherwise rebase + force push conflicts with Phase 2 rules. **Default in Phase 2: avoid force push**; use GitHub Update branch when available.

## Phase Cheat Sheet

```
Draft, no review yet          Open / review requested
─────────────────────         ─────────────────────────
jj squash ✓                   jj squash into old commits ✗
jj split ✓                    only jj commit on top ✓
prek before jj commit ✓       prek before jj commit ✓
jj rebase + force push ✓      force push ✗
polish commit messages        meaningful new commit messages
gh pr create --draft          gh pr ready + re-request review
```

## Git Equivalent (for migration)

| Phase | Git |
|-------|-----|
| 1 Draft | `git commit`, interactive rebase, `git reset --soft`, amend locally, force push to draft branch |
| 2 In review | `git commit` on tip, `git push` (no `--force`), reply with hash, re-request review |

## jj-spr

[jj-spr](jj-spr.md) is **not** this workflow. It keeps one local change and appends shadow commits on GitHub. Use only when explicitly requested — not as the default two-phase model.
