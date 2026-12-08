// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'letter_pdf_export.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Turns one opened letter into a PDF. Holds whether the last run saved a
/// file, for the UI to report; printing, sharing and cancelling report
/// nothing.

@ProviderFor(LetterPdfExport)
final letterPdfExportProvider = LetterPdfExportProvider._();

/// Turns one opened letter into a PDF. Holds whether the last run saved a
/// file, for the UI to report; printing, sharing and cancelling report
/// nothing.
final class LetterPdfExportProvider
    extends $AsyncNotifierProvider<LetterPdfExport, bool> {
  /// Turns one opened letter into a PDF. Holds whether the last run saved a
  /// file, for the UI to report; printing, sharing and cancelling report
  /// nothing.
  LetterPdfExportProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'letterPdfExportProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$letterPdfExportHash();

  @$internal
  @override
  LetterPdfExport create() => LetterPdfExport();
}

String _$letterPdfExportHash() => r'6e4926143ffa4833975e1cb482b19912f4981573';

/// Turns one opened letter into a PDF. Holds whether the last run saved a
/// file, for the UI to report; printing, sharing and cancelling report
/// nothing.

abstract class _$LetterPdfExport extends $AsyncNotifier<bool> {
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
