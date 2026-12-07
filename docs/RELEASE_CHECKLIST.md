# Release checklist

Do the steps in order. Fix this file in a PR whenever a release shows it is wrong or missing something.

## Android

### 1. Version bump

- [ ] Set `version:` in `pubspec.yaml` ([scheme](environments.md#versioning)) and merge it through its own issue and PR. The first release is already `1.0.0+2`.
- [ ] The build number has never been uploaded to a store.
- [ ] The same PR adds the release notes for that build number in English and Italian ([where](environments.md#upload-with-fastlane)).

### 2. Signed build

- [ ] `git switch main && git pull`; `git status` is clean and CI is green on that commit.
- [ ] Note the commit (`git rev-parse HEAD`); it is the one to tag.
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
  cd android && fastlane listing
  ```

- [ ] Contact email, category and privacy policy URL are set, and the URL loads.
- [ ] Data safety matches [privacy-forms.md](store/privacy-forms.md), and the release manifest still has only the permissions listed there:

  ```sh
  grep uses-permission -A1 build/app/intermediates/merged_manifests/productionRelease/processProductionReleaseManifest/AndroidManifest.xml
  ```

- [ ] The other "App content" declarations (ads, app access, content rating, target audience and any new ones) are complete.
- [ ] The build meets Play's [target API level](https://support.google.com/googleplay/android-developer/answer/11926878).

### 4. Submission

- [ ] Upload the AAB and its release notes to closed testing ([setup](environments.md#upload-with-fastlane)):

  ```sh
  cd android && fastlane alpha
  ```

- [ ] Install it from Play on a device and check: compose, seal, the notification (also after a reboot), opening a message, export and import, and the app in Italian. For an update, install over the previous release and check that its messages are still there.
- [ ] Personal developer accounts created after 13 November 2023, first release only: run a [closed test](https://support.google.com/googleplay/android-developer/answer/14151465) with at least 12 testers opted in for 14 days in a row, then apply for production access.
- [ ] Promote the same build to production and send it for review.
- [ ] After approval, install the production release from Play.

If any build is rejected or needs a fix after upload, start again from step 1 with a new build number.

### 5. Tagging

- [ ] Tag the commit from step 2 as `v` plus the `pubspec.yaml` version, and push the tag:

  ```sh
  git tag -a v1.0.0+2 <commit> -m "Laternote 1.0.0+2"
  git push origin v1.0.0+2
  ```

## iOS

Follows Flutter's [iOS release guide](https://docs.flutter.dev/deployment/ios). Needs Xcode signed in to the team ([setup](environments.md#release-signing-1)).

### 1. Version bump

- [ ] Set `version:` in `pubspec.yaml` ([scheme](environments.md#versioning)) and merge it through its own issue and PR.
- [ ] The build number has never been uploaded to App Store Connect.

### 2. Signed build

- [ ] `git switch main && git pull`; `git status` is clean and CI is green on that commit.
- [ ] Note the commit (`git rev-parse HEAD`); it is the one to tag.
- [ ] Build:

  ```sh
  flutter clean && flutter pub get && flutter build ipa --flavor production
  ```

- [ ] Verify `build/ios/ipa/DistributionSummary.plist` ([how](environments.md#release-signing-1)).

### 3. Listing and screenshots

- [ ] First release only: the App ID `com.althenos.laternote` exists (Xcode registers it) and an App Store Connect app record uses it, with the Apple name from [listing.md](store/listing.md), primary language English and SKU `laternote`.
- [ ] Name, subtitle, promotional text, keywords and description in English and Italian match [listing.md](store/listing.md), and the text still matches the app.
- [ ] The header and search results art from [listing.md](store/listing.md#app-store-header-and-search-results) is uploaded, and Preview shows the envelope and wordmark in view.
- [ ] iPhone 6.9″/6.3″ and iPad 13″ screenshots from `docs/store/screenshots/ios/` are uploaded for both languages. Retake them if those screens changed.
- [ ] Support URL, privacy policy URL, category, copyright and age rating are set, and the URLs load.
- [ ] App Privacy matches [privacy-forms.md](store/privacy-forms.md).
- [ ] Pricing and Availability are set. The China mainland security assessment is "No": the app has no messaging between people and no AI-generated content.

### 4. Submission

- [ ] Upload `build/ios/ipa/laternote.ipa` with [Transporter](https://apps.apple.com/app/transporter/id1450874784) and wait for it to finish processing in App Store Connect.
- [ ] The build needs no export compliance answer: `ITSAppUsesNonExemptEncryption` is `false` in `Info.plist`, since the app uses only the encryption built into iOS (Keychain). Revisit it if that changes.
- [ ] Install it from TestFlight (internal testing) on a device and check: compose, seal, the notification (also after a restart), opening a message, export and import, and the app in Italian. For an update, install over the previous release and check that its messages are still there.
- [ ] Select the build in the version, add "What's New" in English and Italian (not on the first release), and submit for review with manual release.
- [ ] After approval, release it and install the App Store version.

If any build is rejected or needs a fix after upload, start again from step 1 with a new build number.

### 5. Tagging

- [ ] Tag the commit from step 2 as `v` plus the `pubspec.yaml` version, and push the tag. If Android shipped the same version, the tag already exists.
