// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'receive_letter.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Adds letters given by someone else, from a file opened with the app or
/// picked in it, or from scanned QR codes. Holds the outcome of the last one, or null when there is
/// nothing to report (no file, or the pick was cancelled). Files are read
/// one at a time.

@ProviderFor(ReceiveLetter)
final receiveLetterProvider = ReceiveLetterProvider._();

/// Adds letters given by someone else, from a file opened with the app or
/// picked in it, or from scanned QR codes. Holds the outcome of the last one, or null when there is
/// nothing to report (no file, or the pick was cancelled). Files are read
/// one at a time.
final class ReceiveLetterProvider
    extends $AsyncNotifierProvider<ReceiveLetter, LetterReceived?> {
  /// Adds letters given by someone else, from a file opened with the app or
  /// picked in it, or from scanned QR codes. Holds the outcome of the last one, or null when there is
  /// nothing to report (no file, or the pick was cancelled). Files are read
  /// one at a time.
  ReceiveLetterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'receiveLetterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$receiveLetterHash();

  @$internal
  @override
  ReceiveLetter create() => ReceiveLetter();
}

String _$receiveLetterHash() => r'2f68f183652569a30ba6519311e824111cbaaf0e';

/// Adds letters given by someone else, from a file opened with the app or
/// picked in it, or from scanned QR codes. Holds the outcome of the last one, or null when there is
/// nothing to report (no file, or the pick was cancelled). Files are read
/// one at a time.

abstract class _$ReceiveLetter extends $AsyncNotifier<LetterReceived?> {
  FutureOr<LetterReceived?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<LetterReceived?>, LetterReceived?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<LetterReceived?>, LetterReceived?>,
              AsyncValue<LetterReceived?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
