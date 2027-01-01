// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'development_letters.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Fills a development build with sample letters and empties it again. Holds
/// the outcome of the last run. One runs at a time.

@ProviderFor(DevelopmentLetters)
final developmentLettersProvider = DevelopmentLettersProvider._();

/// Fills a development build with sample letters and empties it again. Holds
/// the outcome of the last run. One runs at a time.
final class DevelopmentLettersProvider
    extends
        $AsyncNotifierProvider<DevelopmentLetters, DevelopmentLettersOutcome?> {
  /// Fills a development build with sample letters and empties it again. Holds
  /// the outcome of the last run. One runs at a time.
  DevelopmentLettersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'developmentLettersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$developmentLettersHash();

  @$internal
  @override
  DevelopmentLetters create() => DevelopmentLetters();
}

String _$developmentLettersHash() =>
    r'10e66f396ae5eab633dc6bcdc242cd074c7dd4c5';

/// Fills a development build with sample letters and empties it again. Holds
/// the outcome of the last run. One runs at a time.

abstract class _$DevelopmentLetters
    extends $AsyncNotifier<DevelopmentLettersOutcome?> {
  FutureOr<DevelopmentLettersOutcome?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<DevelopmentLettersOutcome?>,
              DevelopmentLettersOutcome?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<DevelopmentLettersOutcome?>,
                DevelopmentLettersOutcome?
              >,
              AsyncValue<DevelopmentLettersOutcome?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
