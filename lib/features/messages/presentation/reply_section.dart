import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/error_message.dart';
import '../../../core/limits.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/letter_paper.dart';
import '../../../l10n/app_localizations.dart';
import '../application/reply_controller.dart';
import '../data/available_message.dart';
import 'countdown.dart';

/// Below an opened letter of the user's own: their reply to their past self,
/// or a button to write it.
class ReplySection extends StatefulWidget {
  const ReplySection(this.message, {super.key});

  final AvailableMessage message;

  @override
  State<ReplySection> createState() => _ReplySectionState();
}

class _ReplySectionState extends State<ReplySection> {
  bool _writing = false;

  @override
  void didUpdateWidget(ReplySection old) {
    super.didUpdateWidget(old);
    // Saved: once it is deleted, the button comes back, not the form.
    if (widget.message.reply != null) _writing = false;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.message.reply case final reply?) {
      return _Reply(widget.message, reply);
    }
    if (_writing) {
      return _ReplyForm(
        id: widget.message.id,
        onClosed: () => setState(() => _writing = false),
      );
    }
    return Center(
      child: OutlinedButton.icon(
        onPressed: () => setState(() => _writing = true),
        icon: const Icon(Icons.reply),
        label: Text(AppLocalizations.of(context).replyAction),
      ),
    );
  }
}

/// The saved reply on its own sheet, with how long after the letter it came.
class _Reply extends ConsumerWidget {
  const _Reply(this.message, this.reply);

  final AvailableMessage message;
  final LetterReply reply;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    // Read before awaiting: the letter may be closed meanwhile.
    final controller = ref.read(replyControllerProvider(message.id).notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirm(
      context,
      title: l10n.replyDeleteTitle,
      content: l10n.replyDeleteContent,
      cancel: l10n.commonCancel,
      action: l10n.commonDelete,
    );
    if (!confirmed) return;
    final result = await controller.delete();
    if (result.isLoading) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(asyncErrorText(l10n, result) ?? l10n.replyDeleted),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final deleting = ref.watch(replyControllerProvider(message.id)).isLoading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.replyLater(
                      formatCountdown(
                        l10n,
                        countdownBetween(message.createdAt, reply.at),
                      ),
                    ),
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    l10n.messageWrittenOn(
                      MaterialLocalizations.of(
                        context,
                      ).formatFullDate(reply.at),
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.replyDelete,
              onPressed: deleting ? null : () => _delete(context, ref),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LetterPaper(
          child: SelectableText(reply.text, style: Knit.of(context).letter),
        ),
      ],
    );
  }
}

/// Writes the reply. Its text is kept only here until saved, so leaving asks
/// first.
class _ReplyForm extends ConsumerStatefulWidget {
  const _ReplyForm({required this.id, required this.onClosed});

  final String id;
  final VoidCallback onClosed;

  @override
  ConsumerState<_ReplyForm> createState() => _ReplyFormState();
}

class _ReplyFormState extends ConsumerState<_ReplyForm> {
  final _formKey = GlobalKey<FormState>();
  final _text = TextEditingController();

  /// Saved, and waiting for the letter to show it.
  bool _saved = false;

  bool get _blank => _text.text.trim().isEmpty;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(replyControllerProvider(widget.id).notifier)
        .save(_text.text);
    if (result.isLoading) return;
    if (asyncErrorText(l10n, result) case final error?) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    } else if (mounted) {
      setState(() => _saved = true);
    }
  }

  /// Runs [leave] once the user agrees to lose what they wrote, if anything.
  Future<void> _leave(VoidCallback leave) async {
    if (ref.read(replyControllerProvider(widget.id)).isLoading) return;
    if (!_blank) {
      final l10n = AppLocalizations.of(context);
      final discard = await _confirm(
        context,
        title: l10n.replyDiscardTitle,
        content: l10n.replyDiscardContent,
        cancel: l10n.composeKeep,
        action: l10n.composeDiscard,
      );
      if (!discard || !mounted) return;
    }
    leave();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final busy =
        _saved || ref.watch(replyControllerProvider(widget.id)).isLoading;
    return PopScope(
      canPop: _saved || _blank,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(Navigator.of(context).pop);
      },
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LetterPaper(
              child: TextFormField(
                controller: _text,
                autofocus: true,
                readOnly: busy,
                style: Knit.of(context).letter,
                // Written straight onto the paper's rules, as in compose.
                decoration: InputDecoration(
                  hintText: l10n.replyHint,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                minLines: 4,
                maxLines: null,
                maxLength: maxReplyLength,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) {
                  final problem = validateReply(value);
                  return problem == null ? null : validationText(l10n, problem);
                },
                // Whether leaving asks first depends on the text.
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.replyFinalNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: 8,
              overflowSpacing: 8,
              children: [
                TextButton(
                  onPressed: busy ? null : () => _leave(widget.onClosed),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  onPressed: busy ? null : _save,
                  child: Text(l10n.replySave),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks a yes-or-no question; true only for [action].
Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String content,
  required String cancel,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
