// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ready_notification_text.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The ready notification's text in the app's language, resolved from the
/// device locales the same way `MaterialApp` does. Read again on every sync,
/// so it follows a change of device language.

@ProviderFor(readyNotificationText)
final readyNotificationTextProvider = ReadyNotificationTextProvider._();

/// The ready notification's text in the app's language, resolved from the
/// device locales the same way `MaterialApp` does. Read again on every sync,
/// so it follows a change of device language.

final class ReadyNotificationTextProvider
    extends
        $FunctionalProvider<
          ReadyNotificationText,
          ReadyNotificationText,
          ReadyNotificationText
        >
    with $Provider<ReadyNotificationText> {
  /// The ready notification's text in the app's language, resolved from the
  /// device locales the same way `MaterialApp` does. Read again on every sync,
  /// so it follows a change of device language.
  ReadyNotificationTextProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'readyNotificationTextProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$readyNotificationTextHash();

  @$internal
  @override
  $ProviderElement<ReadyNotificationText> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReadyNotificationText create(Ref ref) {
    return readyNotificationText(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReadyNotificationText value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReadyNotificationText>(value),
    );
  }
}

String _$readyNotificationTextHash() =>
    r'a4e37c2e026de39eeda3b318ddb69bfc0dc09725';

/// The ready notification's title for a letter received from [sender], in
/// the app's language. Like [readyNotificationText], it never holds the
/// letter's content or place.

@ProviderFor(readyFromNotificationTitle)
final readyFromNotificationTitleProvider =
    ReadyFromNotificationTitleProvider._();

/// The ready notification's title for a letter received from [sender], in
/// the app's language. Like [readyNotificationText], it never holds the
/// letter's content or place.

final class ReadyFromNotificationTitleProvider
    extends
        $FunctionalProvider<
          String Function(String sender),
          String Function(String sender),
          String Function(String sender)
        >
    with $Provider<String Function(String sender)> {
  /// The ready notification's title for a letter received from [sender], in
  /// the app's language. Like [readyNotificationText], it never holds the
  /// letter's content or place.
  ReadyFromNotificationTitleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'readyFromNotificationTitleProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$readyFromNotificationTitleHash();

  @$internal
  @override
  $ProviderElement<String Function(String sender)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  String Function(String sender) create(Ref ref) {
    return readyFromNotificationTitle(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String Function(String sender) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String Function(String sender)>(
        value,
      ),
    );
  }
}

String _$readyFromNotificationTitleHash() =>
    r'78ba372722030d3d644a42195369631feb5bfec1';

/// The ready notification's title for the capsule named [name], in the app's
/// language.

@ProviderFor(readyCapsuleNotificationTitle)
final readyCapsuleNotificationTitleProvider =
    ReadyCapsuleNotificationTitleProvider._();

/// The ready notification's title for the capsule named [name], in the app's
/// language.

final class ReadyCapsuleNotificationTitleProvider
    extends
        $FunctionalProvider<
          String Function(String name),
          String Function(String name),
          String Function(String name)
        >
    with $Provider<String Function(String name)> {
  /// The ready notification's title for the capsule named [name], in the app's
  /// language.
  ReadyCapsuleNotificationTitleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'readyCapsuleNotificationTitleProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$readyCapsuleNotificationTitleHash();

  @$internal
  @override
  $ProviderElement<String Function(String name)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  String Function(String name) create(Ref ref) {
    return readyCapsuleNotificationTitle(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String Function(String name) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String Function(String name)>(value),
    );
  }
}

String _$readyCapsuleNotificationTitleHash() =>
    r'76e3f7e7c1ebd49683bcb81b0e26228d187da859';
