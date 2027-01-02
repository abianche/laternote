# Fastlane lanes

The lanes are defined in [android/fastlane/Fastfile](android/fastlane/Fastfile) and [ios/fastlane/Fastfile](ios/fastlane/Fastfile). Update this file when they change.

## Public lanes

| Stage | Android lane | iOS lane | Same? |
|---|---|---|---|
| Retake store screenshots | `screenshots` | `screenshots` | ✅ **Same**: same script, different platform argument |
| Upload store listing | `listing`: text, images, screenshots | `listing`: text, screenshots, category, age rating | ✅ **Same job**; iOS refuses if a version is already submitted |
| Upload header and search art | none (`listing` uploads the feature graphic) | `art` | ❌ iOS only |
| Build, upload to testers, tag the commit | `alpha`: Play closed testing | `beta`: TestFlight | ✅ **Same job, different name** |
| Give that build to wider testers, no rebuild | `beta`: promotes closed to open testing | `external`: sends to the "Close friends" TestFlight group | 🟡 **Closest match**: Play open testing is public, "Close friends" is one group |
| Send to production | `production`: promotes open testing to everyone | `submit`: sends the build to App Review | 🟡 **Partial**: `production` covers `submit` and `release` in one step |
| Release after approval | none (part of `production`) | `release` | 🟡 See above |
| Cancel a review | none | `withdraw` | ❌ iOS only |

**Watch out for `beta`:** on iOS it builds and uploads a new build; on Android it only promotes the one already in closed testing. The iOS equivalent of Android's `beta` is `external`.

## Order of a full release

**Before you start, for both platforms:**

1. Raise the build number in `pubspec.yaml`.
2. Write the release notes, in English and Italian, named after the build number:
   - Android: `android/fastlane/metadata/android/<language>/changelogs/<build>.txt`
   - iOS: `ios/fastlane/release_notes/<language>/<build>.txt`
3. Merge to `main` and run the lanes from a clean, up-to-date `main`.

**Then run the lanes in order:**

| Step | Android (from `android/`) | iOS (from `ios/`) | When |
|---|---|---|---|
| 1. Build and send to testers | `alpha` | `beta` | Always |
| 2. Give it to wider testers | `beta` | `external` | Android: always. iOS: optional |
| 3. Update the store page | `listing` | `listing`, `art` | Only if it changed (see below) |
| 4. Send to production | `production` | `submit` | Always |
| 5. Release once Apple approves | none | `release` | iOS only |

**Did the store page change?** The stores keep it between releases, so usually skip step 3.

| What changed | Android | iOS |
|---|---|---|
| Nothing, or only the release notes | skip | skip |
| Name, description or other text | `listing` | skip: `submit` sends it |
| How the app looks in the screenshots | `screenshots`, then `listing` | `screenshots`, then `listing` |
| Icon or feature graphic on the Play page | `listing` | n/a |
| Age rating | n/a | `listing` |
| Header or search art | n/a | `art` |
| First release ever | `listing` | `listing` and `art` |

On iOS, step 3 must come before `submit`: `listing` and `art` refuse to run once a version is submitted. On Android, `listing` can run at any time after the first `alpha`.

## Private helper lanes

Called by other lanes, not run directly.

| Helper | Android | iOS | Same? |
|---|---|---|---|
| Stop if the build is already tagged | `ensure_new_tag` | `ensure_new_tag` | ✅ **Identical code**; tags end in `-android` or `-ios` |
| Tag the commit and push the tag | `tag_upload` | `tag_upload` | ✅ **Same**, apart from the platform name |
| Require release notes | `ensure_release_notes` | none (the `release_notes` Ruby method does it) | 🟡 Same check, done differently |
| Promote between tracks | `promote` | none | ❌ Android only |
| Stop if a version is already submitted | none | `ensure_no_submitted_version` | ❌ iOS only |
