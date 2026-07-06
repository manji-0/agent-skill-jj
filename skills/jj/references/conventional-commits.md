# Conventional Commits

All `jj describe` / `jj commit -m` messages **must** follow [Conventional Commits v1.0.0](https://www.conventionalcommits.org/en/v1.0.0/).

Subject and body language follow **repo convention** (many teams use Japanese for the description; types/scopes stay ASCII).

## Format

```text
<type>(<scope>): <subject>          ← required (subject line)

<body>                               ← optional; What + Why
<blank line>
<footer>                             ← optional; BREAKING CHANGE, refs
```

Rules:

| Part | Rule |
|------|------|
| **type** | Lowercase; required |
| **scope** | Lowercase; optional but **required when repo is a monorepo** with package boundaries |
| **subject** | Imperative mood; no trailing period; ≤ ~72 chars; states **What** |
| **body** | Explains **Why**; wrap at ~72 chars; separate from subject with blank line |
| **footer** | `BREAKING CHANGE: <description>` or `BREAKING CHANGE: <description>` after blank line |

## Types

| type | Use when |
|------|----------|
| `feat` | New user-visible behavior or API |
| `fix` | Bug fix |
| `refactor` | Code change that neither fixes a bug nor adds a feature |
| `perf` | Performance improvement |
| `test` | Tests only |
| `docs` | Documentation only |
| `style` | Formatting, whitespace; no logic change |
| `build` | Build system, dependencies |
| `ci` | CI config, workflows |
| `chore` | Maintenance not covered above (tooling, misc) |

Pick the **most specific** type. Do not use `feat` for refactors or `fix` for typos in comments (`docs` / `style`).

## Scope

Use when the change is confined to one area. In monorepos, scope is **mandatory** for code changes.

| Scope pattern | Example |
|---------------|---------|
| Service / package | `feat(api):`, `fix(web):`, `refactor(worker):` |
| Nested module | `fix(libs/cache):`, `feat(api/handlers):` |
| Docs artifact | `docs(prd):`, `docs(adr):`, `docs(runbook):` |

Omit scope only for repo-wide changes (root CI, shared config) — use `ci:` or `chore:` without scope.

## Breaking Changes

Either:

```text
feat(api)!: remove legacy token endpoint
```

or footer:

```text
feat(api): replace token endpoint with OAuth2 flow

BREAKING CHANGE: /v1/token removed; clients must use /v2/oauth/token.
```

## What + Why (Required Content)

Every commit must make sense **without** PR context:

- **Subject (What):** concrete change — not process ("address review", "fix PR comments")
- **Body (Why):** motivation, trade-off, or bug impact — omit only if subject is fully self-explanatory

### Good

```text
fix(api): reject expired refresh tokens at validation

Expired tokens were accepted when clock skew exceeded 30s, allowing
session reuse after logout. Enforce exp claim with 0s leeway.
```

```text
feat(web): add rate-limit banner on 429 responses

Users saw a blank screen on throttle; surface retry-after from API.
```

```text
docs(adr): record decision to drop sync export path

Async export avoids Lambda timeout on large tenants; sync path removed in Q3.
```

### Bad

```text
fix: review comments
fix(api): address feedback
chore: PR review
feat(web): レビュー対応
fix: typo
```

Split logically different fixes into **separate commits**, even during review (Phase 2).

## Forbidden Patterns

Never use the **process** as the subject:

- `レビュー対応`, `指摘を反映`, `フィードバック対応`
- `address review`, `fix PR comments`, `review feedback`, `WIP`, `tmp`

Phase 2 review commits must still describe the **actual code change**.

## jj Usage

Single line:

```bash
jj commit -m 'fix(api): reject expired refresh tokens'
```

Subject + body (heredoc):

```bash
jj commit -m "$(cat <<'EOF'
fix(api): reject expired refresh tokens at validation

Expired tokens were accepted when clock skew exceeded 30s.
EOF
)"
```

Update message without new commit:

```bash
jj describe -r @- -m "$(cat <<'EOF'
fix(api): reject expired refresh tokens at validation

Expired tokens were accepted when clock skew exceeded 30s.
EOF
)"
```

Before `jj commit`, run [pre-commit.md](pre-commit.md) when hook config exists.

## PR Title vs Commits

- **Draft Phase 1:** squash until each commit in the stack is Conventional and reviewable.
- **PR title** on GitHub may match the primary `feat`/`fix` subject; commit history should stay consistent.
- **Phase 2:** each appended commit is its own Conventional message — do not reference review round numbers.

## Agent Checklist

1. Choose `type` + `scope` before writing subject.
2. Subject = What; body = Why (unless obvious).
3. No process/trigger wording.
4. Separate unrelated changes → separate commits.
5. Breaking change → `!` or `BREAKING CHANGE:` footer.
6. Run `prek` when configured, then `jj commit`.
