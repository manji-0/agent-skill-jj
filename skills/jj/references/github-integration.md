# jj + GitHub Integration

Work happens in **task workspaces**; run `jj git fetch` from main or any task ws. See [task-workspaces.md](task-workspaces.md).

## Clone and Remotes

```bash
jj git clone --remote upstream https://github.com/acme-corp/example-service
cd repo
jj git remote add origin git@github.com:you/repo-fork.git
jj git init --colocate    # if cloned with git first
jj-task repo init
```

Config for fork workflow:

```toml
[git]
fetch = "upstream"
push = "origin"
# or fetch both: fetch = ["upstream", "origin"]
```

## Update Local Main (No `git pull` Equivalent)

```bash
jj git fetch
jj rebase -b my-feature -d main@origin
```

For multiple local bookmarks, repeat `-b` per branch or pass multiple `-b` flags.

## Push

```bash
jj git push                          # tracked bookmarks
jj git push --bookmark my-feature    # explicit bookmark
jj git push --change @-              # auto-generate bookmark name (first push)
```

Force push happens automatically when jj rewrites bookmark targets.

## GitHub CLI

Non-colocated jj repos: gh may not find `.git`.

```bash
export GIT_DIR=$(jj git root)
gh pr create ...
```

With direnv, add to `.envrc`:

```bash
export GIT_DIR=$(jj git root)
```

## Useful Revsets

```bash
# Local work not on any remote bookmark
jj log -r 'bookmarks() & ~(main | remote_bookmarks())'

# Your local-only bookmarks
jj log -r 'mine() & bookmarks() & ~remote_bookmarks()'

# Stack above main not yet on remote
jj log -r 'remote_bookmarks()..@'
```

## GitLab Push Options

`jj git push -o merge_request.create ...` forwards push options to the remote (GitLab). See [jj GitHub/GitLab doc](https://docs.jj-vcs.dev/latest/github/).
