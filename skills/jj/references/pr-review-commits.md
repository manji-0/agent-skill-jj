# Stack Review Commits (Phase 2)

Run inside a **task workspace**. Commit format: [conventional-commits.md](conventional-commits.md).

For Draft-phase squash and the full lifecycle, see [two-phase-pr.md](two-phase-pr.md).

## Each Review Round

```bash
jj new my-feature

# Apply feedback
jj diff
jj commit -m 'fix(api): reject expired refresh tokens at validation'

jj bookmark move my-feature --to @-
jj git push
```

GitHub shows the new commit at the branch tip. Reviewers diff against the previous push.

### Multiple logical fixes in one round

```bash
jj new my-feature
# ... first fix ...
jj commit -m 'fix(api): handle null input in rate limiter'
# ... second fix ...
jj commit -m 'test(api): add regression for null input'
jj bookmark move my-feature --to @-
jj git push
```

### After push

1. Reply to review threads with the commit hash (`jj log -r @-`).
2. Re-request review when all responses are done.

## Do Not (Phase 2)

- `jj squash` into commits that were already in the reviewed baseline
- Force push (`jj git push` after rewriting old revisions)
- Process-only subjects — see [conventional-commits.md](conventional-commits.md)

## Official jj Reference

[Addressing review comments — Adding new commits](https://docs.jj-vcs.dev/latest/github/#adding-new-commits)
