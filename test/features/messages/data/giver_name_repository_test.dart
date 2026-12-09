import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/messages/data/giver_name_repository.dart';

void main() {
  GiverNameRepository repository() =>
      GiverNameRepository(const FlutterSecureStorage());

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('has no name before the first letter is given', () async {
    expect(await repository().load(), isNull);
  });

  test('remembers the last name', () async {
    await repository().save('Alessio');
    await repository().save('Ale');

    expect(await repository().load(), 'Ale');
  });
}
