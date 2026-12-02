---
name: bump-version
description: Bump the Laternote app version in pubspec.yaml through its own issue, branch and PR. Use when asked to bump, raise, set or update the app version or build number for a release.
argument-hint: "[major|minor|patch|build|<x.y.z>]"
---

# Bump the app version

`version:` in `pubspec.yaml` is the only source of the version, as `<MAJOR.MINOR.PATCH>+<build>` (see `docs/environments.md` › Versioning).

Argument (`$ARGUMENTS`), default `patch`:

- `major` / `minor` / `patch`: raise that part, reset the lower parts to 0.
- `build`: keep the version name.
- `x.y.z`: set the version name to exactly that. It must be higher than the current one.

The build number always goes up by exactly one, whatever the argument.

## Steps

1. Start from an up-to-date, clean `main`. Read the current `version:` and compute the new one. Tell the user `old → new`.
2. Create the issue: `gh issue create --title "chore: bump version to <new>" --body "Set \`version:\` in \`pubspec.yaml\` to \`<new>\`."`
3. Branch `chore/<issue#>-bump-version-<new name>`.
4. Change only the `version:` line in `pubspec.yaml`. Nothing else.
5. Run `flutter pub get` and confirm `pubspec.lock` is unchanged. Then `dart format .`, `flutter analyze`, `flutter test`.
6. Commit `chore: bump version to <new>`, push, and open the PR with body `Closes #<issue>`.
7. Reply with the issue and PR as full links. Don't merge and don't tag; tagging is in `docs/RELEASE_CHECKLIST.md`.
