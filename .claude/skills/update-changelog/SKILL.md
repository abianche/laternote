---
name: update-changelog
description: Update CHANGELOG.md with the user-visible changes merged since the last release. Use when asked to update, write or prepare the changelog or release notes.
argument-hint: "[release]"
---

# Update the changelog

`CHANGELOG.md` follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Read it first and match its tone.

Argument, default none:

- none: add the new changes under `## Unreleased` at the top, creating that heading if missing.
- `release`: also turn `## Unreleased` into the release heading for the version in `pubspec.yaml`.

This is a local change only: no GitHub issue, no branch, no commit, no PR.

## Steps

1. Find the last release: the newest `<version>+<build>-android` / `-ios` tag (`git tag --sort=-creatordate`).
2. List what was merged since: `git log <tag>..HEAD --merges --oneline`. For each, read its issue (`gh issue view <n>`) to understand the change from the user's side.
3. Keep only what a user of the app would notice. Skip chores, docs, CI, tests, refactors and anything already listed.
4. Write one short line per change, in plain words for users, under `### Added`, `### Changed`, `### Fixed` or `### Removed` (in that order, only the ones used). No issue numbers, no technical terms, no app internals.
5. With `release`:
   - Heading: `## [<x.y.z>] - <date>`, version from `pubspec.yaml`.
   - The date and link are those of the newer of the version's two tags. If a tag exists, use its date and add `[<x.y.z>]: https://github.com/abianche/laternote/releases/tag/<x.y.z>%2B<build>-<platform>` at the bottom, above the older links. If no tag exists yet, ask the user for the date and which platform is tagged.
6. Change nothing else in the file. Show the user the new section. Leave committing to the user.
7. End with a one-line commit message in a code block, ready to copy, e.g. `docs(changelog): add unreleased changes` or, with `release`, `docs(changelog): release 1.2.1`.
