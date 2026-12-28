import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/error_message.dart';
import '../../../core/limits.dart';
import '../../../core/ui/form_widgets.dart';
import '../../../core/ui/letter_paper.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/knit.dart';
import '../../../l10n/app_localizations.dart';
import '../application/compose_controllers.dart';
import '../application/message_draft.dart';
import '../application/voice_controllers.dart';
import '../application/writing_prompts.dart';
import 'compose_bar.dart';
import 'letter_image.dart';
import 'voice_recorder_card.dart';
import 'writing_prompt_card.dart';

/// Edits the device-local draft. "Seal…" leads to the review screen, where
/// the user seals it. It stays in a bar at the bottom, with what can be added
/// to the letter.
class ComposeScreen extends ConsumerWidget {
  const ComposeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(composeDraftProvider);
    return switch (draft) {
      AsyncData() => const _ComposeForm(),
      _ => Scaffold(
        appBar: const _ComposeAppBar(),
        body: Woven(
          child: Center(
            child: draft.hasError
                ? Text(errorMessage(context, draft)!)
                : const CircularProgressIndicator(),
          ),
        ),
      ),
    };
  }
}

class _ComposeAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const _ComposeAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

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
    return AppBar(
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
  final _letterKey = GlobalKey();
  final _voiceKey = GlobalKey();
  final _imageKey = GlobalKey();
  final _placeKey = GlobalKey();
  late final _bodyController = TextEditingController(
    text: ref.read(composeDraftProvider).requireValue.body,
  );
  // Built up front: the place field isn't always shown, but dispose still
  // needs it.
  late final TextEditingController _placeController;
  late final AppLifecycleListener _lifecycle;

  /// Whether the place card is shown: opened from the bar or restored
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
    super.dispose();
  }

  /// Closes a place card left blank.
  void _closePlace() {
    if (_placeController.text.isNotEmpty) {
      _placeController.clear();
      ref.read(composeDraftProvider.notifier).setPlace('');
    }
    setState(() => _placeOpen = false);
  }

  void _openPlace() {
    setState(() => _placeOpen = true);
    unawaited(revealAfterBuild(_placeKey));
  }

  /// While recording, the button that ends it is at the card's end.
  void _showVoice() {
    final recording =
        ref.read(voiceRecorderProvider).phase == RecorderPhase.recording;
    unawaited(revealAfterBuild(_voiceKey, end: recording));
  }

  /// Shows the card of an [image] just added, once its height is known.
  Future<void> _showImage(Uint8List image) async {
    // One that can't be decoded gets the card's placeholder.
    await precacheImage(MemoryImage(image), context, onError: (_, _) {});
    await revealAfterBuild(_imageKey);
  }

  /// Checks the text and place, showing the first that isn't valid; when the
  /// letter opens is chosen on review.
  void _review() {
    if (_formKey.currentState!.validate()) {
      context.go(Routes.composeReview);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final bodyValid = validateBody(_bodyController.text) == null;
    // The error is below the field.
    unawaited(revealAfterBuild(bodyValid ? _placeKey : _letterKey, end: true));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final knit = Knit.of(context);
    final draft = ref.watch(composeDraftProvider).requireValue;
    final saveFailed = ref.watch(draftSaveFailedProvider);
    final attaching = ref.watch(attachImageControllerProvider).isLoading;
    final hasVoice =
        ref.watch(
          voiceRecorderProvider.select(
            (r) => r.phase == RecorderPhase.recording,
          ),
        ) ||
        draft.audio != null;
    final showPrompt =
        _untouched &&
        ref.watch(writingPromptsEnabledProvider).value == true &&
        ref.watch(writingPromptProvider) != null;
    ref.listen(voiceRecorderProvider.select((r) => r.phase), (_, next) {
      if (next == RecorderPhase.recording) _showVoice();
    });
    ref.listen(composeDraftProvider.select((d) => d.value?.image), (
      previous,
      next,
    ) {
      if (previous == null && next != null) unawaited(_showImage(next));
    });
    ref.listen(attachImageControllerProvider, (_, next) {
      if (next.isLoading) unawaited(revealAfterBuild(_imageKey));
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

    final form = Form(
      key: _formKey,
      // Not a lazy list: the status line below the letter is always built.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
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
              key: _letterKey,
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
            if (!saveFailed) ...[
              const SizedBox(height: 12),
              Text(
                l10n.composeSavedLocally,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            // Each card shows once its item is added, from the bar.
            VoiceRecorderCard(key: _voiceKey),
            if (hasVoice) const SizedBox(height: 16),
            if (draft.image case final image?) ...[
              LetterImage(
                key: _imageKey,
                image,
                onRemove: () =>
                    ref.read(composeDraftProvider.notifier).setImage(null),
              ),
              const SizedBox(height: 16),
            ] else if (attaching) ...[
              _AddingImageCard(key: _imageKey),
              const SizedBox(height: 16),
            ],
            if (_placeOpen)
              _PlaceCard(
                key: _placeKey,
                controller: _placeController,
                // Shown blank only when opened from the bar.
                autofocus: draft.sealedPlace == null,
                onLeftBlank: _closePlace,
              ),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: const _ComposeAppBar(),
      body: Woven(child: form),
      bottomNavigationBar: ComposeBar(
        placeOpen: _placeOpen,
        onAddPlace: _openPlace,
        onShowVoice: _showVoice,
        onShowImage: () => revealAfterBuild(_imageKey),
        onShowPlace: () => revealAfterBuild(_placeKey),
        onSeal: _review,
      ),
    );
  }
}

/// A one-line stitched card for where the letter is written; a tap anywhere
/// on the card edits it. Optional; leaving it blank calls [onLeftBlank].
class _PlaceCard extends ConsumerStatefulWidget {
  const _PlaceCard({
    super.key,
    required this.controller,
    required this.autofocus,
    required this.onLeftBlank,
  });

  final TextEditingController controller;

  /// Takes the focus when it appears, also from the letter.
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
    // A field's own autofocus does nothing while another has the focus.
    if (widget.autofocus) _focus.requestFocus();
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

/// A stitched card with a spinner while the picked image is being added.
class _AddingImageCard extends StatelessWidget {
  const _AddingImageCard({super.key});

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
