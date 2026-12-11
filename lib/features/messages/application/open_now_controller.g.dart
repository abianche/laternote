// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'open_now_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Opens a sealed letter that opens when the user chooses: makes it ready
/// now and refreshes both lists. Holds the ID of the last letter opened, for
/// the caller to show it.

@ProviderFor(OpenNowController)
final openNowControllerProvider = OpenNowControllerProvider._();

/// Opens a sealed letter that opens when the user chooses: makes it ready
/// now and refreshes both lists. Holds the ID of the last letter opened, for
/// the caller to show it.
final class OpenNowControllerProvider
    extends $AsyncNotifierProvider<OpenNowController, String?> {
  /// Opens a sealed letter that opens when the user chooses: makes it ready
  /// now and refreshes both lists. Holds the ID of the last letter opened, for
  /// the caller to show it.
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

String _$openNowControllerHash() => r'95e25afe2f7e806d15a346869bbe9f42229ff2d3';

/// Opens a sealed letter that opens when the user chooses: makes it ready
/// now and refreshes both lists. Holds the ID of the last letter opened, for
/// the caller to show it.

abstract class _$OpenNowController extends $AsyncNotifier<String?> {
  FutureOr<String?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String?>, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String?>, String?>,
              AsyncValue<String?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
