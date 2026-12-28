// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'new_message_hint.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the arrow pointing at the page for a new message is gone for good.
/// A flag that can't be read counts as dismissed, so home works as usual.

@ProviderFor(NewMessageHintDismissed)
final newMessageHintDismissedProvider = NewMessageHintDismissedProvider._();

/// Whether the arrow pointing at the page for a new message is gone for good.
/// A flag that can't be read counts as dismissed, so home works as usual.
final class NewMessageHintDismissedProvider
    extends $AsyncNotifierProvider<NewMessageHintDismissed, bool> {
  /// Whether the arrow pointing at the page for a new message is gone for good.
  /// A flag that can't be read counts as dismissed, so home works as usual.
  NewMessageHintDismissedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'newMessageHintDismissedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$newMessageHintDismissedHash();

  @$internal
  @override
  NewMessageHintDismissed create() => NewMessageHintDismissed();
}

String _$newMessageHintDismissedHash() =>
    r'28166cc99cb3cbcaf96f390e3189582e0e950c31';

/// Whether the arrow pointing at the page for a new message is gone for good.
/// A flag that can't be read counts as dismissed, so home works as usual.

abstract class _$NewMessageHintDismissed extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether home points at the page for a new message: until compose is first
/// opened, and only while both lists are known to be empty. Not before they
/// first load or after one fails; a reload keeps the arrow as it was, so home
/// doesn't jump.

@ProviderFor(showNewMessageHint)
final showNewMessageHintProvider = ShowNewMessageHintProvider._();

/// Whether home points at the page for a new message: until compose is first
/// opened, and only while both lists are known to be empty. Not before they
/// first load or after one fails; a reload keeps the arrow as it was, so home
/// doesn't jump.

final class ShowNewMessageHintProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether home points at the page for a new message: until compose is first
  /// opened, and only while both lists are known to be empty. Not before they
  /// first load or after one fails; a reload keeps the arrow as it was, so home
  /// doesn't jump.
  ShowNewMessageHintProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'showNewMessageHintProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$showNewMessageHintHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return showNewMessageHint(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$showNewMessageHintHash() =>
    r'2d0e1fb2cedbe28054241100774217eb14944516';
