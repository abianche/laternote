import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/install/application/install_ready.dart';
import 'package:laternote/features/install/data/install_repository.dart';

void main() {
  ProviderContainer containerWith(InstallRepository repository) =>
      ProviderContainer.test(
        overrides: [installRepositoryProvider.overrideWithValue(repository)],
      );

  test('runs the install check once', () async {
    final repository = _FakeInstallRepository();
    final container = containerWith(repository);

    await container.read(installReadyProvider.future);
    await container.read(installReadyProvider.future);

    expect(repository.prepared, 1);
  });

  test('a failed check still lets the app start', () async {
    final container = containerWith(_FakeInstallRepository(fails: true));

    await expectLater(container.read(installReadyProvider.future), completes);
  });
}

class _FakeInstallRepository implements InstallRepository {
  _FakeInstallRepository({this.fails = false});

  final bool fails;
  int prepared = 0;

  @override
  Future<void> prepare() async {
    prepared++;
    if (fails) throw const UnexpectedError();
  }
}
