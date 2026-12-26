import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/capsule_draft_repository.dart';

void main() {
  const storage = FlutterSecureStorage();
  const capsule = (id: 'c1', name: 'Wedding');
  final opening = (
    deliverAt: DateTime(2031, 6, 1, 9),
    opensWhenChosen: true,
    openWhen: 'On our anniversary',
  );
  final letter = (
    id: 'l1',
    body: 'Be happy',
    sender: 'Bob',
    writtenAt: DateTime(2030, 1, 1, 20),
  );

  CapsuleDraftRepository repository() => CapsuleDraftRepository(storage);

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('has none at first', () async {
    expect(await repository().load(), isNull);
  });

  test('keeps the capsule, its letters and the unfinished one', () async {
    await repository().start(capsule, opening);
    await repository().saveLetters([letter]);
    await repository().saveUnfinished((body: 'Dear', sender: ''));

    final draft = (await repository().load())!;
    expect(draft.capsule, capsule);
    expect(draft.opening, opening);
    expect(draft.letters, [letter]);
    expect(draft.unfinished, (body: 'Dear', sender: ''));
  });

  test('clearing leaves nothing on the device', () async {
    await repository().start(capsule, opening);
    await repository().saveLetters([letter]);
    await repository().saveUnfinished((body: 'Dear', sender: ''));
    await repository().clear();

    expect(await storage.readAll(), isEmpty);
  });

  test('a new capsule starts without what an earlier one left', () async {
    await repository().saveLetters([letter]);
    await repository().saveUnfinished((body: 'Dear', sender: ''));
    await repository().start(capsule, opening);

    final draft = (await repository().load())!;
    expect(draft.letters, isEmpty);
    expect(draft.unfinished, isNull);
  });

  test('one that cannot be read is an error, and is not deleted', () async {
    FlutterSecureStorage.setMockInitialValues({'capsule_draft': 'broken'});

    await expectLater(repository().load(), throwsA(isA<UnexpectedError>()));
    expect(await storage.readAll(), {'capsule_draft': 'broken'});
  });
}
