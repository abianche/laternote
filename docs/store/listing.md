# Store listing

The Google Play listing is in `android/fastlane/metadata/android/`, one folder per language, and is uploaded [with fastlane](../environments.md#play-store-listing). The App Store one is in `ios/fastlane/`, also uploaded [with fastlane](../environments.md#app-store-listing), and shares its description with Play.

Both share the privacy policy URL, https://althenos.com/laternote/privacy/.

## App Store header and search results

`app-store-header.png` (5244×2950) and `app-store-search.png` (3840×2560): the product page header and search results art in App Store Connect, both languages, uploaded [with the `art` lane](../environments.md#app-store-listing). RGB PNG without alpha, painted by `tool/branding/` ([how](../../assets/branding/README.md)). The App Store crops them per device and orientation, so the content stays small and centred; check it with Preview in App Store Connect.

## Screenshots

App Store screenshots are `ios/fastlane/screenshots/<language>/<size>-<screen>.png`, Play ones in `images/` in each language's metadata folder. RGB PNG without alpha, taken with sample letters.

In store order:

| Screen      | Shows                                                                                               |
| ----------- | --------------------------------------------------------------------------------------------------- |
| `1-reply`   | An opened letter with its place, and the reply to it                                                |
| `2-sealed`  | Letters on the thread of time, with different waits; on tablets also the "open when…" ones above it |
| `3-inbox`   | The quilt of read letters, by year written; on tablets also a new letter above it                   |
| `4-compose` | A draft with a place, and a voice message being recorded                                            |
| `5-date`    | The tape measure that chooses when the draft opens                                                  |
| `6-seal`    | The draft read back, with the needle partway through sewing it shut                                 |
| `7-capsule` | An opened guest-book capsule, with its letters by who wrote them                                    |
| `8-dark`    | A sealed letter's details with its scarf, over the Sealed tab, in dark mode                         |

The first three are what the App Store shows in search, so they show what the app is for; the next three show how a letter is made.

Eight is the most Google Play takes per device type.

| Size or folder         | Size in pixels | Store slot              |
| ---------------------- | -------------- | ----------------------- |
| `iphone-6.3`           | 1206×2622      | iPhone (required)       |
| `iphone-6.9`           | 1320×2868      | iPhone, larger display  |
| `ipad-13`              | 2064×2752      | iPad 13-inch (required) |
| `phoneScreenshots`     | 1080×1920      | Phone                   |
| `sevenInchScreenshots` | 1440×2560      | 7-inch tablet           |
| `tenInchScreenshots`   | 1800×3200      | 10-inch tablet          |

Retake all 96 when these screens change, with one command from the repo root:

```sh
dart run tool/screenshots/capture.dart
```

Add `ios` or `android` to retake only that platform's; `bundle exec fastlane screenshots` in `ios/` or `android/` does the same. It creates its own simulators and emulator, removes them afterwards and overwrites the files above, deleting any left from a renamed or dropped screen. It needs macOS with Xcode's iOS simulators, and the Android SDK with its command-line tools and the `system-images;android-36;google_apis;arm64-v8a` image. Sample letters are in `tool/screenshots/sample_app.dart`, sizes and simulator types in `tool/screenshots/devices.dart`.

Check the sizes against [Apple's](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) and [Google's](https://support.google.com/googleplay/android-developer/answer/9866151) current requirements.
