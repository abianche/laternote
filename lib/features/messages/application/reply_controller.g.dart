// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reply_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Saves and deletes the user's reply to letter [id], and refreshes the
/// letter. Holds the outcome of the last of them.

@ProviderFor(ReplyController)
final replyControllerProvider = ReplyControllerFamily._();

/// Saves and deletes the user's reply to letter [id], and refreshes the
/// letter. Holds the outcome of the last of them.
final class ReplyControllerProvider
    extends $AsyncNotifierProvider<ReplyController, void> {
  /// Saves and deletes the user's reply to letter [id], and refreshes the
  /// letter. Holds the outcome of the last of them.
  ReplyControllerProvider._({
    required ReplyControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'replyControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$replyControllerHash();

  @override
  String toString() {
    return r'replyControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ReplyController create() => ReplyController();

  @override
  bool operator ==(Object other) {
    return other is ReplyControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$replyControllerHash() => r'9d87c7f42140d1537bc4ee51426b2501adfaac2c';

/// Saves and deletes the user's reply to letter [id], and refreshes the
/// letter. Holds the outcome of the last of them.

final class ReplyControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          ReplyController,
          AsyncValue<void>,
          void,
          FutureOr<void>,
          String
        > {
  ReplyControllerFamily._()
    : super(
        retry: null,
        name: r'replyControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Saves and deletes the user's reply to letter [id], and refreshes the
  /// letter. Holds the outcome of the last of them.

  ReplyControllerProvider call(String id) =>
      ReplyControllerProvider._(argument: id, from: this);

  @override
  String toString() => r'replyControllerProvider';
}

/// Saves and deletes the user's reply to letter [id], and refreshes the
/// letter. Holds the outcome of the last of them.

abstract class _$ReplyController extends $AsyncNotifier<void> {
  late final _$args = ref.$arg as String;
  String get id => _$args;

  FutureOr<void> build(String id);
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
    return element.handleCreate(ref, () => build(_$args));
  }
}
