// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'upcoming_messages.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Sealed letters not ready yet, soonest first. Invalidate after
/// creating or deleting a message.
///
/// When the next letter's time comes, and whenever the app resumes, this and
/// the inbox are read again, so ready letters move there by themselves.

@ProviderFor(upcomingMessages)
final upcomingMessagesProvider = UpcomingMessagesProvider._();

/// Sealed letters not ready yet, soonest first. Invalidate after
/// creating or deleting a message.
///
/// When the next letter's time comes, and whenever the app resumes, this and
/// the inbox are read again, so ready letters move there by themselves.

final class UpcomingMessagesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ScheduledMessage>>,
          List<ScheduledMessage>,
          FutureOr<List<ScheduledMessage>>
        >
    with
        $FutureModifier<List<ScheduledMessage>>,
        $FutureProvider<List<ScheduledMessage>> {
  /// Sealed letters not ready yet, soonest first. Invalidate after
  /// creating or deleting a message.
  ///
  /// When the next letter's time comes, and whenever the app resumes, this and
  /// the inbox are read again, so ready letters move there by themselves.
  UpcomingMessagesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upcomingMessagesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upcomingMessagesHash();

  @$internal
  @override
  $FutureProviderElement<List<ScheduledMessage>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ScheduledMessage>> create(Ref ref) {
    return upcomingMessages(ref);
  }
}

String _$upcomingMessagesHash() => r'03fbc3c6024017142f630dec8872bef87b65fccd';
