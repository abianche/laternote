import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/app_error.dart';
import '../../../core/clock.dart';
import '../../../core/error_message.dart';
import '../../../core/limits.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/form_widgets.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../../app_lock/application/app_lock.dart';
import '../../backup/presentation/backup_prompt.dart';
import '../../notifications/presentation/notification_prompt.dart';
import '../application/guest_capsule.dart';
import '../application/guest_mode.dart';
import '../application/message_draft.dart';
import '../data/capsule_draft_repository.dart';
import '../data/device_timezone.dart';
import '../data/letter_opening.dart';
import 'delivery_format.dart';
import 'guest_pages.dart';
import 'list_notice.dart';
import 'opening_fields.dart';

/// The guest-book capsule: starting one, the owner's page of the one in
/// progress, and, in guest mode, the pages guests write their letters on.
class CapsuleScreen extends ConsumerWidget {
  const CapsuleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capsule = ref.watch(guestCapsuleProvider);
    final sealing = ref.watch(sealCapsuleControllerProvider);
    final l10n = AppLocalizations.of(context);

    ref.listen(sealCapsuleControllerProvider, (_, next) async {
      final LetterOpening opening;
      if (next case AsyncData(:final value?)) {
        opening = value;
      } else {
        return;
      }
      // One that opens when chosen never notifies.
      if (opening.sealedDeliverAt != null) {
        await offerNotifications(context, ref);
        if (!context.mounted) return;
      }
      await offerBackup(context, ref);
      if (!context.mounted) return;
      final timezone = ref.read(deviceTimezoneProvider).value;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(switch (opening.sealedDeliverAt) {
            null => l10n.capsuleSealedWhenChosen,
            final at => l10n.capsuleSealedUntil(
              formatDelivery(context, at, timezone),
            ),
          }),
        ),
      );
      context.go(Routes.sealed);
    });

    // Once sealed the capsule is gone, until the listener above moves on.
    if (sealing.isLoading || sealing.value != null) {
      return PopScope(
        canPop: false,
        child: _CapsuleScaffold(
          leading: false,
          child: ListNotice(
            illustration: const Envelope(width: 120),
            text: l10n.capsuleSealing,
          ),
        ),
      );
    }
    return switch (capsule) {
      AsyncData(value: null) => const _CapsuleScaffold(child: _StartForm()),
      AsyncData(value: final draft?) =>
        ref.watch(guestModeProvider)
            ? GuestPages(draft)
            : _CapsuleScaffold(
                title: draft.capsule.name,
                child: _OwnerPage(draft),
              ),
      AsyncError() when !capsule.isLoading => _CapsuleScaffold(
        child: ListNotice(
          icon: Icons.error_outline,
          text: errorMessage(context, capsule)!,
          action: Column(
            children: [
              TextButton(
                onPressed: () => ref.invalidate(guestCapsuleProvider),
                child: Text(l10n.commonRetry),
              ),
              TextButton(
                onPressed: () => _discard(context, ref),
                child: Text(l10n.capsuleDiscard),
              ),
            ],
          ),
        ),
      ),
      _ => const _CapsuleScaffold(
        child: Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _CapsuleScaffold extends StatelessWidget {
  const _CapsuleScaffold({
    this.title,
    this.leading = true,
    required this.child,
  });

  final String? title;

  /// Whether there is a back button.
  final bool leading;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title ?? AppLocalizations.of(context).capsuleTitle),
      automaticallyImplyLeading: leading,
    ),
    body: Woven(child: child),
  );
}

/// Shows why [error] happened in a snack bar.
void _showError(BuildContext context, AppError error) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(appErrorText(AppLocalizations.of(context), error)),
      ),
    );
}

/// Asks, then deletes the capsule with its letters and goes home.
Future<void> _discard(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.capsuleDiscardTitle),
      content: Text(l10n.capsuleDiscardContent),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.capsuleDiscard),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await ref.read(guestCapsuleProvider.notifier).discard();
    if (context.mounted) context.go(Routes.home);
  } on AppError catch (error) {
    if (context.mounted) _showError(context, error);
  }
}

/// Names a new capsule and chooses when it opens. Starting it hands the
/// phone to the first guest.
class _StartForm extends ConsumerStatefulWidget {
  const _StartForm();

  @override
  ConsumerState<_StartForm> createState() => _StartFormState();
}

class _StartFormState extends ConsumerState<_StartForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  LetterOpening _opening = (
    deliverAt: null,
    opensWhenChosen: false,
    openWhen: '',
  );
  bool _showErrors = false;
  bool _starting = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final fieldsValid = _formKey.currentState!.validate();
    setState(() => _showErrors = true);
    if (!fieldsValid ||
        validateOpening(_opening, ref.read(clockProvider)()) != null) {
      return;
    }
    setState(() => _starting = true);
    final guests = ref.read(guestModeProvider.notifier);
    try {
      await ref.read(guestCapsuleProvider.notifier).start(_name.text, _opening);
      guests.enter();
    } on AppError catch (error) {
      if (!mounted) return;
      _showError(context, error);
      setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            l10n.capsuleIntro,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _name,
            decoration: InputDecoration(
              labelText: l10n.capsuleNameLabel,
              hintText: l10n.capsuleNameHint,
            ),
            maxLength: maxCapsuleNameLength,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            validator: (value) {
              final problem = validateCapsuleName(value ?? '');
              return problem == null ? null : validationText(l10n, problem);
            },
          ),
          const SizedBox(height: 16),
          OpeningFields(
            opening: _opening,
            showErrors: _showErrors,
            onDeliverAt: (at) =>
                setState(() => _opening = _opening.copyWith(deliverAt: at)),
            onOpensWhenChosen: (chosen) => setState(
              () => _opening = _opening.copyWith(opensWhenChosen: chosen),
            ),
            onOpenWhen: (note) =>
                setState(() => _opening = _opening.copyWith(openWhen: note)),
          ),
          const SizedBox(height: 24),
          SubmitButton(
            label: l10n.capsuleStart,
            isLoading: _starting,
            onPressed: _start,
          ),
        ],
      ),
    );
  }
}

/// The owner's page of the capsule in progress: hand the phone to guests,
/// change when it opens, seal it or discard it. It says how many letters
/// there are, never who wrote them or what they say.
class _OwnerPage extends ConsumerStatefulWidget {
  const _OwnerPage(this.draft);

  final CapsuleDraft draft;

  @override
  ConsumerState<_OwnerPage> createState() => _OwnerPageState();
}

class _OwnerPageState extends ConsumerState<_OwnerPage> {
  final _formKey = GlobalKey<FormState>();
  bool _showErrors = false;

  Future<void> _save(Future<void> saving) async {
    try {
      await saving;
    } on AppError catch (error) {
      if (mounted) _showError(context, error);
    }
  }

  Future<void> _seal() async {
    final fieldsValid = _formKey.currentState!.validate();
    setState(() => _showErrors = true);
    // Read now: the note's last keystroke may not be built yet.
    final draft = ref.read(guestCapsuleProvider).requireValue!;
    if (!fieldsValid ||
        validateOpening(draft.opening, ref.read(clockProvider)()) != null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.capsuleSealTitle),
        content: Text(l10n.capsuleSealContent(draft.letters.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.capsuleSeal),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    unawaited(ref.read(sealCapsuleControllerProvider.notifier).seal());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final capsule = ref.read(guestCapsuleProvider.notifier);
    final count = widget.draft.letters.length;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            l10n.capsuleLettersSoFar(count),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.capsuleNotSealedYet,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: ref.read(guestModeProvider.notifier).enter,
            child: Text(l10n.capsuleHandToGuests),
          ),
          const SizedBox(height: 24),
          OpeningFields(
            opening: widget.draft.opening,
            showErrors: _showErrors,
            onDeliverAt: (at) => _save(capsule.setOpening(deliverAt: at)),
            onOpensWhenChosen: (chosen) =>
                _save(capsule.setOpening(opensWhenChosen: chosen)),
            onOpenWhen: (note) => _save(capsule.setOpening(openWhen: note)),
          ),
          FormErrorText(
            errorMessage(context, ref.watch(sealCapsuleControllerProvider)),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: count == 0 ? null : _seal,
            child: Text(l10n.capsuleSeal),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => _discard(context, ref),
            child: Text(l10n.capsuleDiscard),
          ),
        ],
      ),
    );
  }
}

/// Gives the phone back to its owner: asks for the device's own unlock when
/// the app lock is on, and otherwise only to confirm.
Future<void> leaveGuestMode(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final lock = ref.read(appLockProvider.notifier);
  final guests = ref.read(guestModeProvider.notifier);
  final locked = ref.read(appLockProvider).value?.isOn ?? true;
  try {
    final leave = locked
        ? await lock.confirmOwner((
            title: l10n.capsuleForOwner,
            reason: l10n.capsuleUnlockReason,
          ))
        : await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(l10n.capsuleLeaveTitle),
                  content: Text(l10n.capsuleLeaveContent),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(l10n.commonCancel),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(l10n.capsuleLeave),
                    ),
                  ],
                ),
              ) ??
              false;
    if (leave) guests.leave();
  } on AppError catch (error) {
    if (context.mounted) _showError(context, error);
  }
}
