import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/messages/data/draft_repository.dart';
import 'package:laternote/features/messages/data/letter_voice_repository.dart';

void main() {
  late Directory cache;

  DraftRepository repository() =>
      DraftRepository(const FlutterSecureStorage(), () async => cache);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    cache = Directory.systemTemp.createTempSync('draft_test');
  });

  tearDown(() => cache.deleteSync(recursive: true));

  test('loads nothing before a save', () async {
    expect(await repository().load(), isNull);
  });

  test('round-trips body and local delivery time', () async {
    final at = DateTime(2030, 6, 1, 9, 30);
    await repository().save((
      body: 'Dear me',
      deliverAt: at,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    ));

    final draft = await repository().load();
    expect(draft, (
      body: 'Dear me',
      deliverAt: at,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    ));
    expect(draft!.deliverAt!.isUtc, isFalse);
  });

  test('round-trips a draft without a delivery time', () async {
    await repository().save((
      body: 'Hi',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    ));

    expect(await repository().load(), (
      body: 'Hi',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    ));
  });

  test('round-trips a place', () async {
    await repository().save((
      body: 'Hi',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: 'Turin',
    ));

    expect(await repository().load(), (
      body: 'Hi',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: 'Turin',
    ));
  });

  test('clear deletes the draft and all its files', () async {
    await repository().save((
      body: 'Hi',
      deliverAt: null,
      opensWhenChosen: false,
      openWhen: '',
      place: null,
    ));
    await repository().saveImage(Uint8List.fromList([1, 2, 3]));
    await repository().saveAudio(Uint8List.fromList([4, 5, 6]));
    // Left behind when the app was killed while recording.
    File('${voiceDirectory(cache).path}/recording.m4a')
      ..createSync(recursive: true)
      ..writeAsBytesSync([7]);
    await repository().clear();

    expect(await repository().load(), isNull);
    expect(await repository().loadImage(), isNull);
    expect(await repository().loadAudio(), isNull);
    expect(cache.listSync(), isEmpty);
  });

  test('keeps the voice message in its own file', () async {
    final image = Uint8List.fromList([1, 2, 3]);
    final audio = Uint8List.fromList([4, 5, 6]);
    await repository().saveImage(image);
    await repository().saveAudio(audio);
    expect(await repository().loadAudio(), audio);

    await repository().saveAudio(null);
    expect(await repository().loadAudio(), isNull);
    expect(await repository().loadImage(), image);
  });

  group('image', () {
    test('loads nothing before a save', () async {
      expect(await repository().loadImage(), isNull);
    });

    test('round-trips through a file in the cache directory', () async {
      final image = Uint8List.fromList([1, 2, 3]);
      await repository().saveImage(image);

      expect(await repository().loadImage(), image);
      expect(cache.listSync(), hasLength(1));
    });

    test('saving null deletes it', () async {
      await repository().saveImage(Uint8List.fromList([1]));
      await repository().saveImage(null);

      expect(await repository().loadImage(), isNull);
      expect(cache.listSync(), isEmpty);
    });

    test('saving null without one does nothing', () async {
      await repository().saveImage(null);

      expect(await repository().loadImage(), isNull);
    });

    test('is null when the OS emptied the cache', () async {
      await repository().saveImage(Uint8List.fromList([1]));
      cache.deleteSync(recursive: true);

      expect(await repository().loadImage(), isNull);
      cache.createSync();
    });
  });

  for (final (name, raw) in [
    ('invalid JSON', '{not json'),
    ('a missing body', '{}'),
    ('a bad delivery time', '{"body":"Hi","deliver_at":"x"}'),
  ]) {
    test('a draft with $name is deleted, not thrown', () async {
      FlutterSecureStorage.setMockInitialValues({'compose_draft': raw});

      expect(await repository().load(), isNull);
      expect(
        await const FlutterSecureStorage().read(key: 'compose_draft'),
        isNull,
      );
    });
  }

  test('a draft that storage fails to read is deleted, not thrown', () async {
    final storage = _UnreadableStorage();
    final repository = DraftRepository(storage, () async => cache);

    expect(await repository.load(), isNull);
    expect(storage.deleted, isTrue);
  });
}

/// Storage whose reads fail, as when the platform can't decrypt them.
class _UnreadableStorage implements FlutterSecureStorage {
  bool deleted = false;

  @override
  Future<String?> read({
    required String key,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) => Future.error(Exception('decryption failed'));

  @override
  Future<void> delete({
    required String key,
    Object? iOptions,
    Object? aOptions,
    Object? lOptions,
    Object? webOptions,
    Object? mOptions,
    Object? wOptions,
  }) async => deleted = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
