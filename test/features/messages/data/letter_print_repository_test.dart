import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/data/letter_pdf.dart';
import 'package:laternote/features/messages/data/letter_print_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a plugin failure becomes an app error', () async {
    const channel = MethodChannel('net.nfet.printing');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (_) => throw PlatformException(code: 'print'),
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await expectLater(
      const LetterPrintRepository().print(
        Uint8List(0),
        'letter.pdf',
        PaperSize.a4,
      ),
      throwsA(isA<UnexpectedError>()),
    );
  });
}
