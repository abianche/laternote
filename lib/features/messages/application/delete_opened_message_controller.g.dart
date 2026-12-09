// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delete_opened_message_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Deletes a letter the user has already opened and refreshes the inbox.
/// Holds the outcome of the last deletion.

@ProviderFor(DeleteOpenedMessageController)
final deleteOpenedMessageControllerProvider =
    DeleteOpenedMessageControllerProvider._();

/// Deletes a letter the user has already opened and refreshes the inbox.
/// Holds the outcome of the last deletion.
final class DeleteOpenedMessageControllerProvider
    extends $AsyncNotifierProvider<DeleteOpenedMessageController, void> {
  /// Deletes a letter the user has already opened and refreshes the inbox.
  /// Holds the outcome of the last deletion.
  DeleteOpenedMessageControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deleteOpenedMessageControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deleteOpenedMessageControllerHash();

  @$internal
  @override
  DeleteOpenedMessageController create() => DeleteOpenedMessageController();
}

String _$deleteOpenedMessageControllerHash() =>
    r'87a011065168966b84a6c111c582a932eff997c7';

/// Deletes a letter the user has already opened and refreshes the inbox.
/// Holds the outcome of the last deletion.

abstract class _$DeleteOpenedMessageController extends $AsyncNotifier<void> {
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
