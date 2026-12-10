// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'give_letter.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The name the user last gave a letter from, to suggest it again; null
/// when there is none or it can't be read.

@ProviderFor(giverName)
final giverNameProvider = GiverNameProvider._();

/// The name the user last gave a letter from, to suggest it again; null
/// when there is none or it can't be read.

final class GiverNameProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// The name the user last gave a letter from, to suggest it again; null
  /// when there is none or it can't be read.
  GiverNameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'giverNameProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$giverNameHash();

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    return giverName(ref);
  }
}

String _$giverNameHash() => r'3042071ad4152d336e1e10090852c125d15f28c0';

/// Gives one of the user's own sealed letters to someone as a letter file
/// through the share sheet. Holds the last letter given, or null.

@ProviderFor(GiveLetter)
final giveLetterProvider = GiveLetterProvider._();

/// Gives one of the user's own sealed letters to someone as a letter file
/// through the share sheet. Holds the last letter given, or null.
final class GiveLetterProvider
    extends $AsyncNotifierProvider<GiveLetter, LetterGiven?> {
  /// Gives one of the user's own sealed letters to someone as a letter file
  /// through the share sheet. Holds the last letter given, or null.
  GiveLetterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'giveLetterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$giveLetterHash();

  @$internal
  @override
  GiveLetter create() => GiveLetter();
}

String _$giveLetterHash() => r'03d892b5f5deb1797f9f499a03d347ea444d188a';

/// Gives one of the user's own sealed letters to someone as a letter file
/// through the share sheet. Holds the last letter given, or null.

abstract class _$GiveLetter extends $AsyncNotifier<LetterGiven?> {
  FutureOr<LetterGiven?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<LetterGiven?>, LetterGiven?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<LetterGiven?>, LetterGiven?>,
              AsyncValue<LetterGiven?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
