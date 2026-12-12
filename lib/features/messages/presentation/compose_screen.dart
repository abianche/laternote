import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/clock.dart';
import '../../../core/error_message.dart';
import '../../../core/limits.dart';
import '../../../core/ui/letter_paper.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/date_patch.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/button_seal.dart';
import '../../../l10n/app_localizations.dart';
import '../application/compose_controllers.dart';
import '../application/message_draft.dart';
import '../application/voice_controllers.dart';
import '../application/writing_prompts.dart';
import '../data/device_timezone.dart';
import 'delivery_format.dart';
import 'letter_image.dart';
import 'voice_recorder_card.dart';
import 'writing_prompt_card.dart';

/// Edits the device-local draft. "Seal…" leads to the review screen, where
/// the user seals it.
class ComposeScreen extends ConsumerWidget {
  const ComposeScreen({super.key});

  Future<void> _discard(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.composeDiscardTitle),
        content: Text(l10n.composeDiscardContent),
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
    if (confirmed != true || !context.mounted) return;
    await ref.read(voiceRecorderProvider.notifier).cancel();
    if (!context.mounted) return;
    await ref.read(composeDraftProvider.notifier).clear();
    if (context.mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(composeDraftProvider);
    // Discarding mid-attach would let the image be saved after the draft is
    // gone.
    final attaching = ref.watch(attachImageControllerProvider).isLoading;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.composeTitle),
        actions: [
          IconButton(
            tooltip: l10n.composeDiscardTooltip,
            icon: const Icon(Icons.delete_outline),
            onPressed: draft.hasValue && !attaching
                ? () => _discard(context, ref)
                : null,
          ),
        ],
      ),
      body: Woven(
        child: switch (draft) {
          AsyncData() => const _ComposeForm(),
          AsyncError() => Center(child: Text(errorMessage(context, draft)!)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _ComposeForm extends ConsumerStatefulWidget {
  const _ComposeForm();

  @override
  ConsumerState<_ComposeForm> createState() => _ComposeFormState();
}

class _ComposeFormState extends ConsumerState<_ComposeForm> {
  final _formKey = GlobalKey<FormState>();
  late final _bodyController = TextEditingController(
    text: ref.read(composeDraftProvider).requireValue.body,
  );
  // Built up front: their fields aren't always shown, but dispose still
  // needs them.
  late final TextEditingController _placeController;
  late final TextEditingController _openWhenController;
  late final AppLifecycleListener _lifecycle;
  bool _showDeliveryError = false;

  /// Whether the place card is shown: opened from its button or restored
  /// with the draft. Only leaving it blank closes it, so clearing it while
  /// typing doesn't.
  late bool _placeOpen;

  /// A prompt is offered only on a letter that was empty when compose
  /// opened, until the first keystroke.
  late bool _untouched = _bodyController.text.isEmpty;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(composeDraftProvider).requireValue;
    _placeController = TextEditingController(text: draft.place);
    _placeOpen = draft.sealedPlace != null;
    _openWhenController = TextEditingController(
      text: ref.read(composeDraftProvider).requireValue.openWhen,
    );
    // The OS may kill a backgrounded app before a delayed save runs.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        ref.read(composeDraftProvider.notifier).flush();
        ref.read(voiceRecorderProvider.notifier).stop();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _bodyController.dispose();
    _placeController.dispose();
    _openWhenController.dispose();
    super.dispose();
  }

  /// Turns a place card left blank back into its button.
  void _closePlace() {
    if (_placeController.text.isNotEmpty) {
      _placeController.clear();
      ref.read(composeDraftProvider.notifier).setPlace('');
    }
    setState(() => _placeOpen = false);
  }

  Future<void> _pickDelivery() async {
    // Closing a dialog refocuses the field that had focus, reopening the
    // keyboard over the screen.
    FocusManager.instance.primaryFocus?.unfocus();
    final now = ref.read(clockProvider)();
    final current = ref.read(composeDraftProvider).requireValue.deliverAt;
    final date = await showDatePicker(
      context: context,
      initialDate: current ?? now.add(const Duration(days: 1)),
      firstDate: DateUtils.dateOnly(now),
      lastDate: DateTime(now.year + 100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current ?? now),
    );
    if (time == null) return;
    ref
        .read(composeDraftProvider.notifier)
        .setDeliverAt(
          DateTime(date.year, date.month, date.day, time.hour, time.minute),
        );
    setState(() => _showDeliveryError = true);
  }

  void _review() {
    final bodyValid = _formKey.currentState!.validate();
    final draft = ref.read(composeDraftProvider).requireValue;
    // The "open when…" note is a form field, checked with the text.
    final deliveryValid =
        draft.opensWhenChosen ||
        validateDeliverAt(draft.deliverAt, ref.read(clockProvider)()) == null;
    setState(() => _showDeliveryError = true);
    if (bodyValid && deliveryValid) context.go(Routes.composeReview);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final knit = Knit.of(context);
    final draft = ref.watch(composeDraftProvider).requireValue;
    final saveFailed = ref.watch(draftSaveFailedProvider);
    final timezone = ref.watch(deviceTimezoneProvider).value;
    final deliverAt = draft.deliverAt;
    final deliveryError = _showDeliveryError && !draft.opensWhenChosen
        ? validateDeliverAt(deliverAt, ref.read(clockProvider)())
        : null;
    final recording = ref.watch(
      voiceRecorderProvider.select((r) => r.phase != RecorderPhase.idle),
    );
    final attaching = ref.watch(attachImageControllerProvider);
    final hasVoice =
        ref.watch(
          voiceRecorderProvider.select(
            (r) => r.phase == RecorderPhase.recording,
          ),
        ) ||
        draft.audio != null;
    final placeShown = _placeOpen;
    final showPrompt =
        _untouched &&
        ref.watch(writingPromptsEnabledProvider).value == true &&
        ref.watch(writingPromptProvider) != null;
    ref.listen(attachImageControllerProvider, (_, next) {
      if (errorMessage(context, next) case final message?) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            action: SnackBarAction(
              label: l10n.commonRetry,
              onPressed: ref.read(attachImageControllerProvider.notifier).pick,
            ),
          ),
        );
      }
    });

    return Form(
      key: _formKey,
      // Not a lazy list: the status line below the letter is always built.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  alignment: Alignment.topCenter,
                  child: child,
                ),
              ),
              child: showPrompt
                  ? const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: WritingPromptCard(),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            LetterPaper(
              child: TextFormField(
                controller: _bodyController,
                style: knit.letter,
                // Written straight onto the paper's rules: no field chrome.
                decoration: InputDecoration(
                  hintText: l10n.composeBodyHint,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                minLines: 10,
                maxLines: null,
                maxLength: maxMessageLength,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) {
                  final problem = validateBody(value);
                  return problem == null ? null : validationText(l10n, problem);
                },
                onChanged: (body) {
                  if (_untouched) setState(() => _untouched = false);
                  ref.read(composeDraftProvider.notifier).setBody(body);
                },
              ),
            ),
            const SizedBox(height: 16),
            // Each card shows once its item is added; until then its button
            // is in the row below.
            const VoiceRecorderCard(),
            if (hasVoice) const SizedBox(height: 16),
            if (draft.image case final image?) ...[
              LetterImage(
                image,
                onRemove: () =>
                    ref.read(composeDraftProvider.notifier).setImage(null),
              ),
              const SizedBox(height: 16),
            ] else if (attaching.isLoading) ...[
              const _AddingImageCard(),
              const SizedBox(height: 16),
            ],
            if (placeShown) ...[
              _PlaceCard(
                controller: _placeController,
                // Shown blank only when opened from its button.
                autofocus: draft.sealedPlace == null,
                onLeftBlank: _closePlace,
              ),
              const SizedBox(height: 16),
            ],
            if (!hasVoice ||
                draft.image == null && !attaching.isLoading ||
                !placeShown) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!hasVoice) const VoiceRecordButton(),
                  if (draft.image == null && !attaching.isLoading)
                    IconButton.outlined(
                      tooltip: l10n.composeAddImage,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      onPressed: ref
                          .read(attachImageControllerProvider.notifier)
                          .pick,
                    ),
                  if (!placeShown)
                    IconButton.outlined(
                      tooltip: l10n.composeAddPlace,
                      icon: const Icon(Icons.place_outlined),
                      onPressed: () => setState(() => _placeOpen = true),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(l10n.composeOpensOnDate),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.favorite_border),
                  label: Text(l10n.composeOpensWhenChosen),
                ),
              ],
              selected: {draft.opensWhenChosen},
              onSelectionChanged: (selected) => ref
                  .read(composeDraftProvider.notifier)
                  .setOpensWhenChosen(selected.single),
            ),
            const SizedBox(height: 12),
            if (draft.opensWhenChosen)
              _OpenWhenCard(controller: _openWhenController)
            else
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _pickDelivery,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    child: Row(
                      children: [
                        DatePatch(date: deliverAt, size: 64),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.composeDeliverOn,
                                style: knit.label.copyWith(
                                  color: theme.colorScheme.secondary,
                                ),
                              ),
                              Text(
                                deliverAt == null
                                    ? l10n.composePickDateTime
                                    : formatDelivery(
                                        context,
                                        deliverAt,
                                        timezone,
                                      ),
                                style: theme.textTheme.bodyLarge,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.edit_calendar_outlined,
                          color: theme.hintColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (deliveryError != null)
              Text(
                validationText(l10n, deliveryError),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            const SizedBox(height: 24),
            FilledButton.icon(
              // What is being recorded or attached isn't in the draft yet.
              onPressed: recording || attaching.isLoading ? null : _review,
              // A cream disc so the red sewn button shows on the red one.
              icon: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.onPrimary,
                  shape: BoxShape.circle,
                ),
                child: const Padding(
                  padding: EdgeInsets.all(1),
                  child: ButtonSeal(size: 22),
                ),
              ),
              label: Text(l10n.composeSeal),
            ),
            const SizedBox(height: 8),
            Text(
              saveFailed ? l10n.composeSaveFailed : l10n.composeSavedLocally,
              style: theme.textTheme.bodySmall?.copyWith(
                color: saveFailed
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// A one-line stitched card for where the letter is written; a tap anywhere
/// on the card edits it. Optional; leaving it blank calls [onLeftBlank].
class _PlaceCard extends ConsumerStatefulWidget {
  const _PlaceCard({
    required this.controller,
    required this.autofocus,
    required this.onLeftBlank,
  });

  final TextEditingController controller;
  final bool autofocus;
  final VoidCallback onLeftBlank;

  @override
  ConsumerState<_PlaceCard> createState() => _PlaceCardState();
}

class _PlaceCardState extends ConsumerState<_PlaceCard> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!_focus.hasFocus && widget.controller.text.trim().isEmpty) {
      widget.onLeftBlank();
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final text = theme.textTheme.bodyLarge;
    return Card(
      margin: EdgeInsets.zero,
      // No ink: a highlight would stay on the card while typing.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _focus.requestFocus,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(Icons.place_outlined, color: theme.colorScheme.secondary),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  style: text,
                  decoration: InputDecoration(
                    hintText: l10n.composePlaceHint,
                    hintStyle: text?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    isDense: true,
                    // Typed straight onto the card, like the letter body.
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                  ),
                  maxLength: maxPlaceLength,
                  // Enforced without a counter to keep the card one line;
                  // the validator still explains a place that is too long.
                  buildCounter: (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) => null,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) {
                    final problem = validatePlace(value);
                    return problem == null
                        ? null
                        : validationText(l10n, problem);
                  },
                  onChanged: ref.read(composeDraftProvider.notifier).setPlace,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A stitched card, styled like the place one, for the "open when…" note of
/// a letter that opens when the user chooses. Required when it is shown.
class _OpenWhenCard extends ConsumerWidget {
  const _OpenWhenCard({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final text = theme.textTheme.bodyLarge;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(Icons.favorite_border, color: theme.colorScheme.secondary),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: controller,
                style: text,
                decoration: InputDecoration(
                  hintText: l10n.composeOpenWhenHint,
                  hintStyle: text?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  isDense: true,
                  // Typed straight onto the card, like the place.
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                ),
                maxLength: maxOpenWhenLength,
                // Enforced without a counter to keep the card one line.
                buildCounter: (
                  _, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) => null,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) {
                  final problem = validateOpenWhen(value);
                  return problem == null ? null : validationText(l10n, problem);
                },
                onChanged: ref.read(composeDraftProvider.notifier).setOpenWhen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A stitched card with a spinner while the picked image is being added.
class _AddingImageCard extends StatelessWidget {
  const _AddingImageCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            // Icon-sized, like the other cards' icons.
            const SizedBox.square(
              dimension: 24,
              child: Padding(
                padding: EdgeInsets.all(2),
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                AppLocalizations.of(context).composeAddingImage,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
