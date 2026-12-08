# Store listing

The Google Play listing is in `android/fastlane/metadata/android/`, one folder per language, and is uploaded [with fastlane](../environments.md#play-store-listing). This file holds the App Store listing, which shares its description with Play.

| Field               | Value                                   |
| ------------------- | --------------------------------------- |
| Privacy policy URL  | https://althenos.com/laternote/privacy/ |
| Support URL (Apple) | https://althenos.com/laternote/         |
| Copyright (Apple)   | 2026 Alessio Bianchetti                 |

## English

**Name** (max 30): Laternote – Time Capsule

**Subtitle** (max 30): Letters to your future self

**Promotional text** (max 170): Write today, open it later. Seal a letter to your future self and pick the day it opens. No account, and your words stay on your device.

**Keywords** (max 100 bytes): letter,future,self,journal,diary,memory,reflection,private,offline

**Description** (max 4000): [full_description.txt](../../android/fastlane/metadata/android/en-US/full_description.txt)

## Italiano

**Nome** (max 30): Laternote – Capsula del tempo

**Sottotitolo** (max 30): Lettere al te del futuro

**Testo promozionale** (max 170): Scrivi oggi, apri più avanti. Sigilla una lettera al te del futuro e scegli quando si aprirà. Senza account, le tue parole restano sul tuo dispositivo.

**Parole chiave** (max 100 byte): lettera,futuro,diario,ricordi,memoria,riflessione,privato,offline

**Descrizione** (max 4000): [full_description.txt](../../android/fastlane/metadata/android/it-IT/full_description.txt)

## App Store header and search results

`app-store-header.png` (5244×2950) and `app-store-search.png` (3840×2560): the product page header and search results art in App Store Connect, both languages. RGB PNG without alpha, painted by `tool/branding/` ([how](../../assets/branding/README.md)). The App Store crops them per device and orientation, so the content stays small and centred; check it with Preview in App Store Connect.

## Screenshots

App Store screenshots are in `screenshots/ios/<language>/<size>/`, Play ones in `images/` in each language's metadata folder. RGB PNG without alpha, taken with sample letters.

| Folder                 | Size in pixels | Store slot              |
| ---------------------- | -------------- | ----------------------- |
| `iphone-6.3`           | 1206×2622      | iPhone (required)       |
| `iphone-6.9`           | 1320×2868      | iPhone, larger display  |
| `ipad-13`              | 2064×2752      | iPad 13-inch (required) |
| `phoneScreenshots`     | 1080×1920      | Phone                   |
| `sevenInchScreenshots` | 1440×2560      | 7-inch tablet           |
| `tenInchScreenshots`   | 1800×3200      | 10-inch tablet          |

Retake all 48 when these screens change, with one command from the repo root:

```sh
dart run tool/screenshots/capture.dart
```

Add `ios` or `android` to retake only that platform's. It creates its own simulators and emulator, removes them afterwards and overwrites the files above. It needs macOS with Xcode's iOS simulators, and the Android SDK with its command-line tools and the `system-images;android-36;google_apis;arm64-v8a` image. Sample letters are in `tool/screenshots/sample_app.dart`, sizes and simulator types in `tool/screenshots/devices.dart`.

Check the sizes against [Apple's](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) and [Google's](https://support.google.com/googleplay/android-developer/answer/9866151) current requirements.
