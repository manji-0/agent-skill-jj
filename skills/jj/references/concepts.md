# jj Concepts for PR Work

## Changes vs Git Commits

- Every **change** has a stable **change ID** (e.g. `qpvuntsm`) that survives rebase.
- **Commit identity** (hash) changes when content or parents change.
- The **working copy** is always a change; it is often empty after `jj commit`.

## `@` and `@-`

| Symbol | Meaning |
|--------|---------|
| `@` | Current working-copy change (where edits land) |
| `@-` | Parent of `@` (often the last finished change) |

After `jj commit`:

- Committed work moves to `@-`
- `@` becomes a new empty change on top

Bookmark tip for a finished stack: point at `@-`, not empty `@`.

## Bookmarks vs Git Branches

Bookmarks are jj's branch names. They map to git branches when using `jj git push`.

**Critical difference from git:** bookmarks **do not move automatically** when you create new changes. After each `jj commit` that should update the PR branch:

```bash
jj bookmark move MY-BOOKMARK --to @-
# or: jj bookmark set MY-BOOKMARK -r @-
```

Track a bookmark for push:

```bash
jj bookmark track MY-BOOKMARK
```

## Common Commands

| Intent | Command |
|--------|---------|
| Start work from main | `jj new main@origin` |
| Finish change, start next | `jj commit -m '...'` |
| Edit message only | `jj describe -m '...'` or `jj describe -r REV` |
| Move changes into parent | `jj squash` |
| Move changes into arbitrary rev | `jj squash --into REV` |
| Split a change | `jj split` |
| Rebase branch | `jj rebase -b BOOKMARK -d main@origin` |
| Fetch remotes | `jj git fetch` |

## Revset Cheat Sheet

| Expression | Meaning |
|------------|---------|
| `BOOKMARK-` | Parent of bookmark tip (note trailing `-`) |
| `main@origin` | Remote main bookmark |
| `main@origin..@` | Ancestors of `@` not on remote main |
| `bookmarks() & ~remote_bookmarks()` | Local-only bookmarks |

The trailing `-` in `your-feature-` is revset syntax, not a typo.
