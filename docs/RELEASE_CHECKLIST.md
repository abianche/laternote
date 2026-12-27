# Release checklist

Do the steps in order. Fix this file in a PR whenever a release shows it is wrong or missing something.

## Android

### 1. Version bump

- [ ] Set `version:` in `pubspec.yaml` ([scheme](environments.md#versioning)) and merge it through its own issue and PR. The first release is already `1.0.0+2`.
- [ ] The build number has never been uploaded to a store.
- [ ] The same PR adds the release notes for that build number in English and Italian ([where](environments.md#upload-with-fastlane)).

### 2. Signed build

- [ ] `git switch main && git pull`; `git status` is clean and CI is green on that commit.
- [ ] Note the commit (`git rev-parse HEAD`), to check the tag in step 5.
- [ ] `android/key.properties` points at the upload keystore ([setup](environments.md#release-signing)).
- [ ] Build:

  ```sh
  flutter clean && flutter pub get && flutter build appbundle --flavor production
  ```

- [ ] Verify the signature of `build/app/outputs/bundle/productionRelease/app-production-release.aab` ([how](environments.md#release-signing)).

### 3. Listing and screenshots

- [ ] The text and screenshots in `android/fastlane/metadata/android/` still match the app, in English and Italian. If not, change them through their own issue and PR ([sizes](store/listing.md#screenshots)).
- [ ] If the listing changed since the last upload, upload it ([setup](environments.md#play-store-listing)) and check both languages in Play Console. On the first release, do this after the closed testing upload in step 4:

  ```sh
  cd android && bundle exec fastlane listing
  ```

- [ ] Contact email, category and privacy policy URL are set, and the URL loads.
- [ ] Data safety matches [privacy-forms.md](store/privacy-forms.md), and the release manifest still has only the permissions listed there:

  ```sh
  grep uses-permission -A1 build/app/intermediates/merged_manifests/productionRelease/processProductionReleaseManifest/AndroidManifest.xml
  ```

- [ ] The other "App content" declarations (ads, app access, content rating, target audience and any new ones) are complete.
- [ ] The build meets Play's [target API level](https://support.google.com/googleplay/android-developer/answer/11926878).

### 4. Submission

- [ ] Upload the AAB and its release notes to closed testing, still on a clean `main` at the commit from step 2. The lane rebuilds the AAB from a clean tree ([setup](environments.md#upload-with-fastlane)):

  ```sh
  cd android && bundle exec fastlane alpha
  ```

- [ ] Install it from Play on a device and check: compose, seal, the notification (also after a reboot), opening a message, export and import, and the app in Italian. For an update, install over the previous release and check that its messages are still there.
- [ ] Personal developer accounts created after 13 November 2023, first release only: run a [closed test](https://support.google.com/googleplay/android-developer/answer/14151465) with at least 12 testers opted in for 14 days in a row, then apply for production access.
- [ ] Promote the same build to open testing ([how](environments.md#upload-with-fastlane)) and check the build and its release notes in Play Console:

  ```sh
  cd android && bundle exec fastlane beta
  ```

- [ ] Promote the same build to production, which also sends it for review ([how](environments.md#upload-with-fastlane)):

  ```sh
  cd android && bundle exec fastlane production
  ```

- [ ] After approval, install the production release from Play.

If any build is rejected or needs a fix after upload, start again from step 1 with a new build number.

### 5. Tagging

- [ ] The `alpha` lane tagged the commit from step 2 as `<version>+<build>-android` (e.g. `1.0.0+2-android`) and pushed the tag. If the upload worked but the tag is missing, use the `tag-android` skill, or `git push origin <tag>` if only the push failed.

## iOS

Follows Flutter's [iOS release guide](https://docs.flutter.dev/deployment/ios). Needs Xcode signed in to the team ([setup](environments.md#release-signing-1)).

### 1. Version bump

- [ ] Set `version:` in `pubspec.yaml` ([scheme](environments.md#versioning)) and merge it through its own issue and PR.
- [ ] The build number has never been uploaded to App Store Connect.
- [ ] The same PR adds the release notes for that build number in English and Italian ([where](environments.md#upload-to-testflight)).

### 2. Build and upload

- [ ] `git switch main && git pull`; `git status` is clean and CI is green on that commit.
- [ ] Note the commit (`git rev-parse HEAD`), to check the tag in step 5.
- [ ] First release only: the App ID `com.althenos.laternote` exists (Xcode registers it) and an App Store Connect app record uses it, with the name in `ios/fastlane/metadata/en-US/name.txt`, primary language English (U.S.) and SKU `laternote`.
- [ ] Build the IPA and upload it to TestFlight ([setup](environments.md#upload-to-testflight)):

  ```sh
  cd ios && bundle exec fastlane beta
  ```

- [ ] Verify `build/ios/ipa/DistributionSummary.plist` ([how](environments.md#release-signing-1)).

### 3. Listing and screenshots

- [ ] The text and screenshots in `ios/fastlane/` still match the app, in English and Italian. If not, change them through their own issue and PR ([sizes](store/listing.md#screenshots)).
- [ ] Before submitting for review, upload them ([setup](environments.md#app-store-listing)); the lane stops if a version is already submitted. Check both languages in App Store Connect:

  ```sh
  cd ios && bundle exec fastlane listing
  ```

- [ ] If the header or search results art from [listing.md](store/listing.md#app-store-header-and-search-results) changed, upload it with `bundle exec fastlane art`. Preview in App Store Connect shows the envelope and wordmark in view.
- [ ] The answers in `ios/fastlane/age_rating.json` still match the app; the support and privacy policy URLs load.
- [ ] App Privacy matches [privacy-forms.md](store/privacy-forms.md).
- [ ] Pricing and Availability are set. The China mainland security assessment is "No": the app has no messaging between people and no AI-generated content.

### 4. Submission

- [ ] The build needs no export compliance answer: `ITSAppUsesNonExemptEncryption` is `false` in `Info.plist`, since the app uses only the encryption built into iOS (Keychain). Revisit it if that changes.
- [ ] Install it from TestFlight (internal testing) on a device and check: compose, seal, the notification (also after a restart), opening a message, export and import, and the app in Italian. For an update, install over the previous release and check that its messages are still there.
- [ ] Optional: send the same build to the external testers ([how](environments.md#upload-to-testflight)):

  ```sh
  cd ios && bundle exec fastlane external
  ```

- [ ] Submit the build for review with its text, "What's New" and manual release ([how](environments.md#submit-and-release)):

  ```sh
  cd ios && bundle exec fastlane submit
  ```

- [ ] After approval, release it and install the App Store version:

  ```sh
  cd ios && bundle exec fastlane release
  ```


If any build is rejected or needs a fix after upload, start again from step 1 with a new build number.

### 5. Tagging

- [ ] The `beta` lane tagged the commit from step 2 as `<version>+<build>-ios` (e.g. `1.3.0+8-ios`) and pushed the tag. If the upload worked but the tag is missing, use the `tag-ios` skill, or `git push origin <tag>` if only the push failed. Each platform has its own tag, so a version shipped on Android still needs its iOS tag.
