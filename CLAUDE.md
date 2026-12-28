# Laternote

Local-only Flutter app (no backend). Read `docs/ARCHITECTURE.md` before any task.

Areas of the code (e.g. `lib/features/<feature>/`) can have their own `CLAUDE.md` describing their flows, rules and reasons. Read it before changing that area, and update it in the same PR when behaviour changes. It describes the current code, not requirements: an issue may change what it says. The `docs-map` skill writes and checks them.

## Rules

- **No fallbacks or backward compatibility, ever.** Laternote is a new app with no legacy users, data, or APIs to support. Use only the current recommended approach for every library and service. Do not add fallback code paths, legacy aliases, deprecated options, compatibility shims, or migration code for old formats. When something changes, replace it outright. The one exception is the drift schema (below).

## Workflow

- Every piece of work starts from a GitHub issue. No issue, no code.
- One issue = one branch = one PR. Branch name: `<type>/<issue#>-<short-slug>` (e.g. `feat/12-login-screen`).
- PR description must contain `Closes #<issue>`.
- `main` changes only through a PR, releases included, merged with a merge commit.
- Only the human merges. Bots never merge, force-push to `main`, or close issues by hand.

## Setup

In a fresh checkout or worktree: `flutter pub get --enforce-lockfile`. After changing annotated code or drift tables: `dart run build_runner build -d`.

## Parallel work

- One worktree per issue (`claude --worktree <name>`); never two agents in one checkout.
- Never two `db` issues at once: both would take the same `schemaVersion`. Merge one before starting the other.
- Adding the `ai-ready` label to an issue starts the engineer on GitHub (`.github/workflows/agent.yml`). `ai-in-progress` means it is being worked on or has a PR to review: leave that issue alone.

## Definition of done

1. `dart format .` leaves no changes
2. `flutter analyze` reports zero issues
3. `flutter test` passes
4. New logic has tests; every acceptance criterion in the issue is met
5. CI is green on the PR

## Hard rules

- Never commit secrets or signing material.
- The database schema is defined only in drift tables; no raw SQL outside drift.
- Letters live only on the user's device, so a schema change must never lose them: every change bumps drift's `schemaVersion` and ships a migration with a test against the schema snapshots (see `docs/ARCHITECTURE.md` › Storage).
- New pub packages must be justified in the PR description.
- Don't touch code unrelated to the current issue.

## Keep it short

Usage is limited. Write short issues, PR descriptions and review comments. No restating the diff, no filler.
In chat, write issues and PRs as full links: [#73](https://github.com/abianche/laternote/issues/73), [PR #77](https://github.com/abianche/laternote/pull/77). Never a bare `#73`.