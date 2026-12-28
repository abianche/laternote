import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/features/messages/data/opened_files_api.g.dart';
import 'package:laternote/features/messages/data/opened_files_repository.dart';

/// The native side: hands over [file], or fails with [code].
class _FakeHost extends Fake implements OpenedFilesHostApi {
  Uint8List? file;
  String? code;
  int? maxBytes;

  @override
  Future<Uint8List?> takeOpenedFile(int maxBytes) async {
    this.maxBytes = maxBytes;
    if (code case final code?) throw PlatformException(code: code);
    return file;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeHost host;
  late OpenedFilesRepository repository;

  setUp(() {
    host = _FakeHost();
    repository = OpenedFilesRepository(host);
    addTearDown(repository.dispose);
  });

  test('hands over the opened file, capped at the letter file size', () async {
    host.file = Uint8List.fromList([1, 2, 3]);

    expect(await repository.take(), [1, 2, 3]);
    expect(host.maxBytes, maxGiftBytes);
  });

  test('gives null when no file was opened', () async {
    expect(await repository.take(), isNull);
  });

  for (final (code, matcher) in [
    ('too_large', isA<InvalidLetterFileError>()),
    ('refused_address', isA<InvalidLetterFileError>()),
    ('own_file', isA<OwnLetterFileError>()),
    ('unreadable', isA<UnexpectedError>()),
  ]) {
    test('turns the native failure $code into an app error', () async {
      host.code = code;

      await expectLater(repository.take(), throwsA(matcher));
    });
  }
}
