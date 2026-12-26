// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'open_now_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Opens a sealed letter, or a capsule, that opens when the user chooses:
/// makes it ready now and refreshes both lists. Holds the last one opened,
/// for the caller to show it.

@ProviderFor(OpenNowController)
final openNowControllerProvider = OpenNowControllerProvider._();

/// Opens a sealed letter, or a capsule, that opens when the user chooses:
/// makes it ready now and refreshes both lists. Holds the last one opened,
/// for the caller to show it.
final class OpenNowControllerProvider
    extends $AsyncNotifierProvider<OpenNowController, OpenedNow?> {
  /// Opens a sealed letter, or a capsule, that opens when the user chooses:
  /// makes it ready now and refreshes both lists. Holds the last one opened,
  /// for the caller to show it.
  OpenNowControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openNowControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openNowControllerHash();

  @$internal
  @override
  OpenNowController create() => OpenNowController();
}

String _$openNowControllerHash() => r'5e5a72ba83e247d942c5cb14e7bdbbfe179df2d8';

/// Opens a sealed letter, or a capsule, that opens when the user chooses:
/// makes it ready now and refreshes both lists. Holds the last one opened,
/// for the caller to show it.

abstract class _$OpenNowController extends $AsyncNotifier<OpenedNow?> {
  FutureOr<OpenedNow?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<OpenedNow?>, OpenedNow?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<OpenedNow?>, OpenedNow?>,
              AsyncValue<OpenedNow?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
