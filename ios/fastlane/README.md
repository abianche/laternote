fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## iOS

### ios screenshots

```sh
[bundle exec] fastlane ios screenshots
```

Retake the App Store screenshots

### ios beta

```sh
[bundle exec] fastlane ios beta
```

Build the production IPA, upload it and its release notes to TestFlight, and tag the commit

### ios listing

```sh
[bundle exec] fastlane ios listing
```

Upload the App Store listing: text and screenshots

### ios submit

```sh
[bundle exec] fastlane ios submit
```

Submit the TestFlight build for review with its text and release notes, optionally as a phased release (phased:true)

### ios withdraw

```sh
[bundle exec] fastlane ios withdraw
```

Take the submitted version out of review

### ios release

```sh
[bundle exec] fastlane ios release
```

Release the approved version on the App Store

### ios phase

```sh
[bundle exec] fastlane ios phase
```

Pause, resume or complete the phased release (to:pause, to:resume or to:complete)

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
