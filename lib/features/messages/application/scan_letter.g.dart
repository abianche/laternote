// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_letter.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The camera that reads a letter's QR codes, closed when no longer shown.

@ProviderFor(letterCamera)
final letterCameraProvider = LetterCameraProvider._();

/// The camera that reads a letter's QR codes, closed when no longer shown.

final class LetterCameraProvider
    extends
        $FunctionalProvider<
          Raw<ScannerController>,
          Raw<ScannerController>,
          Raw<ScannerController>
        >
    with $Provider<Raw<ScannerController>> {
  /// The camera that reads a letter's QR codes, closed when no longer shown.
  LetterCameraProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'letterCameraProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$letterCameraHash();

  @$internal
  @override
  $ProviderElement<Raw<ScannerController>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Raw<ScannerController> create(Ref ref) {
    return letterCamera(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Raw<ScannerController> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Raw<ScannerController>>(value),
    );
  }
}

String _$letterCameraHash() => r'1a2f88e3b00bf17c8102566ed6fd8955b6d559b4';

/// Collects the QR codes of a letter and, once it has them all, receives it
/// like a letter file. The outcome is in [receiveLetterProvider].

@ProviderFor(ScanLetter)
final scanLetterProvider = ScanLetterProvider._();

/// Collects the QR codes of a letter and, once it has them all, receives it
/// like a letter file. The outcome is in [receiveLetterProvider].
final class ScanLetterProvider
    extends $NotifierProvider<ScanLetter, LetterScan> {
  /// Collects the QR codes of a letter and, once it has them all, receives it
  /// like a letter file. The outcome is in [receiveLetterProvider].
  ScanLetterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scanLetterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scanLetterHash();

  @$internal
  @override
  ScanLetter create() => ScanLetter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LetterScan value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LetterScan>(value),
    );
  }
}

String _$scanLetterHash() => r'a16c025fc4d8b020e847935e66dc6a6ade3a9351';

/// Collects the QR codes of a letter and, once it has them all, receives it
/// like a letter file. The outcome is in [receiveLetterProvider].

abstract class _$ScanLetter extends $Notifier<LetterScan> {
  LetterScan build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LetterScan, LetterScan>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LetterScan, LetterScan>,
              LetterScan,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
