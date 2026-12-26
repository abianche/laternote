// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $LettersTable extends Letters with TableInfo<$LettersTable, LetterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LettersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    check: () =>
        ComparableExpr(body.length).isBetweenValues(1, maxMessageLength),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduledForMeta = const VerificationMeta(
    'scheduledFor',
  );
  @override
  late final GeneratedColumn<DateTime> scheduledFor = GeneratedColumn<DateTime>(
    'scheduled_for',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timezoneMeta = const VerificationMeta(
    'timezone',
  );
  @override
  late final GeneratedColumn<String> timezone = GeneratedColumn<String>(
    'timezone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta(
    'openedAt',
  );
  @override
  late final GeneratedColumn<DateTime> openedAt = GeneratedColumn<DateTime>(
    'opened_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageMeta = const VerificationMeta('image');
  @override
  late final GeneratedColumn<Uint8List> image = GeneratedColumn<Uint8List>(
    'image',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _placeMeta = const VerificationMeta('place');
  @override
  late final GeneratedColumn<String> place = GeneratedColumn<String>(
    'place',
    aliasedName,
    true,
    check: () =>
        ComparableExpr(place.length).isBetweenValues(1, maxPlaceLength),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _audioMeta = const VerificationMeta('audio');
  @override
  late final GeneratedColumn<Uint8List> audio = GeneratedColumn<Uint8List>(
    'audio',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _senderMeta = const VerificationMeta('sender');
  @override
  late final GeneratedColumn<String> sender = GeneratedColumn<String>(
    'sender',
    aliasedName,
    true,
    check: () =>
        ComparableExpr(sender.length).isBetweenValues(1, maxSenderLength),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openWhenMeta = const VerificationMeta(
    'openWhen',
  );
  @override
  late final GeneratedColumn<String> openWhen = GeneratedColumn<String>(
    'open_when',
    aliasedName,
    true,
    check: () =>
        ComparableExpr(openWhen.length).isBetweenValues(1, maxOpenWhenLength),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _capsuleIdMeta = const VerificationMeta(
    'capsuleId',
  );
  @override
  late final GeneratedColumn<String> capsuleId = GeneratedColumn<String>(
    'capsule_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _capsuleNameMeta = const VerificationMeta(
    'capsuleName',
  );
  @override
  late final GeneratedColumn<String> capsuleName = GeneratedColumn<String>(
    'capsule_name',
    aliasedName,
    true,
    check: () =>
        ComparableExpr(capsuleName.length)
            .isBetweenValues(1, maxCapsuleNameLength),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _replyMeta = const VerificationMeta('reply');
  @override
  late final GeneratedColumn<String> reply = GeneratedColumn<String>(
    'reply',
    aliasedName,
    true,
    check: () =>
        ComparableExpr(reply.length).isBetweenValues(1, maxReplyLength),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repliedAtMeta = const VerificationMeta(
    'repliedAt',
  );
  @override
  late final GeneratedColumn<DateTime> repliedAt = GeneratedColumn<DateTime>(
    'replied_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    body,
    scheduledFor,
    timezone,
    createdAt,
    openedAt,
    image,
    place,
    audio,
    sender,
    openWhen,
    capsuleId,
    capsuleName,
    reply,
    repliedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'letters';
  @override
  VerificationContext validateIntegrity(
    Insertable<LetterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('scheduled_for')) {
      context.handle(
        _scheduledForMeta,
        scheduledFor.isAcceptableOrUnknown(
          data['scheduled_for']!,
          _scheduledForMeta,
        ),
      );
    }
    if (data.containsKey('timezone')) {
      context.handle(
        _timezoneMeta,
        timezone.isAcceptableOrUnknown(data['timezone']!, _timezoneMeta),
      );
    } else if (isInserting) {
      context.missing(_timezoneMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('opened_at')) {
      context.handle(
        _openedAtMeta,
        openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta),
      );
    }
    if (data.containsKey('image')) {
      context.handle(
        _imageMeta,
        image.isAcceptableOrUnknown(data['image']!, _imageMeta),
      );
    }
    if (data.containsKey('place')) {
      context.handle(
        _placeMeta,
        place.isAcceptableOrUnknown(data['place']!, _placeMeta),
      );
    }
    if (data.containsKey('audio')) {
      context.handle(
        _audioMeta,
        audio.isAcceptableOrUnknown(data['audio']!, _audioMeta),
      );
    }
    if (data.containsKey('sender')) {
      context.handle(
        _senderMeta,
        sender.isAcceptableOrUnknown(data['sender']!, _senderMeta),
      );
    }
    if (data.containsKey('open_when')) {
      context.handle(
        _openWhenMeta,
        openWhen.isAcceptableOrUnknown(data['open_when']!, _openWhenMeta),
      );
    }
    if (data.containsKey('capsule_id')) {
      context.handle(
        _capsuleIdMeta,
        capsuleId.isAcceptableOrUnknown(data['capsule_id']!, _capsuleIdMeta),
      );
    }
    if (data.containsKey('capsule_name')) {
      context.handle(
        _capsuleNameMeta,
        capsuleName.isAcceptableOrUnknown(
          data['capsule_name']!,
          _capsuleNameMeta,
        ),
      );
    }
    if (data.containsKey('reply')) {
      context.handle(
        _replyMeta,
        reply.isAcceptableOrUnknown(data['reply']!, _replyMeta),
      );
    }
    if (data.containsKey('replied_at')) {
      context.handle(
        _repliedAtMeta,
        repliedAt.isAcceptableOrUnknown(data['replied_at']!, _repliedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LetterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LetterRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      scheduledFor: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_for'],
      ),
      timezone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}timezone'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      openedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}opened_at'],
      ),
      image: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}image'],
      ),
      place: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place'],
      ),
      audio: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}audio'],
      ),
      sender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender'],
      ),
      openWhen: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}open_when'],
      ),
      capsuleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capsule_id'],
      ),
      capsuleName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capsule_name'],
      ),
      reply: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reply'],
      ),
      repliedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}replied_at'],
      ),
    );
  }

  @override
  $LettersTable createAlias(String alias) {
    return $LettersTable(attachedDatabase, alias);
  }
}

class LetterRow extends DataClass implements Insertable<LetterRow> {
  final String id;
  final String body;

  /// Opening instant. drift stores it as a Unix timestamp, so it is UTC.
  /// Null while a letter with an [openWhen] note is still sealed.
  final DateTime? scheduledFor;

  /// IANA zone on the device when the letter was written.
  final String timezone;
  final DateTime createdAt;

  /// First time the letter was read; null while it's new.
  final DateTime? openedAt;

  /// The one image attached when composing, encoded (e.g. JPEG); null when
  /// there is none. At most [maxImageBytes].
  final Uint8List? image;

  /// Where the letter was written, in the writer's words; null when not
  /// given. Never blank.
  final String? place;

  /// The voice message recorded when composing, as AAC in an MP4 container
  /// (m4a); null when there is none. At most [maxAudioBytes].
  final Uint8List? audio;

  /// Who gave the letter, in their words, for a letter received from someone
  /// else, or wrote it, for one in a capsule; null for the user's own letters.
  /// Never blank.
  final String? sender;

  /// When to open it, in the writer's words (e.g. "Open when you feel sad"),
  /// for a letter sealed to open when the user chooses; null for one sealed
  /// until a date. Never blank.
  final String? openWhen;

  /// The guest-book capsule it was sealed in, a UUID shared by the capsule's
  /// letters, which open together; null for a letter of its own. Set exactly
  /// when [capsuleName] is.
  final String? capsuleId;

  /// The capsule's name, the same on all its letters. Never blank.
  final String? capsuleName;

  /// What the reader wrote back to their past self after opening one of
  /// their own letters; null when they haven't. Never blank. Set exactly when
  /// [repliedAt] is.
  final String? reply;

  /// When [reply] was saved.
  final DateTime? repliedAt;
  const LetterRow({
    required this.id,
    required this.body,
    this.scheduledFor,
    required this.timezone,
    required this.createdAt,
    this.openedAt,
    this.image,
    this.place,
    this.audio,
    this.sender,
    this.openWhen,
    this.capsuleId,
    this.capsuleName,
    this.reply,
    this.repliedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || scheduledFor != null) {
      map['scheduled_for'] = Variable<DateTime>(scheduledFor);
    }
    map['timezone'] = Variable<String>(timezone);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || openedAt != null) {
      map['opened_at'] = Variable<DateTime>(openedAt);
    }
    if (!nullToAbsent || image != null) {
      map['image'] = Variable<Uint8List>(image);
    }
    if (!nullToAbsent || place != null) {
      map['place'] = Variable<String>(place);
    }
    if (!nullToAbsent || audio != null) {
      map['audio'] = Variable<Uint8List>(audio);
    }
    if (!nullToAbsent || sender != null) {
      map['sender'] = Variable<String>(sender);
    }
    if (!nullToAbsent || openWhen != null) {
      map['open_when'] = Variable<String>(openWhen);
    }
    if (!nullToAbsent || capsuleId != null) {
      map['capsule_id'] = Variable<String>(capsuleId);
    }
    if (!nullToAbsent || capsuleName != null) {
      map['capsule_name'] = Variable<String>(capsuleName);
    }
    if (!nullToAbsent || reply != null) {
      map['reply'] = Variable<String>(reply);
    }
    if (!nullToAbsent || repliedAt != null) {
      map['replied_at'] = Variable<DateTime>(repliedAt);
    }
    return map;
  }

  LettersCompanion toCompanion(bool nullToAbsent) {
    return LettersCompanion(
      id: Value(id),
      body: Value(body),
      scheduledFor: scheduledFor == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledFor),
      timezone: Value(timezone),
      createdAt: Value(createdAt),
      openedAt: openedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(openedAt),
      image: image == null && nullToAbsent
          ? const Value.absent()
          : Value(image),
      place: place == null && nullToAbsent
          ? const Value.absent()
          : Value(place),
      audio: audio == null && nullToAbsent
          ? const Value.absent()
          : Value(audio),
      sender: sender == null && nullToAbsent
          ? const Value.absent()
          : Value(sender),
      openWhen: openWhen == null && nullToAbsent
          ? const Value.absent()
          : Value(openWhen),
      capsuleId: capsuleId == null && nullToAbsent
          ? const Value.absent()
          : Value(capsuleId),
      capsuleName: capsuleName == null && nullToAbsent
          ? const Value.absent()
          : Value(capsuleName),
      reply: reply == null && nullToAbsent
          ? const Value.absent()
          : Value(reply),
      repliedAt: repliedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(repliedAt),
    );
  }

  factory LetterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LetterRow(
      id: serializer.fromJson<String>(json['id']),
      body: serializer.fromJson<String>(json['body']),
      scheduledFor: serializer.fromJson<DateTime?>(json['scheduledFor']),
      timezone: serializer.fromJson<String>(json['timezone']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      openedAt: serializer.fromJson<DateTime?>(json['openedAt']),
      image: serializer.fromJson<Uint8List?>(json['image']),
      place: serializer.fromJson<String?>(json['place']),
      audio: serializer.fromJson<Uint8List?>(json['audio']),
      sender: serializer.fromJson<String?>(json['sender']),
      openWhen: serializer.fromJson<String?>(json['openWhen']),
      capsuleId: serializer.fromJson<String?>(json['capsuleId']),
      capsuleName: serializer.fromJson<String?>(json['capsuleName']),
      reply: serializer.fromJson<String?>(json['reply']),
      repliedAt: serializer.fromJson<DateTime?>(json['repliedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'body': serializer.toJson<String>(body),
      'scheduledFor': serializer.toJson<DateTime?>(scheduledFor),
      'timezone': serializer.toJson<String>(timezone),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'openedAt': serializer.toJson<DateTime?>(openedAt),
      'image': serializer.toJson<Uint8List?>(image),
      'place': serializer.toJson<String?>(place),
      'audio': serializer.toJson<Uint8List?>(audio),
      'sender': serializer.toJson<String?>(sender),
      'openWhen': serializer.toJson<String?>(openWhen),
      'capsuleId': serializer.toJson<String?>(capsuleId),
      'capsuleName': serializer.toJson<String?>(capsuleName),
      'reply': serializer.toJson<String?>(reply),
      'repliedAt': serializer.toJson<DateTime?>(repliedAt),
    };
  }

  LetterRow copyWith({
    String? id,
    String? body,
    Value<DateTime?> scheduledFor = const Value.absent(),
    String? timezone,
    DateTime? createdAt,
    Value<DateTime?> openedAt = const Value.absent(),
    Value<Uint8List?> image = const Value.absent(),
    Value<String?> place = const Value.absent(),
    Value<Uint8List?> audio = const Value.absent(),
    Value<String?> sender = const Value.absent(),
    Value<String?> openWhen = const Value.absent(),
    Value<String?> capsuleId = const Value.absent(),
    Value<String?> capsuleName = const Value.absent(),
    Value<String?> reply = const Value.absent(),
    Value<DateTime?> repliedAt = const Value.absent(),
  }) => LetterRow(
    id: id ?? this.id,
    body: body ?? this.body,
    scheduledFor: scheduledFor.present ? scheduledFor.value : this.scheduledFor,
    timezone: timezone ?? this.timezone,
    createdAt: createdAt ?? this.createdAt,
    openedAt: openedAt.present ? openedAt.value : this.openedAt,
    image: image.present ? image.value : this.image,
    place: place.present ? place.value : this.place,
    audio: audio.present ? audio.value : this.audio,
    sender: sender.present ? sender.value : this.sender,
    openWhen: openWhen.present ? openWhen.value : this.openWhen,
    capsuleId: capsuleId.present ? capsuleId.value : this.capsuleId,
    capsuleName: capsuleName.present ? capsuleName.value : this.capsuleName,
    reply: reply.present ? reply.value : this.reply,
    repliedAt: repliedAt.present ? repliedAt.value : this.repliedAt,
  );
  LetterRow copyWithCompanion(LettersCompanion data) {
    return LetterRow(
      id: data.id.present ? data.id.value : this.id,
      body: data.body.present ? data.body.value : this.body,
      scheduledFor: data.scheduledFor.present
          ? data.scheduledFor.value
          : this.scheduledFor,
      timezone: data.timezone.present ? data.timezone.value : this.timezone,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
      image: data.image.present ? data.image.value : this.image,
      place: data.place.present ? data.place.value : this.place,
      audio: data.audio.present ? data.audio.value : this.audio,
      sender: data.sender.present ? data.sender.value : this.sender,
      openWhen: data.openWhen.present ? data.openWhen.value : this.openWhen,
      capsuleId: data.capsuleId.present ? data.capsuleId.value : this.capsuleId,
      capsuleName: data.capsuleName.present
          ? data.capsuleName.value
          : this.capsuleName,
      reply: data.reply.present ? data.reply.value : this.reply,
      repliedAt: data.repliedAt.present ? data.repliedAt.value : this.repliedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LetterRow(')
          ..write('id: $id, ')
          ..write('body: $body, ')
          ..write('scheduledFor: $scheduledFor, ')
          ..write('timezone: $timezone, ')
          ..write('createdAt: $createdAt, ')
          ..write('openedAt: $openedAt, ')
          ..write('image: $image, ')
          ..write('place: $place, ')
          ..write('audio: $audio, ')
          ..write('sender: $sender, ')
          ..write('openWhen: $openWhen, ')
          ..write('capsuleId: $capsuleId, ')
          ..write('capsuleName: $capsuleName, ')
          ..write('reply: $reply, ')
          ..write('repliedAt: $repliedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    body,
    scheduledFor,
    timezone,
    createdAt,
    openedAt,
    $driftBlobEquality.hash(image),
    place,
    $driftBlobEquality.hash(audio),
    sender,
    openWhen,
    capsuleId,
    capsuleName,
    reply,
    repliedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LetterRow &&
          other.id == this.id &&
          other.body == this.body &&
          other.scheduledFor == this.scheduledFor &&
          other.timezone == this.timezone &&
          other.createdAt == this.createdAt &&
          other.openedAt == this.openedAt &&
          $driftBlobEquality.equals(other.image, this.image) &&
          other.place == this.place &&
          $driftBlobEquality.equals(other.audio, this.audio) &&
          other.sender == this.sender &&
          other.openWhen == this.openWhen &&
          other.capsuleId == this.capsuleId &&
          other.capsuleName == this.capsuleName &&
          other.reply == this.reply &&
          other.repliedAt == this.repliedAt);
}

class LettersCompanion extends UpdateCompanion<LetterRow> {
  final Value<String> id;
  final Value<String> body;
  final Value<DateTime?> scheduledFor;
  final Value<String> timezone;
  final Value<DateTime> createdAt;
  final Value<DateTime?> openedAt;
  final Value<Uint8List?> image;
  final Value<String?> place;
  final Value<Uint8List?> audio;
  final Value<String?> sender;
  final Value<String?> openWhen;
  final Value<String?> capsuleId;
  final Value<String?> capsuleName;
  final Value<String?> reply;
  final Value<DateTime?> repliedAt;
  final Value<int> rowid;
  const LettersCompanion({
    this.id = const Value.absent(),
    this.body = const Value.absent(),
    this.scheduledFor = const Value.absent(),
    this.timezone = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.image = const Value.absent(),
    this.place = const Value.absent(),
    this.audio = const Value.absent(),
    this.sender = const Value.absent(),
    this.openWhen = const Value.absent(),
    this.capsuleId = const Value.absent(),
    this.capsuleName = const Value.absent(),
    this.reply = const Value.absent(),
    this.repliedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LettersCompanion.insert({
    required String id,
    required String body,
    this.scheduledFor = const Value.absent(),
    required String timezone,
    required DateTime createdAt,
    this.openedAt = const Value.absent(),
    this.image = const Value.absent(),
    this.place = const Value.absent(),
    this.audio = const Value.absent(),
    this.sender = const Value.absent(),
    this.openWhen = const Value.absent(),
    this.capsuleId = const Value.absent(),
    this.capsuleName = const Value.absent(),
    this.reply = const Value.absent(),
    this.repliedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       body = Value(body),
       timezone = Value(timezone),
       createdAt = Value(createdAt);
  static Insertable<LetterRow> custom({
    Expression<String>? id,
    Expression<String>? body,
    Expression<DateTime>? scheduledFor,
    Expression<String>? timezone,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? openedAt,
    Expression<Uint8List>? image,
    Expression<String>? place,
    Expression<Uint8List>? audio,
    Expression<String>? sender,
    Expression<String>? openWhen,
    Expression<String>? capsuleId,
    Expression<String>? capsuleName,
    Expression<String>? reply,
    Expression<DateTime>? repliedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (body != null) 'body': body,
      if (scheduledFor != null) 'scheduled_for': scheduledFor,
      if (timezone != null) 'timezone': timezone,
      if (createdAt != null) 'created_at': createdAt,
      if (openedAt != null) 'opened_at': openedAt,
      if (image != null) 'image': image,
      if (place != null) 'place': place,
      if (audio != null) 'audio': audio,
      if (sender != null) 'sender': sender,
      if (openWhen != null) 'open_when': openWhen,
      if (capsuleId != null) 'capsule_id': capsuleId,
      if (capsuleName != null) 'capsule_name': capsuleName,
      if (reply != null) 'reply': reply,
      if (repliedAt != null) 'replied_at': repliedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LettersCompanion copyWith({
    Value<String>? id,
    Value<String>? body,
    Value<DateTime?>? scheduledFor,
    Value<String>? timezone,
    Value<DateTime>? createdAt,
    Value<DateTime?>? openedAt,
    Value<Uint8List?>? image,
    Value<String?>? place,
    Value<Uint8List?>? audio,
    Value<String?>? sender,
    Value<String?>? openWhen,
    Value<String?>? capsuleId,
    Value<String?>? capsuleName,
    Value<String?>? reply,
    Value<DateTime?>? repliedAt,
    Value<int>? rowid,
  }) {
    return LettersCompanion(
      id: id ?? this.id,
      body: body ?? this.body,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      timezone: timezone ?? this.timezone,
      createdAt: createdAt ?? this.createdAt,
      openedAt: openedAt ?? this.openedAt,
      image: image ?? this.image,
      place: place ?? this.place,
      audio: audio ?? this.audio,
      sender: sender ?? this.sender,
      openWhen: openWhen ?? this.openWhen,
      capsuleId: capsuleId ?? this.capsuleId,
      capsuleName: capsuleName ?? this.capsuleName,
      reply: reply ?? this.reply,
      repliedAt: repliedAt ?? this.repliedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (scheduledFor.present) {
      map['scheduled_for'] = Variable<DateTime>(scheduledFor.value);
    }
    if (timezone.present) {
      map['timezone'] = Variable<String>(timezone.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<DateTime>(openedAt.value);
    }
    if (image.present) {
      map['image'] = Variable<Uint8List>(image.value);
    }
    if (place.present) {
      map['place'] = Variable<String>(place.value);
    }
    if (audio.present) {
      map['audio'] = Variable<Uint8List>(audio.value);
    }
    if (sender.present) {
      map['sender'] = Variable<String>(sender.value);
    }
    if (openWhen.present) {
      map['open_when'] = Variable<String>(openWhen.value);
    }
    if (capsuleId.present) {
      map['capsule_id'] = Variable<String>(capsuleId.value);
    }
    if (capsuleName.present) {
      map['capsule_name'] = Variable<String>(capsuleName.value);
    }
    if (reply.present) {
      map['reply'] = Variable<String>(reply.value);
    }
    if (repliedAt.present) {
      map['replied_at'] = Variable<DateTime>(repliedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LettersCompanion(')
          ..write('id: $id, ')
          ..write('body: $body, ')
          ..write('scheduledFor: $scheduledFor, ')
          ..write('timezone: $timezone, ')
          ..write('createdAt: $createdAt, ')
          ..write('openedAt: $openedAt, ')
          ..write('image: $image, ')
          ..write('place: $place, ')
          ..write('audio: $audio, ')
          ..write('sender: $sender, ')
          ..write('openWhen: $openWhen, ')
          ..write('capsuleId: $capsuleId, ')
          ..write('capsuleName: $capsuleName, ')
          ..write('reply: $reply, ')
          ..write('repliedAt: $repliedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LettersTable letters = $LettersTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [letters];
}

typedef $$LettersTableCreateCompanionBuilder = LettersCompanion Function({
  required String id,
  required String body,
  Value<DateTime?> scheduledFor,
  required String timezone,
  required DateTime createdAt,
  Value<DateTime?> openedAt,
  Value<Uint8List?> image,
  Value<String?> place,
  Value<Uint8List?> audio,
  Value<String?> sender,
  Value<String?> openWhen,
  Value<String?> capsuleId,
  Value<String?> capsuleName,
  Value<String?> reply,
  Value<DateTime?> repliedAt,
  Value<int> rowid,
});
typedef $$LettersTableUpdateCompanionBuilder = LettersCompanion Function({
  Value<String> id,
  Value<String> body,
  Value<DateTime?> scheduledFor,
  Value<String> timezone,
  Value<DateTime> createdAt,
  Value<DateTime?> openedAt,
  Value<Uint8List?> image,
  Value<String?> place,
  Value<Uint8List?> audio,
  Value<String?> sender,
  Value<String?> openWhen,
  Value<String?> capsuleId,
  Value<String?> capsuleName,
  Value<String?> reply,
  Value<DateTime?> repliedAt,
  Value<int> rowid,
});

class $$LettersTableFilterComposer
    extends Composer<_$AppDatabase, $LettersTable> {
  $$LettersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scheduledFor => $composableBuilder(
    column: $table.scheduledFor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get audio => $composableBuilder(
    column: $table.audio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get openWhen => $composableBuilder(
    column: $table.openWhen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get capsuleId => $composableBuilder(
    column: $table.capsuleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get capsuleName => $composableBuilder(
    column: $table.capsuleName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reply => $composableBuilder(
    column: $table.reply,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get repliedAt => $composableBuilder(
    column: $table.repliedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LettersTableOrderingComposer
    extends Composer<_$AppDatabase, $LettersTable> {
  $$LettersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scheduledFor => $composableBuilder(
    column: $table.scheduledFor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timezone => $composableBuilder(
    column: $table.timezone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get audio => $composableBuilder(
    column: $table.audio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openWhen => $composableBuilder(
    column: $table.openWhen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get capsuleId => $composableBuilder(
    column: $table.capsuleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get capsuleName => $composableBuilder(
    column: $table.capsuleName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reply => $composableBuilder(
    column: $table.reply,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get repliedAt => $composableBuilder(
    column: $table.repliedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LettersTableAnnotationComposer
    extends Composer<_$AppDatabase, $LettersTable> {
  $$LettersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<DateTime> get scheduledFor => $composableBuilder(
    column: $table.scheduledFor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timezone =>
      $composableBuilder(column: $table.timezone, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumn<Uint8List> get image =>
      $composableBuilder(column: $table.image, builder: (column) => column);

  GeneratedColumn<String> get place =>
      $composableBuilder(column: $table.place, builder: (column) => column);

  GeneratedColumn<Uint8List> get audio =>
      $composableBuilder(column: $table.audio, builder: (column) => column);

  GeneratedColumn<String> get sender =>
      $composableBuilder(column: $table.sender, builder: (column) => column);

  GeneratedColumn<String> get openWhen =>
      $composableBuilder(column: $table.openWhen, builder: (column) => column);

  GeneratedColumn<String> get capsuleId =>
      $composableBuilder(column: $table.capsuleId, builder: (column) => column);

  GeneratedColumn<String> get capsuleName => $composableBuilder(
    column: $table.capsuleName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reply =>
      $composableBuilder(column: $table.reply, builder: (column) => column);

  GeneratedColumn<DateTime> get repliedAt =>
      $composableBuilder(column: $table.repliedAt, builder: (column) => column);
}

class $$LettersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LettersTable,
          LetterRow,
          $$LettersTableFilterComposer,
          $$LettersTableOrderingComposer,
          $$LettersTableAnnotationComposer,
          $$LettersTableCreateCompanionBuilder,
          $$LettersTableUpdateCompanionBuilder,
          (LetterRow, BaseReferences<_$AppDatabase, $LettersTable, LetterRow>),
          LetterRow,
          PrefetchHooks Function()
        > {
  $$LettersTableTableManager(_$AppDatabase db, $LettersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LettersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LettersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LettersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<DateTime?> scheduledFor = const Value.absent(),
                Value<String> timezone = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> openedAt = const Value.absent(),
                Value<Uint8List?> image = const Value.absent(),
                Value<String?> place = const Value.absent(),
                Value<Uint8List?> audio = const Value.absent(),
                Value<String?> sender = const Value.absent(),
                Value<String?> openWhen = const Value.absent(),
                Value<String?> capsuleId = const Value.absent(),
                Value<String?> capsuleName = const Value.absent(),
                Value<String?> reply = const Value.absent(),
                Value<DateTime?> repliedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LettersCompanion(
                id: id,
                body: body,
                scheduledFor: scheduledFor,
                timezone: timezone,
                createdAt: createdAt,
                openedAt: openedAt,
                image: image,
                place: place,
                audio: audio,
                sender: sender,
                openWhen: openWhen,
                capsuleId: capsuleId,
                capsuleName: capsuleName,
                reply: reply,
                repliedAt: repliedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String body,
                Value<DateTime?> scheduledFor = const Value.absent(),
                required String timezone,
                required DateTime createdAt,
                Value<DateTime?> openedAt = const Value.absent(),
                Value<Uint8List?> image = const Value.absent(),
                Value<String?> place = const Value.absent(),
                Value<Uint8List?> audio = const Value.absent(),
                Value<String?> sender = const Value.absent(),
                Value<String?> openWhen = const Value.absent(),
                Value<String?> capsuleId = const Value.absent(),
                Value<String?> capsuleName = const Value.absent(),
                Value<String?> reply = const Value.absent(),
                Value<DateTime?> repliedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LettersCompanion.insert(
                id: id,
                body: body,
                scheduledFor: scheduledFor,
                timezone: timezone,
                createdAt: createdAt,
                openedAt: openedAt,
                image: image,
                place: place,
                audio: audio,
                sender: sender,
                openWhen: openWhen,
                capsuleId: capsuleId,
                capsuleName: capsuleName,
                reply: reply,
                repliedAt: repliedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LettersTable, LetterRow>(table),
                  BaseReferences<_$AppDatabase, $LettersTable, LetterRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LettersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LettersTable,
      LetterRow,
      $$LettersTableFilterComposer,
      $$LettersTableOrderingComposer,
      $$LettersTableAnnotationComposer,
      $$LettersTableCreateCompanionBuilder,
      $$LettersTableUpdateCompanionBuilder,
      (LetterRow, BaseReferences<_$AppDatabase, $LettersTable, LetterRow>),
      LetterRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LettersTableTableManager get letters =>
      $$LettersTableTableManager(_db, _db.letters);
}

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The letters database in the app's documents directory, which iOS
/// includes in device backups and Android only in transfers to a new device.

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

/// The letters database in the app's documents directory, which iOS
/// includes in device backups and Android only in transfers to a new device.

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  /// The letters database in the app's documents directory, which iOS
  /// includes in device backups and Android only in transfers to a new device.
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'04bcb139ba7284d605778a41fa0554beee20b2ac';
