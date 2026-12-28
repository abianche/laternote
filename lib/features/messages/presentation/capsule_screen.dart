import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/app_error.dart';
import '../../../core/clock.dart';
import '../../../core/error_message.dart';
import '../../../core/limits.dart';
import '../../../core/ui/form_widgets.dart';
import '../../../core/ui/sew_to_seal.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../../app_lock/application/app_lock.dart';
import '../../backup/presentation/backup_prompt.dart';
import '../../notifications/presentation/notification_prompt.dart';
import '../application/guest_capsule.dart';
import '../application/guest_mode.dart';
import '../application/message_draft.dart';
import '../data/capsule_draft_repository.dart';
import '../data/letter_opening.dart';
import 'delivery_format.dart';
import 'guest_pages.dart';
import 'list_notice.dart';
import 'opening_fields.dart';
import 'sealing_scope.dart';

/// The guest-book capsule: starting one, the owner's page of the one in
/// progress, and, in guest mode, the pages guests write their letters on.
class CapsuleScreen extends ConsumerStatefulWidget {
  const CapsuleScreen({super.key});

  @override
  ConsumerState<CapsuleScreen> createState() => _CapsuleScreenState();
}

class _CapsuleScreenState extends ConsumerState<CapsuleScreen> {
  /// The capsule being sealed, still shown once the stored one is deleted.
  CapsuleDraft? _sealing;

  Future<bool> _seal(CapsuleDraft draft) async {
    setState(() => _sealing = draft);
    await ref.read(sealCapsuleControllerProvider.notifier).seal();
    if (!mounted) return false;
    if (!ref.read(sealCapsuleControllerProvider).hasError) return true;
    setState(() => _sealing = null);
    return false;
  }

  Future<void> _sealed() async {
    final deliverAt = _sealing!.opening.sealedDeliverAt;
    unawaited(HapticFeedback.heavyImpact());
    // One that opens when chosen never notifies.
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
              ? l10n.capsuleSealedWhenChosen
              : l10n.capsuleSealedUntil(formatDelivery(context, deliverAt)),
        ),
      ),
    );
    context.go(Routes.sealed);
  }

  @override
  Widget build(BuildContext context) {
    final capsule = ref.watch(guestCapsuleProvider);
    final l10n = AppLocalizations.of(context);

    final guests = ref.watch(guestModeProvider);
    if (_sealing ?? capsule.value case final draft? when !guests) {
      return SealingScope(
        sealing: _sealing != null,
        child: _CapsuleScaffold(
          title: draft.capsule.name,
          leading: _sealing == null,
          child: _OwnerPage(draft, onSeal: _seal, onSealed: _sealed),
        ),
      );
    }
    return switch (capsule) {
      AsyncData(value: null) => const _CapsuleScaffold(child: _StartForm()),
      AsyncData(value: final draft?) => GuestPages(draft),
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
/// change when it opens, sew it shut or discard it. It says how many letters
/// there are, never who wrote them or what they say.
class _OwnerPage extends ConsumerStatefulWidget {
  const _OwnerPage(
    this.draft, {
    required this.onSeal,
    required this.onSealed,
  });

  final CapsuleDraft draft;

  /// Seals the capsule once when it opens is checked, and returns whether it
  /// did.
  final Future<bool> Function(CapsuleDraft draft) onSeal;
  final VoidCallback onSealed;

  @override
  ConsumerState<_OwnerPage> createState() => _OwnerPageState();
}

class _OwnerPageState extends ConsumerState<_OwnerPage> {
  final _formKey = GlobalKey<FormState>();
  final _openingKey = GlobalKey();
  final _errorKey = GlobalKey();
  bool _showErrors = false;

  Future<void> _save(Future<void> saving) async {
    try {
      await saving;
    } on AppError catch (error) {
      if (mounted) _showError(context, error);
    }
  }

  Future<bool> _seal() async {
    final fieldsValid = _formKey.currentState!.validate();
    setState(() => _showErrors = true);
    // Read now: the note's last keystroke may not be built yet.
    final draft = ref.read(guestCapsuleProvider).requireValue!;
    if (!fieldsValid ||
        validateOpening(draft.opening, ref.read(clockProvider)()) != null) {
      unawaited(revealAfterBuild(_openingKey));
      return false;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final sealed = await widget.onSeal(draft);
    if (!sealed) unawaited(revealAfterBuild(_errorKey));
    return sealed;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final capsule = ref.read(guestCapsuleProvider.notifier);
    final count = widget.draft.letters.length;
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
              key: _openingKey,
              opening: widget.draft.opening,
              showErrors: _showErrors,
              onDeliverAt: (at) => _save(capsule.setOpening(deliverAt: at)),
              onOpensWhenChosen: (chosen) =>
                  _save(capsule.setOpening(opensWhenChosen: chosen)),
              onOpenWhen: (note) => _save(capsule.setOpening(openWhen: note)),
            ),
            const SizedBox(height: 24),
            SewToSeal(
              label: l10n.capsuleSeal,
              instruction: l10n.sewToSeal,
              sealingLabel: l10n.capsuleSealing,
              onSewn: count == 0 ? null : _seal,
              onSealed: widget.onSealed,
            ),
            FormErrorText(
              key: _errorKey,
              errorMessage(context, ref.watch(sealCapsuleControllerProvider)),
            ),
            if (count > 0) ...[
              const SizedBox(height: 16),
              Text(
                l10n.capsuleSealHint(count),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => _discard(context, ref),
              child: Text(l10n.capsuleDiscard),
            ),
          ],
        ),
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
