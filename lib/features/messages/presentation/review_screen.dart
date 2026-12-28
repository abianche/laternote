import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/clock.dart';
import '../../../core/error_message.dart';
import '../../../core/ui/letter_paper.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/knit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/ui/form_widgets.dart';
import '../../backup/presentation/backup_prompt.dart';
import '../../notifications/presentation/notification_prompt.dart';
import '../application/compose_controllers.dart';
import '../application/message_draft.dart';
import 'delivery_format.dart';
import 'letter_image.dart';
import 'letter_place.dart';
import 'opening_fields.dart';
import 'seal_panel.dart';
import 'sealing_scope.dart';
import 'voice_message.dart';

/// Where the user chooses when the draft opens, at a date and time or when
/// they choose, with an "open when…" note, and reads it back before sealing.
/// Sewing the envelope shut checks that choice and saves the message, then
/// the app moves on to the sealed list. If either fails the thread comes out
/// and the reason is shown. The needle stays in reach at the bottom. Back and everything else is off while sealing.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  /// The draft being sealed, still shown once the stored one is deleted.
  MessageDraft? _sealing;

  final _formKey = GlobalKey<FormState>();
  final _openingKey = GlobalKey();
  late final AppLifecycleListener _lifecycle;

  /// Whether sealing was tried, so a missing date shows its error.
  bool _showErrors = false;

  @override
  void initState() {
    super.initState();
    // The OS may kill a backgrounded app before a delayed note save runs.
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(composeDraftProvider.notifier).flush(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<bool> _seal() async {
    // Read now: the note's last keystroke may not be built yet.
    final draft = ref.read(composeDraftProvider).requireValue;
    // The note is a form field; the date is checked here.
    final noteValid = _formKey.currentState!.validate();
    final dateValid =
        draft.opensWhenChosen ||
        validateDeliverAt(draft.deliverAt, ref.read(clockProvider)()) == null;
    setState(() => _showErrors = true);
    if (!noteValid || !dateValid) {
      // The error is below the field.
      unawaited(revealAfterBuild(_openingKey, end: true));
      return false;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sealing = draft);
    await ref.read(sealMessageControllerProvider.notifier).seal(draft);
    if (!mounted) return false;
    if (!ref.read(sealMessageControllerProvider).hasError) return true;
    setState(() => _sealing = null);
    return false;
  }

  Future<void> _sealed() async {
    final deliverAt = _sealing!.sealedDeliverAt;
    unawaited(HapticFeedback.heavyImpact());
    // A letter that opens when chosen never notifies.
    if (deliverAt != null) {
      await offerNotifications(context, ref);
      if (!mounted) return;
    }
    await offerBackup(context, ref);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deliverAt == null
              ? l10n.reviewSealedWhenChosen
              : l10n.reviewSealedUntil(formatDelivery(context, deliverAt)),
        ),
      ),
    );
    context.go(Routes.sealed);
  }

  @override
  Widget build(BuildContext context) {
    final sealing = _sealing != null;
    final draft = _sealing ?? ref.watch(composeDraftProvider).requireValue;
    final state = ref.watch(sealMessageControllerProvider);
    final l10n = AppLocalizations.of(context);
    final saveFailed = ref.watch(draftSaveFailedProvider);
    return SealingScope(
      sealing: sealing,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.reviewTitle),
          automaticallyImplyLeading: !sealing,
        ),
        body: Woven(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Heading(l10n.reviewOpens),
                  OpeningFields(
                    key: _openingKey,
                    opening: draft.opening,
                    showErrors: _showErrors,
                    onDeliverAt: ref
                        .read(composeDraftProvider.notifier)
                        .setDeliverAt,
                    onOpensWhenChosen: ref
                        .read(composeDraftProvider.notifier)
                        .setOpensWhenChosen,
                    onOpenWhen: ref
                        .read(composeDraftProvider.notifier)
                        .setOpenWhen,
                  ),
                  const SizedBox(height: 24),
                  _Heading(l10n.reviewLetter),
                  LetterPaper(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (draft.sealedPlace case final place?)
                          LetterPlace(place),
                        Text(draft.body, style: Knit.of(context).letter),
                      ],
                    ),
                  ),
                  if (draft.audio case final audio?) ...[
                    const SizedBox(height: 16),
                    VoiceMessage(audio),
                  ],
                  if (draft.image case final image?) ...[
                    const SizedBox(height: 16),
                    LetterImage(image),
                  ],
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: sealing ? null : () => context.pop(),
                    child: Text(l10n.reviewEdit),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SealPanel(
          label: l10n.reviewSealButton,
          sealingLabel: l10n.reviewSealing,
          hint: draft.opensWhenChosen
              ? l10n.reviewSealedWhenChosenHint
              : l10n.reviewSealedHint,
          // Picking a date or writing the note saves the draft here too.
          error:
              errorMessage(context, state) ??
              (saveFailed ? l10n.composeSaveFailed : null),
          onSewn: _seal,
          onSealed: _sealed,
        ),
      ),
    );
  }
}

/// Names a part of the page.
class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: Knit.of(
          context,
        ).label.copyWith(color: Theme.of(context).colorScheme.secondary),
      ),
    ),
  );
}
