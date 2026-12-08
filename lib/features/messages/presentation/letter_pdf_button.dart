import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/letter_pdf_export.dart';
import '../data/available_message.dart';
import '../data/device_timezone.dart';
import '../data/letter_pdf.dart';
import 'delivery_format.dart';
import 'letter_pages.dart';

/// Offers to print, share or save opened [letter] as a PDF, and shows
/// progress while it is made.
class LetterPdfButton extends ConsumerWidget {
  const LetterPdfButton(this.letter, {super.key});

  final AvailableMessage letter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(letterPdfExportProvider).isLoading;
    ref.listen(letterPdfExportProvider, (previous, next) {
      if (!(previous?.isLoading ?? false) || next.isLoading) return;
      final text = next.hasError
          ? errorMessage(context, next)
          : (next.value ?? false)
          ? l10n.pdfSaved
          : null;
      if (text == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    });
    return IconButton(
      tooltip: busy ? l10n.pdfPreparing : l10n.pdfAction,
      onPressed: busy ? null : () => _export(context, ref),
      icon: busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.print_outlined),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final export = ref.read(letterPdfExportProvider.notifier);
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    // The device's own locale: the app's has no country.
    final paper = PaperSize.forCountry(
      View.of(context).platformDispatcher.locale.countryCode,
    );
    final dates = [
      l10n.messageWrittenOn(material.formatFullDate(letter.createdAt)),
      l10n.messageSetToOpen(
        formatDelivery(
          context,
          letter.scheduledFor,
          ref.read(deviceTimezoneProvider).value,
        ),
      ),
    ];
    final target = await showModalBottomSheet<PdfTarget>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => const _TargetSheet(),
    );
    if (target == null) return;
    await export.export(
      letter.id,
      target,
      paper: paper,
      draw: (letter) => drawLetterPages(letter, dates: dates, paper: paper),
      origin: origin,
    );
  }
}

class _TargetSheet extends StatelessWidget {
  const _TargetSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget row(PdfTarget target, IconData icon, String title) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () => Navigator.pop(context, target),
    );
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.pdfAction,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            row(PdfTarget.print, Icons.print_outlined, l10n.pdfPrint),
            row(PdfTarget.share, Icons.ios_share, l10n.exportShare),
            row(PdfTarget.save, Icons.save_alt, l10n.exportSave),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
