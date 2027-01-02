---
name: update-changelog
description: Update CHANGELOG.md with the user-visible changes merged since the last release. Use when asked to update, write or prepare the changelog or release notes.
---

# Update the changelog

`CHANGELOG.md` follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Read it first and match its tone.

Changes go under `## <x.y.z>`, the version name in `pubspec.yaml`: no "Unreleased" section or links. The heading becomes `## <x.y.z> - <date>` once the version is tagged, with the date of the newer of its tags.

This is a local change only: no GitHub issue, no branch, no commit, no PR.

## Steps

1. Find the last release: the newest `<version>+<build>-android` / `-ios` tag (`git tag --sort=-creatordate`).
2. List what was merged since: `git log <tag>..HEAD --merges --oneline`. For each, read its issue (`gh issue view <n>`) to understand the change from the user's side.
3. Keep only what a user of the app would notice. Skip chores, docs, CI, tests, refactors and anything already listed.
4. Write one short line per change, in plain words for users, under the version's heading (create it above the older ones if missing), in `### Added`, `### Changed`, `### Fixed` or `### Removed` (in that order, only the ones used). No issue numbers, no technical terms, no app internals.
5. Add the date to any tagged version's heading that lacks it. Change nothing else in the file. Show the user the new section. Leave committing to the user.
6. End with a one-line commit message in a code block, ready to copy, e.g. `docs(changelog): add 1.2.1 changes`.
