import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/error_message.dart';
import '../../../core/limits.dart';
import '../../../core/ui/date_patch.dart';
import '../../../core/ui/knit.dart';
import '../../../l10n/app_localizations.dart';
import '../application/compose_controllers.dart';
import '../application/message_draft.dart';
import '../data/device_timezone.dart';
import 'delivery_format.dart';

/// When the draft opens: "On a date" with its date and time, or "When I
/// choose" with an "open when…" note. Both are kept in the draft while the
/// other is chosen. The note is a form field, checked with the enclosing
/// [Form]; the date's error shows once one is picked or [showErrors] is set.
class OpeningFields extends ConsumerStatefulWidget {
  const OpeningFields({super.key, required this.showErrors});

  final bool showErrors;

  @override
  ConsumerState<OpeningFields> createState() => _OpeningFieldsState();
}

class _OpeningFieldsState extends ConsumerState<OpeningFields> {
  // Built up front: the field isn't shown while a date is chosen, but
  // dispose still needs it.
  late final TextEditingController _openWhenController;
  bool _picked = false;

  @override
  void initState() {
    super.initState();
    _openWhenController = TextEditingController(
      text: ref.read(composeDraftProvider).requireValue.openWhen,
    );
  }

  @override
  void dispose() {
    _openWhenController.dispose();
    super.dispose();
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
    if (time == null || !mounted) return;
    ref
        .read(composeDraftProvider.notifier)
        .setDeliverAt(
          DateTime(date.year, date.month, date.day, time.hour, time.minute),
        );
    setState(() => _picked = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final knit = Knit.of(context);
    final draft = ref.watch(composeDraftProvider).requireValue;
    final timezone = ref.watch(deviceTimezoneProvider).value;
    final deliverAt = draft.deliverAt;
    final deliveryError =
        (widget.showErrors || _picked) && !draft.opensWhenChosen
        ? validateDeliverAt(deliverAt, ref.read(clockProvider)())
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                                : formatDelivery(context, deliverAt, timezone),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.edit_calendar_outlined, color: theme.hintColor),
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
      ],
    );
  }
}

/// A stitched card for the "open when…" note of a letter that opens when
/// the user chooses. Required when it is shown.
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
                  // Typed straight onto the card.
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
