// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delete_message_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Deletes a sealed message, or a whole capsule, before it opens, cancels its
/// notification and refreshes the upcoming list. Holds what the last deletion
/// deleted.

@ProviderFor(DeleteMessageController)
final deleteMessageControllerProvider = DeleteMessageControllerProvider._();

/// Deletes a sealed message, or a whole capsule, before it opens, cancels its
/// notification and refreshes the upcoming list. Holds what the last deletion
/// deleted.
final class DeleteMessageControllerProvider
    extends $AsyncNotifierProvider<DeleteMessageController, DeletedItem?> {
  /// Deletes a sealed message, or a whole capsule, before it opens, cancels its
  /// notification and refreshes the upcoming list. Holds what the last deletion
  /// deleted.
  DeleteMessageControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deleteMessageControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deleteMessageControllerHash();

  @$internal
  @override
  DeleteMessageController create() => DeleteMessageController();
}

String _$deleteMessageControllerHash() =>
    r'186511a14365234c24d9a771e71b1057e4555cab';

/// Deletes a sealed message, or a whole capsule, before it opens, cancels its
/// notification and refreshes the upcoming list. Holds what the last deletion
/// deleted.

abstract class _$DeleteMessageController extends $AsyncNotifier<DeletedItem?> {
  FutureOr<DeletedItem?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<DeletedItem?>, DeletedItem?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DeletedItem?>, DeletedItem?>,
              AsyncValue<DeletedItem?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
