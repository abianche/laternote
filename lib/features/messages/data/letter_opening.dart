/// When something being written will open, as chosen so far: at [deliverAt],
/// a device-local time that is null until picked, or, when
/// [opensWhenChosen], whenever the user chooses, as [openWhen] says. The one
/// not chosen is kept in case the user switches back.
typedef LetterOpening = ({
  DateTime? deliverAt,
  bool opensWhenChosen,
  String openWhen,
});

extension SealedOpening on LetterOpening {
  /// The time it is sealed with: null when the user chooses when it opens.
  DateTime? get sealedDeliverAt => opensWhenChosen ? null : deliverAt;

  /// The "open when…" note it is sealed with: trimmed, and null when it
  /// opens at a time.
  String? get sealedOpenWhen => opensWhenChosen ? openWhen.trim() : null;

  LetterOpening copyWith({
    DateTime? deliverAt,
    bool? opensWhenChosen,
    String? openWhen,
  }) => (
    deliverAt: deliverAt ?? this.deliverAt,
    opensWhenChosen: opensWhenChosen ?? this.opensWhenChosen,
    openWhen: openWhen ?? this.openWhen,
  );
}
