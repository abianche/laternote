import '../../../core/database.dart';
import '../../../core/limits.dart';
import 'capsule.dart';
import 'sample_attachments_repository.dart';

/// One set of letters for trying out a development build: every kind of
/// letter, in every state. Dates are relative to [now] and IDs come from
/// [newId], so each set is new. The texts are sample data, so they aren't
/// localized.
List<LetterRow> sampleLetters({
  required DateTime now,
  required String Function() newId,
  required String timezone,
  required SampleAttachments attachments,
}) => _SampleLetters(now.toLocal(), newId, timezone, attachments).build();

class _SampleLetters {
  _SampleLetters(this._now, this._newId, this._timezone, this._attachments);

  final DateTime _now;
  final String Function() _newId;
  final String _timezone;
  final SampleAttachments _attachments;

  List<LetterRow> build() => [
    ..._sealed(),
    ..._ready(),
    ..._opened(),
    ..._capsules(),
  ];

  List<LetterRow> _sealed() => [
    _letter(
      'This one opens about two minutes after it was added.',
      written: _day(days: -1),
      opens: _now.add(const Duration(minutes: 2)),
    ),
    _letter(
      'Good morning! Did you sleep well?',
      written: _day(days: -3),
      opens: _day(days: 1),
      image: true,
    ),
    _letter(
      'The new job starts today. Listen first, and take the stairs.',
      written: _day(days: -10),
      opens: _day(days: 18),
      audio: true,
    ),
    _letter(
      'Happy birthday! I asked everyone to keep the cake a secret.',
      written: _day(days: -20),
      opens: _day(days: 40),
      sender: 'Marta',
    ),
    _letter(
      'Is the lemon tree still on the balcony?',
      written: _day(months: -2),
      opens: _day(months: 5),
      place: 'On the balcony, Turin',
    ),
    _letter(
      _paragraphs,
      written: _day(months: -1),
      opens: _day(years: 1, months: 4),
      image: true,
      audio: true,
      place: 'Kitchen table',
    ),
    _letter(
      'You have felt like this before, and it passed.',
      written: _day(days: -6),
      openWhen: 'Open when you feel sad',
    ),
    _letter(
      'Breathe. You packed everything, and the keys are in your pocket.',
      written: _day(days: -8),
      openWhen: _longOpenWhen,
    ),
  ];

  List<LetterRow> _ready() => [
    _letter(
      'You made it to the end of the week. 🎉',
      written: _day(months: -3),
      opens: _day(days: -1),
    ),
    _letter(
      'I hope the move went well. Call me when the boxes are gone.',
      written: _day(months: -4),
      opens: _day(days: -2),
      sender: 'Luca',
    ),
    _letter(
      'This is the view I wanted you to remember.',
      written: _day(months: -6),
      opens: _day(days: -3),
      image: true,
    ),
    _letter(
      'I recorded this instead of writing it all down.',
      written: _day(months: -7),
      opens: _day(days: -4),
      audio: true,
    ),
    _letter(
      'The café by the station. You always sit by the window.',
      written: _day(months: -8),
      opens: _day(days: -5),
      place: 'Café by the station',
    ),
    _letter(
      'A picture, a tune and a place, all from the same afternoon.',
      written: _day(months: -9),
      opens: _day(days: -6),
      image: true,
      audio: true,
      place: 'Lake Orta',
    ),
  ];

  List<LetterRow> _opened() => [
    _read(
      'Remember the sunset from the last evening.',
      written: 8,
      opened: 1,
      image: true,
    ),
    _read(
      'I was humming this all day.',
      written: 10,
      opened: 2,
      audio: true,
    ),
    _read(
      'We got lost twice and it was the best part of the trip.',
      written: 14,
      opened: 3,
      image: true,
      audio: true,
      place: 'Lake Orta',
      reply: 'We went back this summer, and got lost again.',
    ),
    _read(_paragraphs, written: 15, opened: 4, place: 'Kitchen table'),
    _read('🧶🌻☕️ 👩‍👩‍👧 🏔️ ❤️\nNo words today.', written: 17, opened: 5),
    _read(_longest, written: 18, opened: 6),
    _read(
      'Did you finish the scarf?',
      written: 20,
      opened: 7,
      reply: 'Yes! It is far too long, and I wear it every day.',
    ),
    _read(
      'You were right about the blue paint.',
      written: 22,
      opened: 9,
      sender: 'Marta',
    ),
    _read(
      'You opened this because you needed it. Go for a walk.',
      written: 25,
      opened: 11,
      openWhen: 'Open when you need a break',
    ),
    for (final (i, (text, place)) in _shortLetters.indexed)
      _read(
        text,
        written: 24 + i * 2,
        opened: 2 + i,
        place: place,
      ),
  ];

  List<LetterRow> _capsules() => [
    ..._capsule(
      'Ten years of us',
      _guests,
      written: _day(days: -12),
      opens: _day(months: 8),
    ),
    ..._capsule(
      'For a rainy Sunday',
      _guests.take(3),
      written: _day(days: -15),
      openWhen: 'Open when it rains on a Sunday',
    ),
    ..._capsule(
      'Graduation day',
      _guests.take(4),
      written: _day(months: -5),
      opens: _day(days: -2),
    ),
    ..._capsule(
      'Summer at the lake',
      _guests,
      written: _day(months: -16),
      opens: _day(months: -4),
      openedAt: _day(months: -4, hour: 20),
    ),
  ];

  /// An opened letter, [written] and [opened] that many months ago.
  LetterRow _read(
    String body, {
    required int written,
    required int opened,
    String? openWhen,
    bool image = false,
    bool audio = false,
    String? place,
    String? sender,
    String? reply,
  }) => _letter(
    body,
    written: _day(months: -written),
    opens: _day(months: -opened),
    openedAt: _day(months: -opened, hour: 20),
    openWhen: openWhen,
    image: image,
    audio: audio,
    place: place,
    sender: sender,
    reply: reply,
  );

  List<LetterRow> _capsule(
    String name,
    Iterable<(String, String)> guests, {
    required DateTime written,
    DateTime? opens,
    String? openWhen,
    DateTime? openedAt,
  }) {
    final capsule = (id: _newId(), name: name);
    return [
      for (final (i, (sender, body)) in guests.indexed)
        _letter(
          body,
          written: written.add(Duration(minutes: 5 * i)),
          opens: opens,
          openWhen: openWhen,
          openedAt: openedAt,
          sender: sender,
          capsule: capsule,
        ),
    ];
  }

  LetterRow _letter(
    String body, {
    required DateTime written,
    DateTime? opens,
    String? openWhen,
    DateTime? openedAt,
    bool image = false,
    bool audio = false,
    String? place,
    String? sender,
    Capsule? capsule,
    String? reply,
  }) => LetterRow(
    id: _newId(),
    body: body,
    scheduledFor: opens,
    openWhen: openWhen,
    timezone: _timezone,
    createdAt: written,
    openedAt: openedAt,
    image: image ? _attachments.image : null,
    audio: audio ? _attachments.audio : null,
    place: place,
    sender: sender,
    capsuleId: capsule?.id,
    capsuleName: capsule?.name,
    reply: reply,
    repliedAt: reply == null ? null : openedAt?.add(const Duration(hours: 1)),
  );

  /// A calendar day away from today, at [hour] o'clock.
  DateTime _day({int years = 0, int months = 0, int days = 0, int hour = 9}) =>
      DateTime(
        _now.year + years,
        _now.month + months,
        _now.day + days,
        hour,
      );
}

/// As long as an "open when…" note can be.
const _longOpenWhen =
    'Open when you are at an airport, far too early and sure you forgot '
    'something big';

const _paragraphs =
    'Dear me,\n\n'
    'It has been raining since Tuesday, and the whole house smells of coffee '
    'and wet wool. I am writing this at the kitchen table, with the radio on '
    'low.\n\n'
    'I want you to know that this was a good week. Nothing special happened. '
    'We cooked, we argued about the map on the wall, and we laughed about it '
    'before dinner.\n\n'
    'Keep some weeks like this one.\n\n'
    'Yours,\nme';

/// A text of exactly the most characters a letter holds.
final String _longest = () {
  const sentence = 'This letter goes on for as long as a letter can. ';
  final text = sentence * (maxMessageLength ~/ sentence.length + 1);
  return '${text.substring(0, maxMessageLength - 1)}.';
}();

/// Who writes in a capsule, and what.
const _guests = [
  ('Marta', 'To many more evenings like this one!'),
  ('Luca', 'I still owe you a pizza. Remind me when you read this.'),
  ('Nonna Pina', 'Mangia, dormi, e chiamami ogni tanto.'),
  ('Sam', 'I was told to write something wise. This is all I have. 😄'),
  ('Giulia & Tom', 'Thank you for having us.\n\nSame place next year?'),
];

/// Opened letters that fill the quilt, with where they were written.
const _shortLetters = [
  ('First snow of the year.', 'On the balcony, Turin'),
  ('I finally learned to make bread.', 'Kitchen table'),
  ('Keep the red umbrella.', null),
  ('The sea was cold, and we swam anyway.', 'Camogli'),
  ('You said yes. Good.', null),
  ('The neighbour plays the piano at six.', 'On the balcony, Turin'),
  ('Ask Dad about the old camera.', 'Kitchen table'),
  ('I ran five kilometres without stopping!', null),
  ('The train was late, and I read a whole book.', 'Café by the station'),
  ('Do you still have the yellow mug?', 'Kitchen table'),
  ('We planted tomatoes today.', 'On the balcony, Turin'),
  ('It was harder than I thought, and I did it.', null),
  ('The tent leaked. The stars were worth it.', 'Lake Orta'),
  ('Write to Anna.', null),
  ('This is the first letter I ever sealed.', 'Camogli'),
];
