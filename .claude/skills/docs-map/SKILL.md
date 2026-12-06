---
name: docs-map
description: Write, refresh or check Laternote's per-area CLAUDE.md docs and the index in docs/ARCHITECTURE.md. Use when asked to document the codebase, map the architecture, write or refresh area docs, or check that docs match the code.
argument-hint: "[check] [<area path>]"
---

# Map the codebase into area docs

Knowledge about the code lives in two layers:

- `docs/ARCHITECTURE.md`: app-wide only. Stack, folder structure, app rules, cross-cutting topics (localization, look and feel, storage and migrations, privacy, environments), the decisions log, and an **Areas** index linking every area doc.
- `<area>/CLAUDE.md`: one per area with real logic. Claude Code loads it when working in that folder; humans read it on GitHub.

Arguments, default none:

- none: write or refresh every area doc and the index.
- `<area path>` (e.g. `lib/features/messages`): only that area.
- `check`: change nothing; report where docs and code disagree.

This runs under an issue like any other work (see `CLAUDE.md`).

## What is an area

A folder whose logic needs explaining: each `lib/features/<feature>/`, plus `lib/app/`, `lib/core/`, `lib/core/ui/` and non-app code such as `tool/` packages. Not `data/`/`application/`/`presentation/` subfolders, generated code, `lib/l10n/`, or folders that only hold trivial code. Prefer fewer, fuller docs over many thin ones.

## Area doc format

Title `# <Area name>`, then a one-paragraph summary of what the area does for the user or the app and what it owns, then these sections in order (drop empty ones):

- `## Flows`: the main paths through the code, as short numbered steps naming the repository, notifier or screen. E.g. seal: validate time → insert letter → schedule notification → delete draft.
- `## Rules and edge cases`: invariants, failure handling, non-obvious behaviour. E.g. "Once the insert succeeds the letter counts as sealed, even if deleting the draft fails."
- `## Why`: reasons behind choices that aren't app-wide decisions; link to the `ARCHITECTURE.md` decisions log for those.
- `## Related`: links to area docs this one depends on or is used by.

Short and factual, same tone as `ARCHITECTURE.md`.

## Rules for the content

- Describe behaviour and reasons, not inventory: no lists of files, classes or functions. Name a class only where a flow or rule needs it.
- Every statement must be true of the current code. Read the code; don't copy from other docs without checking.
- Each fact lives in one place. App-wide rules stay in `ARCHITECTURE.md`; area detail moves to the area doc, and `ARCHITECTURE.md` links to it.
- No history ("used to", "was changed in #N"). That's what git and the decisions log are for.

## Steps (write or refresh)

1. Read `CLAUDE.md`, `docs/ARCHITECTURE.md` and the existing area docs.
2. List the areas (`find lib tool -type d`, skipping generated and build output). Say which you'll document and why, and which you skip.
3. For each area: read its code and tests, then write or update its `CLAUDE.md` in the area doc format. Tests are the best source for edge cases.
4. Move area-specific detail out of `ARCHITECTURE.md` into the area docs, keeping every fact. Then make sure `ARCHITECTURE.md` has an `## Areas` section with one line per area: link and a short summary.
5. Reply with the areas written, changed or skipped, and any code behaviour that surprised you or looks like a bug (don't fix it).

## Steps (check)

1. For each area doc (or the one given), read it and the area's code.
2. Report each statement the code contradicts, behaviour the doc misses, and areas with no doc, as `<doc>:<line>: <problem>`. Change nothing.
