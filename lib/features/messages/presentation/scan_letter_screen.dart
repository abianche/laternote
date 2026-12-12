import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../application/scan_letter.dart';

/// Scans a letter someone shows as QR codes. Closes once it has every code;
/// the app then reports the letter, as it does for a letter file.
class ScanLetterScreen extends ConsumerWidget {
  const ScanLetterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scan = ref.watch(scanLetterProvider);
    ref.listen(scanLetterProvider, (previous, next) {
      if (next.done && !(previous?.done ?? false)) context.pop();
    });
    return Scaffold(
      appBar: AppBar(title: Text(l10n.scanTitle)),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: BarcodeScanner(
                controller: ref.watch(letterCameraProvider),
                onDetect: (capture) => ref
                    .read(scanLetterProvider.notifier)
                    .add(capture.barcode.bytes),
                // The library's own layers have no Italian.
                overlayBuilder: (_, _) =>
                    Semantics(label: l10n.scanCameraLabel, image: true),
                placeholderBuilder: (_) =>
                    const Center(child: CircularProgressIndicator()),
                errorBuilder: (_, error) => _CameraProblem(error),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Announced as it changes, for who can't see the codes.
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      switch (scan) {
                        (unknownCode: true, found: _, total: _, done: _) =>
                          l10n.scanUnknownCode,
                        (total: 0, found: _, unknownCode: _, done: _) =>
                          l10n.scanHint,
                        _ => l10n.scanProgress(scan.found, scan.total),
                      },
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (scan.total > 0) ...[
                    const SizedBox(height: 16),
                    StitchedProgress(scan.found / scan.total),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Why the camera can't be used, and what to do about it. After a denied
/// permission the camera is tried again when the user comes back from the
/// device settings.
class _CameraProblem extends ConsumerWidget {
  const _CameraProblem(this.error);

  final ScannerException error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scan = ref.read(scanLetterProvider.notifier);
    final problem = scan.errorOf(error);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.no_photography_outlined, size: 48),
            const SizedBox(height: 16),
            Text(appErrorText(l10n, problem), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            if (problem is CameraDeniedError)
              FilledButton(
                onPressed: () => _openSettings(context, scan),
                child: Text(l10n.scanOpenSettings),
              )
            else
              FilledButton(
                onPressed: () => ref.read(letterCameraProvider).start(),
                child: Text(l10n.commonRetry),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSettings(BuildContext context, ScanLetter scan) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    if (await scan.openSettings()) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(appErrorText(l10n, const UnexpectedError()))),
      );
  }
}
