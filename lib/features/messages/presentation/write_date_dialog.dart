import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../l10n/app_localizations.dart';
import 'opening_date.dart';

/// Types an opening [date], between [firstDate] and [lastDate], and its exact
/// [time], in the device's formats. Pops with the two together, always in the
/// future, or with nothing.
class WriteDateDialog extends ConsumerStatefulWidget {
  const WriteDateDialog({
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
  ConsumerState<WriteDateDialog> createState() => _WriteDateDialogState();
}

class _WriteDateDialogState extends ConsumerState<WriteDateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _time = TextEditingController();
  late DayPeriod _period = widget.time.period;
  late DateTime _date;
  bool _inPast = false;

  /// Whether the device writes times with AM and PM.
  late bool _twelveHours;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _twelveHours =
        hourFormat(
          of: MaterialLocalizations.of(context).timeOfDayFormat(
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          ),
        ) ==
        HourFormat.h;
    if (_time.text.isEmpty) _time.text = _written(widget.time);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  String _written(TimeOfDay time) {
    final hour = _twelveHours
        ? '${time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod}'
        : '${time.hour}'.padLeft(2, '0');
    return '$hour:${'${time.minute}'.padLeft(2, '0')}';
  }

  TimeOfDay? get _parsed =>
      parseTime(_time.text, period: _twelveHours ? _period : null);

  void _submit() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();
    final at = atTime(_date, _parsed!);
    if (at.isAfter(ref.read(clockProvider)())) {
      Navigator.pop(context, at);
    } else {
      setState(() => _inPast = true);
    }
  }

  void _edited() {
    if (_inPast) setState(() => _inPast = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final date = widget.date;
    return AlertDialog(
      title: Text(l10n.openingDateWrite),
      scrollable: true,
      content: Form(
        key: _formKey,
        onChanged: _edited,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InputDatePickerFormField(
              // A date chosen on an earlier day may have passed.
              initialDate: date == null || date.isBefore(widget.firstDate)
                  ? null
                  : date,
              firstDate: widget.firstDate,
              lastDate: widget.lastDate,
              autofocus: true,
              onDateSaved: (date) => _date = date,
              onDateSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _time,
              decoration: InputDecoration(
                labelText: l10n.openingDateTime,
                errorMaxLines: 3,
              ),
              keyboardType: TextInputType.datetime,
              textInputAction: TextInputAction.done,
              forceErrorText: _inPast ? l10n.validationDeliveryInPast : null,
              validator: (_) => _parsed == null
                  ? l10n.openingDateTimeInvalid(_written(evening))
                  : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_twelveHours) ...[
              const SizedBox(height: 12),
              SegmentedButton<DayPeriod>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: DayPeriod.am,
                    label: Text(material.anteMeridiemAbbreviation),
                  ),
                  ButtonSegment(
                    value: DayPeriod.pm,
                    label: Text(material.postMeridiemAbbreviation),
                  ),
                ],
                selected: {_period},
                onSelectionChanged: (selected) => setState(() {
                  _period = selected.single;
                  _inPast = false;
                }),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(material.okButtonLabel),
        ),
      ],
    );
  }
}
