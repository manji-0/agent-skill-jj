# Recommended jj Config

Add to `~/.config/jj/config.toml` or repo `.jj/repo/config.toml`.

## Move Nearest Bookmark After Commit

Bookmarks do not auto-advance. This alias moves bookmarks pointing at ancestors of `@` to `@-`:

```toml
[aliases]
tug = ["bookmark", "move", "--from", "heads(::@)", "--to", "@-"]
```

Workflow (Phase 2 — append push):

```bash
jj commit -m 'fix(api): clear what and why'   # see conventional-commits.md for full format
jj tug
jj git push
```

In **Phase 1 (Draft)**, use `tug` after squash/rebase as well; force push to remote is expected when history was rewritten.

## Bookmark Shortcuts

jj ships `jj b` as alias for `jj bookmark`:

```bash
jj b c my-feature -r @-    # create
jj b m my-feature --to @-  # move
jj b t my-feature          # track for push
jj b l                     # list
```

## Colocated Workspace

After `jj git init --colocate`, git HEAD is detached; use jj bookmarks as the source of truth. Every jj command syncs the colocated `.git` view.
