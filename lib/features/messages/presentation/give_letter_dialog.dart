import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/delete_message_controller.dart';
import '../application/give_letter.dart';
import '../data/scheduled_message.dart';
import 'letter_codes_screen.dart';
import 'store_links.dart';

/// Gives [message] to someone: asks who it is from and how to give it, opens
/// the share sheet with the letter file or shows its QR codes, then asks whether to keep the user's own copy.
/// [context] is the row the share sheet points at on iPad. Failures are
/// shown by whoever listens to [giveLetterProvider].
Future<void> giveLetter(
  BuildContext context,
  WidgetRef ref,
  ScheduledMessage message,
) async {
  // Read before awaiting: the row may be gone once a dialog closes.
  final give = ref.read(giveLetterProvider.notifier);
  final delete = ref.read(deleteMessageControllerProvider.notifier);
  final l10n = AppLocalizations.of(context);
  final material = MaterialLocalizations.of(context);
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  final suggested = await ref.read(giverNameProvider.future);
  final codeProblem = await ref.read(codeProblemProvider(message.id).future);
  if (!context.mounted) return;

  final choice = await showDialog<_Choice>(
    context: context,
    builder: (_) => _GiveDialog(
      initialName: suggested ?? '',
      body: message.opensWhenChosen ? l10n.giveBodyWhenChosen : l10n.giveBody,
      codeProblem: codeProblem,
    ),
  );
  if (choice == null) return;
  final given = switch (choice.way) {
    _Way.file => await _share(
      give,
      message,
      choice.sender,
      l10n,
      material,
      origin,
    ),
    _Way.codes => switch (await give.codes(message.id, choice.sender)) {
      final codes? when context.mounted =>
        await Navigator.push(
              context,
              MaterialPageRoute<bool>(builder: (_) => LetterCodesScreen(codes)),
            ) ??
            false,
      _ => false,
    },
  };
  if (!given || !context.mounted) return;
  final remove = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.giveKeepTitle),
      content: Text(l10n.giveKeepBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.giveRemove),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.giveKeep),
        ),
      ],
    ),
  );
  if (remove ?? false) await delete.delete(message.id);
}

/// Opens the share sheet with [message]'s letter file. Returns whether it was
/// opened.
Future<bool> _share(
  GiveLetter give,
  ScheduledMessage message,
  String sender,
  AppLocalizations l10n,
  MaterialLocalizations material,
  Rect? origin,
) {
  // The share text never carries the "open when…" note, like the text.
  final opens = message.scheduledFor;
  return give.give(
    message.id,
    sender,
    fileLabel: l10n.giveFileName,
    text: (from) => opens == null
        ? l10n.giveShareTextWhenChosen(
            from,
            StoreLinks.appStore,
            StoreLinks.googlePlay,
          )
        : l10n.giveShareText(
            from,
            material.formatShortDate(opens),
            StoreLinks.appStore,
            StoreLinks.googlePlay,
          ),
    origin: origin,
  );
}

/// How to give a letter.
enum _Way { file, codes }

/// Who a letter is from, and how to give it.
typedef _Choice = ({String sender, _Way way});

/// Explains what giving means and asks who the letter is from and how to give
/// it. Pops the choice, or null when cancelled.
class _GiveDialog extends StatefulWidget {
  const _GiveDialog({
    required this.initialName,
    required this.body,
    required this.codeProblem,
  });

  final String initialName;

  /// What giving means for this letter.
  final String body;

  /// Why it can't be given as QR codes, or null if it can.
  final ValidationProblem? codeProblem;

  @override
  State<_GiveDialog> createState() => _GiveDialogState();
}

class _GiveDialogState extends State<_GiveDialog> {
  late final _name = TextEditingController(text: widget.initialName);
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit(_Way way) {
    if (!_form.currentState!.validate()) return;
    Navigator.pop<_Choice>(context, (sender: _name.text, way: way));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.giveTitle),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.body),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.giveFromLabel,
                hintText: l10n.giveFromHint,
              ),
              validator: (value) => switch (validateSender(value ?? '')) {
                null => null,
                final problem => validationText(l10n, problem),
              },
            ),
            if (widget.codeProblem case final problem?) ...[
              const SizedBox(height: 16),
              Text(validationText(l10n, problem)),
            ],
          ],
        ),
      ),
      scrollable: true,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: widget.codeProblem == null
              ? () => _submit(_Way.codes)
              : null,
          child: Text(l10n.giveShowCode),
        ),
        TextButton(
          onPressed: () => _submit(_Way.file),
          child: Text(l10n.giveShare),
        ),
      ],
    );
  }
}
