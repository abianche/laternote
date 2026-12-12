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

/// Why sealed letter [id] can't be given as QR codes, or null if it can. When
/// it can't be looked up this is null, and giving it says why.

@ProviderFor(codeProblem)
final codeProblemProvider = CodeProblemFamily._();

/// Why sealed letter [id] can't be given as QR codes, or null if it can. When
/// it can't be looked up this is null, and giving it says why.

final class CodeProblemProvider
    extends
        $FunctionalProvider<
          AsyncValue<ValidationProblem?>,
          ValidationProblem?,
          FutureOr<ValidationProblem?>
        >
    with
        $FutureModifier<ValidationProblem?>,
        $FutureProvider<ValidationProblem?> {
  /// Why sealed letter [id] can't be given as QR codes, or null if it can. When
  /// it can't be looked up this is null, and giving it says why.
  CodeProblemProvider._({
    required CodeProblemFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'codeProblemProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$codeProblemHash();

  @override
  String toString() {
    return r'codeProblemProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ValidationProblem?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ValidationProblem?> create(Ref ref) {
    final argument = this.argument as String;
    return codeProblem(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CodeProblemProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$codeProblemHash() => r'9997ea8df12bc68524c43428f4f1464344cbd35a';

/// Why sealed letter [id] can't be given as QR codes, or null if it can. When
/// it can't be looked up this is null, and giving it says why.

final class CodeProblemFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ValidationProblem?>, String> {
  CodeProblemFamily._()
    : super(
        retry: null,
        name: r'codeProblemProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Why sealed letter [id] can't be given as QR codes, or null if it can. When
  /// it can't be looked up this is null, and giving it says why.

  CodeProblemProvider call(String id) =>
      CodeProblemProvider._(argument: id, from: this);

  @override
  String toString() => r'codeProblemProvider';
}

/// Gives one of the user's own sealed letters to someone, as a letter file
/// through the share sheet or as QR codes to scan from the screen. Holds the
/// last letter given, or null.

@ProviderFor(GiveLetter)
final giveLetterProvider = GiveLetterProvider._();

/// Gives one of the user's own sealed letters to someone, as a letter file
/// through the share sheet or as QR codes to scan from the screen. Holds the
/// last letter given, or null.
final class GiveLetterProvider
    extends $AsyncNotifierProvider<GiveLetter, LetterGiven?> {
  /// Gives one of the user's own sealed letters to someone, as a letter file
  /// through the share sheet or as QR codes to scan from the screen. Holds the
  /// last letter given, or null.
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

String _$giveLetterHash() => r'd20c6d5ba1fa8ee766417f2581e025db30095c16';

/// Gives one of the user's own sealed letters to someone, as a letter file
/// through the share sheet or as QR codes to scan from the screen. Holds the
/// last letter given, or null.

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
