import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_error.dart';
import '../../../core/clock.dart';
import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/message_draft.dart';
import 'opening_date.dart';

/// Picks an opening [date], between [firstDate] and [lastDate], on a calendar
/// and its exact [time] on a clock. Pops with the two together, always in the
/// future, or with nothing.
class ExactDateDialog extends ConsumerStatefulWidget {
  const ExactDateDialog({
    super.key,
    required this.date,
    required this.time,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime? date;
  final TimeOfDay time;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  ConsumerState<ExactDateDialog> createState() => _ExactDateDialogState();
}

class _ExactDateDialogState extends ConsumerState<ExactDateDialog> {
  // A date chosen on an earlier day may have passed.
  late DateTime? _date = switch (widget.date) {
    final date? when !date.isBefore(widget.firstDate) => date,
    _ => null,
  };
  late TimeOfDay _time = widget.time;
  ValidationProblem? _problem;

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
    );
    if (date == null || !mounted) return;
    setState(() {
      _date = date;
      _problem = null;
    });
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: _time);
    if (time == null || !mounted) return;
    setState(() {
      _time = time;
      _problem = null;
    });
  }

  void _submit() {
    final date = _date;
    final at = date == null ? null : atTime(date, _time);
    final problem = validateDeliverAt(at, ref.read(clockProvider)());
    if (problem == null) {
      Navigator.pop(context, at);
    } else {
      setState(() => _problem = problem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final date = _date;
    final problem = _problem;
    final error = problem == null ? null : validationText(l10n, problem);
    return AlertDialog(
      title: Text(l10n.openingDateExact),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PickerField(
            label: l10n.openingDateDay,
            value: date == null ? null : material.formatFullDate(date),
            icon: Icons.event_outlined,
            error: date == null ? error : null,
            onTap: _pickDate,
          ),
          const SizedBox(height: 16),
          _PickerField(
            label: l10n.openingDateTime,
            value: material.formatTimeOfDay(
              _time,
              alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                context,
              ),
            ),
            icon: Icons.schedule,
            error: date == null ? null : error,
            onTap: _pickTime,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        TextButton(onPressed: _submit, child: Text(material.okButtonLabel)),
      ],
    );
  }
}

/// Looks like a text field, but a tap opens a picker instead of the keyboard.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.error,
    required this.onTap,
  });

  final String label;
  final String? value;
  final IconData icon;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          onTap: onTap,
          child: InputDecorator(
            isEmpty: value == null,
            decoration: InputDecoration(
              labelText: label,
              suffixIcon: Icon(icon),
              errorText: error,
              errorMaxLines: 3,
            ),
            child: value == null
                ? null
                : Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ),
      ),
    );
  }
}
