# Stacked PRs — When to Split

Default: **one task workspace → one bookmark → one PR**.  
Split into a **stack** only when the benefits (reviewability, parallel merge, clearer story) outweigh coordination cost.

Each PR in a stack still follows [two-phase-pr.md](two-phase-pr.md) independently (Draft squash → open → append review commits).

## Decision Flow

```
New work
│
├─ Fits one coherent review (< ~400 LOC diff, one concern, one package)?
│     └─ YES → Single PR
│
├─ Multiple layers with strict build order (types → API → UI)?
│     └─ YES → Consider stack (dependency stack)
│
├─ Same epic but reviewers differ by layer (infra / backend / frontend)?
│     └─ YES → Consider stack
│
├─ Want to merge foundation while upper layers still in review?
│     └─ YES → Stack (merge bottom-up)
│
├─ Split would leave every intermediate PR broken or untestable on its base?
│     └─ YES → Single PR (or redesign split boundaries)
│
└─ Unrelated bugfix / drive-by while mid-feature?
      └─ Separate task workspace + separate PR (not same stack)
```

## Prefer a Single PR

| Signal | Why |
|--------|-----|
| One logical change, one package | Reviewers see full context; stack overhead wasted |
| ~≤ 400 lines changed (guideline, not rule) | Usually reviewable in one pass |
| Changes are tightly coupled | Split diffs hide necessary context |
| Intermediate merge would break CI or runtime | No valid landing point between layers |
| Refactor + behavior change inseparable | Artificial splits confuse reviewers |
| Docs-only or config-only | Stack adds little |

## Prefer Stacked PRs

| Signal | Why |
|--------|-----|
| **Dependency chain** — B requires A merged or reviewed first | Each PR diff stays focused |
| **Multiple concerns** — schema, service, UI, e2e | Different expertise per layer |
| **Large surface** — many files/packages, hard to review at once | Smaller incremental approvals |
| **Long-running feature** — ship foundation early | Bottom PR merges while top still Draft |
| **One story, sequenced narrative** | Reviewers read PR1 → PR2 → PR3 as a progression |

## Layer Design Rules

Plan layers **before coding** (same idea as gh-stack dependency order):

```
main
 └── PR1: shared types / domain model / migration     (base: main)
      └── PR2: API / use case / service               (base: PR1 branch)
           └── PR3: UI / consumer / integration test  (base: PR2 branch)
```

Each layer must be:

1. **Cohesive** — one concern; commits inside the PR can be multiple but same theme
2. **Reviewable alone** — title + description explain that slice
3. **Valid on its base** — CI green when merged into its parent branch (not necessarily main yet)
4. **Ordered** — if X imports Y, Y is in the same or lower layer

### Good split boundaries

- Domain types → persistence adapter → HTTP handler → frontend
- Feature flag + plumbing → behavior behind flag (if flag defaults safe)
- Pure refactor (no behavior) → behavior change on top

### Bad split boundaries

- Half a function in PR1, half in PR2
- Test-only PR that references code not in its base
- "WIP" layer that exists only to unblock the next PR

## One Stack, One Story

- **Same stack:** one feature/epic; layers tell one progression
- **New stack:** unrelated feature, different epic, independent bugfix — new bottom branch from `main@origin`
- **Do not** mix unrelated work into one stack because you're already in a task workspace

Trivial typo in current layer → same PR. Fix grows → new task + PR.

## jj Mapping

### Naming

Use a shared prefix so layers sort together:

```text
bookmark / task slug examples:
  feat-orders-1-model
  feat-orders-2-api
  feat-orders-3-web
```

Register each layer in the task map (`jj-task start <slug>` per layer **or** one meta-task doc in PR description linking slugs).

### Workspaces: two patterns

| Pattern | When |
|---------|------|
| **One workspace per layer** | Layers are large or different packages; clean `prek` scope |
| **One workspace, multiple bookmarks** | Small stack; use `jj split` / `jj squash --into` to shape commits, one bookmark per pushed layer |

Stack structure on remotes:

```text
main@origin
  ← bookmark feat-orders-1-model     (PR #1, base main)
    ← bookmark feat-orders-2-api      (PR #2, base feat-orders-1-model)
      ← bookmark feat-orders-3-web    (PR #3, base feat-orders-2-api)
```

Create upper layer from lower bookmark tip:

```bash
jj git fetch
jj-task start feat-orders-2-api
cd "$(jj-task path feat-orders-2-api)"
jj new feat-orders-1-model          # parent = lower layer tip
# ... work ...
```

### GitHub PR bases

- PR1: `base = main`
- PR2: `base = feat-orders-1-model` (lower bookmark branch)
- PR3: `base = feat-orders-2-api`

Use `gh pr create --base feat-orders-1-model` for upper layers.

### gh-stack (optional)

When using [gh-stack](https://github.com/cli/gh-stack):

- jj owns bookmarks + workspaces
- `gh stack link` connects branch names for PR stack metadata
- `gh stack submit --auto --remote origin` after pushes

Read the **gh-stack** skill for non-interactive agent rules (`--json`, `--auto`, etc.).

### jj-spr (optional)

[jj-spr](jj-spr.md) supports dependent stacks (`jj spr diff --all`). Use only when explicitly chosen — default remains plain jj + bookmarks.

## Merge and Rebase Discipline

1. **Merge bottom-up** — PR1 → main, then rebase PR2 onto main (or merge PR1 and retarget)
2. After lower PR merges: `jj git fetch`, rebase upper bookmarks on `main@origin` or updated base
3. **Each open layer:** Phase 2 rules apply — no force push after review request on that PR
4. Close / `jj-task done` per layer as each merges

## Agent Checklist

Before proposing a stack:

1. Can this be **one reviewable PR**? → default single
2. Draw dependency layers — can each layer CI-green on its base?
3. Estimate reviewer load — split only if single PR hurts review quality
4. Plan bookmark names + task map entries for each layer
5. Confirm **not** mixing unrelated work into the stack
6. Apply [pre-commit.md](pre-commit.md) per workspace before commits on each layer

## Anti-patterns

- Stacking to hide a large PR without real layer boundaries
- Upper PR based on `main` while depending on unmerged lower work (huge diff)
- One stack for two epics
- Splitting only by file count, not by concern or dependency
- Force-pushing upper layers in Phase 2 after review started
