// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'writing_prompts.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether compose offers writing prompts. A setting that can't be read
/// counts as on.

@ProviderFor(WritingPromptsEnabled)
final writingPromptsEnabledProvider = WritingPromptsEnabledProvider._();

/// Whether compose offers writing prompts. A setting that can't be read
/// counts as on.
final class WritingPromptsEnabledProvider
    extends $AsyncNotifierProvider<WritingPromptsEnabled, bool> {
  /// Whether compose offers writing prompts. A setting that can't be read
  /// counts as on.
  WritingPromptsEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'writingPromptsEnabledProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$writingPromptsEnabledHash();

  @$internal
  @override
  WritingPromptsEnabled create() => WritingPromptsEnabled();
}

String _$writingPromptsEnabledHash() =>
    r'be10afc8e0b6c13d6c54f1d7f37e6d2a77748aee';

/// Whether compose offers writing prompts. A setting that can't be read
/// counts as on.

abstract class _$WritingPromptsEnabled extends $AsyncNotifier<bool> {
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

/// Picks prompts. Overridden in tests to make the pick predictable.

@ProviderFor(writingPromptRandom)
final writingPromptRandomProvider = WritingPromptRandomProvider._();

/// Picks prompts. Overridden in tests to make the pick predictable.

final class WritingPromptRandomProvider
    extends $FunctionalProvider<Random, Random, Random>
    with $Provider<Random> {
  /// Picks prompts. Overridden in tests to make the pick predictable.
  WritingPromptRandomProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'writingPromptRandomProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$writingPromptRandomHash();

  @$internal
  @override
  $ProviderElement<Random> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Random create(Ref ref) {
    return writingPromptRandom(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Random value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Random>(value),
    );
  }
}

String _$writingPromptRandomHash() =>
    r'9aa7ee95509457b5bb3f40a3ade2d76a03b542a9';

/// The index of the prompt compose shows, picked at random, or null once
/// dismissed. A new one is picked each time compose opens.

@ProviderFor(WritingPrompt)
final writingPromptProvider = WritingPromptProvider._();

/// The index of the prompt compose shows, picked at random, or null once
/// dismissed. A new one is picked each time compose opens.
final class WritingPromptProvider
    extends $NotifierProvider<WritingPrompt, int?> {
  /// The index of the prompt compose shows, picked at random, or null once
  /// dismissed. A new one is picked each time compose opens.
  WritingPromptProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'writingPromptProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$writingPromptHash();

  @$internal
  @override
  WritingPrompt create() => WritingPrompt();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$writingPromptHash() => r'341dd222252d7260ac65c37359bc07c67e806b20';

/// The index of the prompt compose shows, picked at random, or null once
/// dismissed. A new one is picked each time compose opens.

abstract class _$WritingPrompt extends $Notifier<int?> {
  int? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int?, int?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int?, int?>,
              int?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
