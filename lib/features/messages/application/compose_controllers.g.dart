// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'compose_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The device's IANA time zone (e.g. `Europe/Rome`). Local [DateTime]s are
/// in this zone, so `toUtc()` gives the matching instant.

@ProviderFor(deviceTimezone)
final deviceTimezoneProvider = DeviceTimezoneProvider._();

/// The device's IANA time zone (e.g. `Europe/Rome`). Local [DateTime]s are
/// in this zone, so `toUtc()` gives the matching instant.

final class DeviceTimezoneProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// The device's IANA time zone (e.g. `Europe/Rome`). Local [DateTime]s are
  /// in this zone, so `toUtc()` gives the matching instant.
  DeviceTimezoneProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceTimezoneProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceTimezoneHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return deviceTimezone(ref);
  }
}

String _$deviceTimezoneHash() => r'039acde58df262d7ab50de8b598ed4288bc2f6eb';

/// Whether part of the draft, its text or its image, failed to save on the
/// device. Cleared once both are saved.

@ProviderFor(DraftSaveFailed)
final draftSaveFailedProvider = DraftSaveFailedProvider._();

/// Whether part of the draft, its text or its image, failed to save on the
/// device. Cleared once both are saved.
final class DraftSaveFailedProvider
    extends $NotifierProvider<DraftSaveFailed, bool> {
  /// Whether part of the draft, its text or its image, failed to save on the
  /// device. Cleared once both are saved.
  DraftSaveFailedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'draftSaveFailedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$draftSaveFailedHash();

  @$internal
  @override
  DraftSaveFailed create() => DraftSaveFailed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$draftSaveFailedHash() => r'fa1f262927af220631c2a44639025fb68fd1804c';

/// Whether part of the draft, its text or its image, failed to save on the
/// device. Cleared once both are saved.

abstract class _$DraftSaveFailed extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The unsealed message being composed, shared by the compose and review
/// screens. Restored from and autosaved to the device; never synced.

@ProviderFor(ComposeDraft)
final composeDraftProvider = ComposeDraftProvider._();

/// The unsealed message being composed, shared by the compose and review
/// screens. Restored from and autosaved to the device; never synced.
final class ComposeDraftProvider
    extends $AsyncNotifierProvider<ComposeDraft, MessageDraft> {
  /// The unsealed message being composed, shared by the compose and review
  /// screens. Restored from and autosaved to the device; never synced.
  ComposeDraftProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'composeDraftProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$composeDraftHash();

  @$internal
  @override
  ComposeDraft create() => ComposeDraft();
}

String _$composeDraftHash() => r'8a832a8d23d783d8f9b84f632565c1858ce0cd54';

/// The unsealed message being composed, shared by the compose and review
/// screens. Restored from and autosaved to the device; never synced.

abstract class _$ComposeDraft extends $AsyncNotifier<MessageDraft> {
  FutureOr<MessageDraft> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<MessageDraft>, MessageDraft>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<MessageDraft>, MessageDraft>,
              AsyncValue<MessageDraft>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Picks an image from the device's photos and attaches it to the draft.
/// Holds the last pick's failure for the compose screen to report.

@ProviderFor(AttachImageController)
final attachImageControllerProvider = AttachImageControllerProvider._();

/// Picks an image from the device's photos and attaches it to the draft.
/// Holds the last pick's failure for the compose screen to report.
final class AttachImageControllerProvider
    extends $AsyncNotifierProvider<AttachImageController, void> {
  /// Picks an image from the device's photos and attaches it to the draft.
  /// Holds the last pick's failure for the compose screen to report.
  AttachImageControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'attachImageControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$attachImageControllerHash();

  @$internal
  @override
  AttachImageController create() => AttachImageController();
}

String _$attachImageControllerHash() =>
    r'e7fcb32a5ce5933e50f7cab7833e0a2b8cf33126';

/// Picks an image from the device's photos and attaches it to the draft.
/// Holds the last pick's failure for the compose screen to report.

abstract class _$AttachImageController extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Seals the draft: saves it as a sealed letter, schedules its notification,
/// then deletes the draft. Holds the delivery time once sealed.

@ProviderFor(SealMessageController)
final sealMessageControllerProvider = SealMessageControllerProvider._();

/// Seals the draft: saves it as a sealed letter, schedules its notification,
/// then deletes the draft. Holds the delivery time once sealed.
final class SealMessageControllerProvider
    extends $AsyncNotifierProvider<SealMessageController, DateTime?> {
  /// Seals the draft: saves it as a sealed letter, schedules its notification,
  /// then deletes the draft. Holds the delivery time once sealed.
  SealMessageControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sealMessageControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sealMessageControllerHash();

  @$internal
  @override
  SealMessageController create() => SealMessageController();
}

String _$sealMessageControllerHash() =>
    r'b52aaa58ee221d98af20724d7b07a2f10028b199';

/// Seals the draft: saves it as a sealed letter, schedules its notification,
/// then deletes the draft. Holds the delivery time once sealed.

abstract class _$SealMessageController extends $AsyncNotifier<DateTime?> {
  FutureOr<DateTime?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<DateTime?>, DateTime?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DateTime?>, DateTime?>,
              AsyncValue<DateTime?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
