# jj-spr (Optional — Not the Default Two-Phase Workflow)

[jj-spr (Super Pull Requests)](https://jennings.io/jj-spr/) is a **separate** model from [two-phase-pr.md](two-phase-pr.md).

| | Two-phase plain jj (default) | jj-spr |
|---|------------------------------|--------|
| Draft phase | Squash locally, real commits on GitHub | N/A — spr manages shadow branch |
| Review phase | Stack real commits on GitHub | Append shadow commits via `jj spr diff` |
| Local during review | Separate `jj commit` per fix | Single change, `jj squash` updates |
| Merge result | Branch commits as merged | One squashed commit on main |

Use jj-spr **only when the user explicitly asks** for amend-local / shadow-GitHub history. Do not suggest it as the default for Draft → review-request workflows.

## When jj-spr Might Fit

- Team wants **one local change** but **append-only GitHub diffs** without maintaining Phase 2 commit discipline manually
- Willing to install `jj-spr` and accept shadow review commits discarded at land

## Minimal spr Lifecycle

```bash
jj new main@origin
jj describe -m "Add feature X"
jj new
jj spr diff

# review updates
jj squash
jj spr diff -m "fix: null check on token parse"

jj spr land -r @-
jj git fetch && jj rebase -r @ -d main@origin
```

See [jj-spr docs](https://jennings.io/jj-spr/) for stacked PRs and land/rebase edge cases.
