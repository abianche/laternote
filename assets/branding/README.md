# Branding

Source art for the launcher icons and launch screen, painted by `tool/branding/`. Not bundled in the app. The same tool paints the Google Play icon (512×512) and feature graphic (1024×500, no alpha), the same for every language, in `android/fastlane/metadata/android/*/images/`, and the [App Store art](../../docs/store/listing.md#app-store-header-and-search-results).

To regenerate after changing the art:

```sh
flutter test tool/branding/render_test.dart   # writes the PNGs here and the store art
dart run flutter_launcher_icons               # per-flavor icons
dart run flutter_native_splash:create         # launch screen
git checkout ios/Runner/Info.plist            # the splash tool reformats it and adds a default key
```

Each flavor has an iOS dark icon (`icon-<flavor>-dark.png`, also used for the tinted one) and an Android monochrome layer for themed icons (`icon-<flavor>-monochrome.png`).

iOS build configurations pick their icon set via `ASSETCATALOG_COMPILER_APPICON_NAME` (`AppIcon-development` / `AppIcon-production`).
