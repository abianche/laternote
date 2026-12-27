fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## Android

### android screenshots

```sh
[bundle exec] fastlane android screenshots
```

Retake the Play store screenshots

### android alpha

```sh
[bundle exec] fastlane android alpha
```

Build the production bundle, upload it and its release notes to Play closed testing, and tag the commit

### android beta

```sh
[bundle exec] fastlane android beta
```

Promote the closed testing release and its release notes to Play open testing

### android production

```sh
[bundle exec] fastlane android production
```

Promote the open testing release and its release notes to production, to everyone or to a share of users (rollout:0.2)

### android rollout

```sh
[bundle exec] fastlane android rollout
```

Change the share of users who get the staged production release (to:0.5), up to everyone (to:1)

### android halt

```sh
[bundle exec] fastlane android halt
```

Halt the staged production release

### android listing

```sh
[bundle exec] fastlane android listing
```

Upload the Play store listing: text, images and screenshots

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
