---
name: bump-version
description: Bump the Laternote app version in pubspec.yaml and put it on the release PR. Use when asked to bump, raise, set or update the app version or build number for a release.
argument-hint: "[major|minor|patch|build|<x.y.z>]"
---

# Bump the app version

`version:` in `pubspec.yaml` is the only source of the version, as `<MAJOR.MINOR.PATCH>+<build>` (see `docs/environments.md` › Versioning).

Argument (`$ARGUMENTS`), default `patch`:

- `major` / `minor` / `patch`: raise that part, reset the lower parts to 0.
- `build`: keep the version name.
- `x.y.z`: set the version name to exactly that. It must be higher than the current one.

The build number always goes up by exactly one, whatever the argument.

The change goes to `main` through the release PR (step 5), never as a direct commit.

## Steps

1. Read the current `version:` and compute the new one. Tell the user `old → new`.
2. Change only the `version:` line in `pubspec.yaml`. Nothing else.
3. Run `flutter pub get` and confirm `pubspec.lock` is unchanged.
4. Report `old → new`, and remind the user that a release needs release notes for the new build number, on Android and on iOS (see `docs/environments.md` › Upload with fastlane and › Upload to TestFlight). Don't tag; tagging is in `docs/RELEASE_CHECKLIST.md`.
5. Commit it as `chore(pubspec): bump version to <new>` on the release branch. If the current branch is not one, create the issue `Release <x.y.z>` (label `chore`), switch to `chore/<issue#>-release-<x.y.z>` from the latest `main`, push and open the PR with `Closes #<issue>`. The release notes go in the same PR. Never merge it.
