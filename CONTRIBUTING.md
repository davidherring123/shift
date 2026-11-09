# Contributing to Shift

This covers commit messages, the gdStyle formatting and lint checks, and where the
git workflow lives. It applies to humans and agents alike.

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org):

```
<type>(<optional scope>): <imperative summary, under 72 characters>

<optional body: why the change was made, not what the diff shows>
```

| Type | Use for |
| --- | --- |
| `feat` | New gameplay or user-visible behavior |
| `fix` | Bug fixes |
| `refactor` | Code changes that keep behavior the same |
| `perf` | Performance improvements |
| `style` | Formatting only |
| `test` | Adding or changing tests |
| `docs` | Documentation |
| `build` | Add-ons, dependencies, and export settings |
| `ci` | CI configuration |
| `chore` | Other maintenance, such as tooling config |
| `revert` | Reverting an earlier commit |

Scopes name the area touched, such as `feat(magnet): add falloff curve`. Mark breaking
changes, such as save-format changes, with `!` after the type or scope and a
`BREAKING CHANGE:` footer.

Split a commit whose summary needs "and". Keep scene, script, and resource changes
that depend on each other in the same commit, so that every commit runs.

## Code style

GDScript is formatted and linted with [gdStyle](https://github.com/atelico/gdstyle)
v0.5.0. The configuration in `gdstyle.toml` is:

```toml
# gdstyle linter and formatter settings.
# See https://github.com/atelico/gdstyle for all options.

max_line_length = 100
use_tabs = true

# Third-party and generated code is not ours to lint.
exclude = [".godot", ".addons", "addons", "reports"]

# Per-rule severity overrides: "off", "warn", or "error".
[rules]
"quality/type-hint" = "warn"
"quality/no-debug-print" = "warn"
"quality/allocation-in-loop" = "off"
```

`type-hint` and `no-debug-print` are advisory rules, so the project opts them in as
warnings to catch missing type hints and leftover debug prints. `allocation-in-loop`
is off because it flags normal spawning code.

### Setup

Install the `gdstyle` v0.5.0 binary somewhere on `PATH`, such as `~/.local/bin`, and
enable the pre-commit hook:

```sh
git config core.hooksPath .githooks
```

The hook checks the staged versions of changed `.gd` files and fails the commit on
formatting or lint problems. It needs the standalone `gdstyle` binary on `PATH`, not
the Godot editor plugin.

### Running the checks

From the project root:

```sh
gdstyle fmt --diff    # see what the formatter would change
gdstyle fmt --check   # fail if any file needs formatting
gdstyle check --max-warnings 0
```

Review formatter changes before staging them: `fmt` can move a `##` script
description away from the top of a file. Fix problems instead of hiding them — do not
use broad suppressions or relax `gdstyle.toml` to make checks pass. A narrow,
rule-specific suppression is appropriate for intentional diagnostics, test frame
loops, or cohesive physics calculations; explain the reason beside it. Do not bypass
the hook with `git commit --no-verify`.

## Git workflow

Branching, pull requests, and reverting are covered in
`.agents/skills/git-workflow/SKILL.md`.
