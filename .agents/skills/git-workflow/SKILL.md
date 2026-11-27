---
name: git-workflow
description: Use when committing, branching, pushing, opening a pull request, or reverting in this project. Covers conventional commit messages, the gdStyle pre-commit hook, and PR conventions.
---

# Git workflow

History should make any change easy to find and revert: one logical change per commit,
one topic per pull request.

## Setup

Run these once per clone:

- `git config core.hooksPath .githooks` turns on the pre-commit hook.
- Install the [gdstyle v0.5.0 binary](https://github.com/atelico/gdstyle/releases/tag/v0.5.0) somewhere on `PATH`, such as `~/.local/bin`. The hook needs it.

## Before committing

1. Read `git status` and `git diff`. Do not sweep in unrelated changes; stage explicit paths rather than using `git add -A`.
2. If the work is on `main`, create a branch first, named `<type>/<short-description>`, such as `feat/magnet-falloff`. Do not commit to `main` directly.
3. Run `gdstyle fmt --check` and `gdstyle check --max-warnings 0`; use `gdstyle fmt --diff` to review formatting differences. Review formatter changes: it can move a `##` script description away from the top of the file. The pre-commit hook runs the same two checks, so a commit that lands has passed them; don't report them as passing in summaries or pull requests.
4. Run checks appropriate to the change. Regression scripts live under `tests/`, mirroring the source tree. Run them with `scripts/test.sh` (all) or `scripts/test.sh <test.gd> ...` (only those), not with a bare `godot --script`: Godot exits 0 when a test or its dependencies fail to compile, and the runner catches that. Consult `physics.md` and `environment/rope/README.md` for coverage.

Fix problems instead of hiding them. Never use `git commit --no-verify` or relax `gdstyle.toml` to make checks pass. Keep any necessary suppression rule-specific and explain why the flagged code is intentional, as described in `CONTRIBUTING.md`.

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org):

```
<type>(<optional scope>): <imperative summary, under 72 characters>

<optional body: why the change was made, not what the diff shows>
```

See `CONTRIBUTING.md` for the full type table. Common types: `feat`, `fix`, `refactor`, `perf`, `style`, `test`, `docs`, `build`, `ci`, `chore`, `revert`. Scopes name the area touched, such as `feat(magnet): add falloff curve`. Mark breaking changes with `!` after the type or scope and a `BREAKING CHANGE:` footer.

Split a commit if its summary needs "and". Keep scene, script, and resource changes that depend on each other in the same commit, so that every commit runs.

## Pull requests

Only push or open a pull request when the user asks.

1. `git push -u origin <branch>`
2. `gh pr create --base main --title "<conventional commit summary>" --body "<body>"`

The title follows the same format as a commit message, because it becomes the commit on `main` after a squash merge. The body covers:

- **What and why:** the change and its reason.
- **Testing:** what was run and the result, including anything checked by hand or not checked. Leave out gdStyle formatting and lint: the pre-commit hook already enforces them on every commit, so reporting them adds nothing.
- **Notes:** risks and follow-ups, if any.

Prefer squash merging. Do not merge unless the user asks.

## Reverting

- Use `git revert <sha>` for anything already pushed, and use a `revert: <summary>` subject while preserving the reverted commit reference in the body.
- Do not rewrite shared history. Never force-push `main`.
- Use `git log --oneline --grep='^feat'` or `git log -- <path>` to find the commit to revert.
