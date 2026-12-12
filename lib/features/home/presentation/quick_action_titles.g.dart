// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quick_action_titles.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Each quick action's title in the app's language, resolved from the device
/// locales. The OS restarts the app when the device language changes, so
/// reading it at start keeps the titles in step.

@ProviderFor(quickActionTitles)
final quickActionTitlesProvider = QuickActionTitlesProvider._();

/// Each quick action's title in the app's language, resolved from the device
/// locales. The OS restarts the app when the device language changes, so
/// reading it at start keeps the titles in step.

final class QuickActionTitlesProvider
    extends
        $FunctionalProvider<
          String Function(QuickAction action),
          String Function(QuickAction action),
          String Function(QuickAction action)
        >
    with $Provider<String Function(QuickAction action)> {
  /// Each quick action's title in the app's language, resolved from the device
  /// locales. The OS restarts the app when the device language changes, so
  /// reading it at start keeps the titles in step.
  QuickActionTitlesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickActionTitlesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickActionTitlesHash();

  @$internal
  @override
  $ProviderElement<String Function(QuickAction action)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  String Function(QuickAction action) create(Ref ref) {
    return quickActionTitles(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String Function(QuickAction action) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String Function(QuickAction action)>(
        value,
      ),
    );
  }
}

String _$quickActionTitlesHash() => r'4d7a1bfd864d6c60dddcbe0a7bfecdd90c04e2f8';
