import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/error_message.dart';
import '../../../core/limits.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/form_widgets.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/letter_paper.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../application/give_letter.dart';
import '../application/guest_capsule.dart';
import '../application/message_draft.dart';
import '../data/capsule_draft_repository.dart';
import 'capsule_screen.dart';
import 'list_notice.dart';

/// What guests see: a page to pass the phone on, and a blank letter for each
/// of them. Nothing here shows an earlier guest's letter or name, and back
/// leads only to the owner's unlock or confirmation.
class GuestPages extends StatefulWidget {
  const GuestPages(this.draft, {super.key});

  final CapsuleDraft draft;

  @override
  State<GuestPages> createState() => _GuestPagesState();
}

class _GuestPagesState extends State<GuestPages> {
  /// Goes on with the letter the app was closed on, if any.
  late bool _writing = widget.draft.unfinished != null;

  @override
  Widget build(BuildContext context) => _writing
      ? _GuestLetterPage(
          title: widget.draft.capsule.name,
          unfinished: widget.draft.unfinished,
          onDone: () => setState(() => _writing = false),
        )
      : _PassPage(
          widget.draft,
          onWrite: () => setState(() => _writing = true),
        );
}

/// Between two guests: hand the phone on, or give it back to its owner.
class _PassPage extends ConsumerWidget {
  const _PassPage(this.draft, {required this.onWrite});

  final CapsuleDraft draft;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final count = draft.letters.length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(leaveGuestMode(context, ref));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(draft.capsule.name),
          automaticallyImplyLeading: false,
        ),
        body: Woven(
          child: FillScroll(
            child: ListNotice(
              illustration: const Envelope(width: 140),
              text: count == 0 ? l10n.capsuleFirstGuest : l10n.capsulePass,
              action: Column(
                children: [
                  const SizedBox(height: 8),
                  Text(
                    l10n.capsuleLettersSoFar(count),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: onWrite,
                    icon: const Icon(Icons.history_edu),
                    label: Text(l10n.capsuleWrite),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => leaveGuestMode(context, ref),
                    child: Text(l10n.capsuleForOwner),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One guest's letter and name. It is added to the capsule on Done; leaving
/// without it, once confirmed, deletes it.
class _GuestLetterPage extends ConsumerStatefulWidget {
  const _GuestLetterPage({
    required this.title,
    required this.unfinished,
    required this.onDone,
  });

  final String title;
  final UnfinishedLetter? unfinished;

  /// The letter was added or dropped.
  final VoidCallback onDone;

  @override
  ConsumerState<_GuestLetterPage> createState() => _GuestLetterPageState();
}

class _GuestLetterPageState extends ConsumerState<_GuestLetterPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _body;
  late final TextEditingController _sender;
  late final AppLifecycleListener _lifecycle;
  bool _saving = false;
  AppError? _error;

  bool get _blank => _body.text.trim().isEmpty && _sender.text.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    _body = TextEditingController(text: widget.unfinished?.body);
    _sender = TextEditingController(text: widget.unfinished?.sender);
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (_saving || _blank) return;
        ref
            .read(guestCapsuleProvider.notifier)
            .keepUnfinished(_body.text, _sender.text);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _body.dispose();
    _sender.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(guestCapsuleProvider.notifier)
          .addLetter(_body.text, _sender.text);
      if (mounted) widget.onDone();
    } on AppError catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  Future<void> _cancel() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    if (!_blank) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.capsuleDropLetterTitle),
          content: Text(l10n.capsuleDropLetterContent),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.composeKeep),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.composeDiscard),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    await ref.read(guestCapsuleProvider.notifier).dropUnfinished();
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_cancel());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: l10n.commonCancel,
            onPressed: _saving ? null : _cancel,
          ),
        ),
        body: Woven(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LetterPaper(
                    child: TextFormField(
                      controller: _body,
                      readOnly: _saving,
                      style: Knit.of(context).letter,
                      // Written straight onto the paper's rules.
                      decoration: InputDecoration(
                        hintText: l10n.capsuleBodyHint,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                      minLines: 8,
                      maxLines: null,
                      maxLength: maxMessageLength,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (value) => switch (validateBody(value)) {
                        null => null,
                        // The usual text is about one's future self.
                        ValidationProblem.bodyEmpty => l10n.capsuleBodyEmpty,
                        final problem => validationText(l10n, problem),
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _sender,
                    readOnly: _saving,
                    decoration: InputDecoration(
                      labelText: l10n.giveFromLabel,
                      hintText: l10n.giveFromHint,
                    ),
                    maxLength: maxSenderLength,
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      final problem = validateSender(value ?? '');
                      return problem == null
                          ? null
                          : validationText(l10n, problem);
                    },
                  ),
                  FormErrorText(switch (_error) {
                    null => null,
                    final error => appErrorText(l10n, error),
                  }),
                  const SizedBox(height: 16),
                  SubmitButton(
                    label: l10n.capsuleDone,
                    isLoading: _saving,
                    onPressed: _finish,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
