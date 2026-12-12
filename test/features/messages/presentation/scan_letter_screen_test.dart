import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:laternote/app/routes.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/core/clock.dart';
import 'package:laternote/core/database.dart';
import 'package:laternote/features/messages/application/receive_letter.dart';
import 'package:laternote/features/messages/data/letter_camera_repository.dart';
import 'package:laternote/features/messages/data/letter_codes.dart';
import 'package:laternote/features/messages/data/letters_file.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/presentation/letter_transfer_tiles.dart';
import 'package:laternote/features/messages/presentation/scan_letter_screen.dart';
import 'package:laternote/features/notifications/data/local_notifications_repository.dart';
import 'package:laternote/features/notifications/presentation/ready_notification_text.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

import '../../notifications/fake_local_notifications_repository.dart';
import '../fake_letter_camera_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  final l10n = AppLocalizationsEn();
  late FakeLetterCameraRepository cameras;
  late FakeMessagesRepository messages;

  setUp(() {
    cameras = FakeLetterCameraRepository();
    messages = FakeMessagesRepository();
  });

  /// Opens the scanner from its Settings row.
  Future<void> open(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Consumer(
              builder: (_, ref, _) {
                ref.watch(receiveLetterProvider);
                return const LetterTransferTiles();
              },
            ),
          ),
        ),
        GoRoute(
          path: Routes.scanLetter,
          builder: (_, _) => const ScanLetterScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          letterCameraRepositoryProvider.overrideWithValue(cameras),
          messagesRepositoryProvider.overrideWithValue(messages),
          localNotificationsRepositoryProvider.overrideWithValue(
            FakeLocalNotificationsRepository(),
          ),
          clockProvider.overrideWithValue(() => DateTime.utc(2030)),
          readyNotificationTextProvider.overrideWithValue(
            (title: 'Ready', body: 'Tap', channelName: 'Ready'),
          ),
        ],
        child: MaterialApp.router(
          theme: appTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ),
    );
    expect(cameras.cameras, isEmpty);
    await tester.tap(find.text('Scan a letter'));
    // The camera's progress indicator never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  void detect(WidgetTester tester, Uint8List code) =>
      tester.widget<BarcodeScanner>(find.byType(BarcodeScanner)).onDetect!(
        BarcodeCapture(
          barcodes: [
            Barcode(
              format: BarcodeFormat.qrCode,
              text: '',
              bytes: code,
              position: const BarcodePosition(
                topLeft: Offset.zero,
                topRight: Offset(1, 0),
                bottomRight: Offset(1, 1),
                bottomLeft: Offset(0, 1),
              ),
            ),
          ],
          imageSize: const Size(100, 100),
          time: DateTime.utc(2030),
        ),
      );

  testWidgets('closes and adds the letter once every code is read', (
    tester,
  ) async {
    await open(tester);
    expect(find.text(l10n.scanHint), findsOneWidget);
    final codes = splitIntoCodes(
      encodeGift(
        LetterRow(
          id: '0b7e2c1a-4f3d-4c2b-9a8e-1d2c3b4a5f6e',
          // Compresses little, so it takes a few codes.
          body: base64Encode([
            for (var i = 0; i < 1200; i++) (i * i * 31 + i ~/ 7) % 251,
          ]),
          scheduledFor: DateTime.utc(2031),
          timezone: 'Europe/Rome',
          createdAt: DateTime.utc(2029),
        ),
        'Alessio',
      ),
    );
    expect(codes.length, greaterThan(1));

    detect(tester, codes.first);
    await tester.pump();
    expect(find.text(l10n.scanProgress(1, codes.length)), findsOneWidget);
    expect(messages.letters, isEmpty);

    for (final code in codes.skip(1)) {
      detect(tester, code);
    }
    await tester.pumpAndSettle();

    expect(find.byType(ScanLetterScreen), findsNothing);
    expect(messages.letters.single.sender, 'Alessio');
    expect(cameras.cameras.single.disposed, isTrue);
  });

  testWidgets('says when a code is not a letter and keeps scanning', (
    tester,
  ) async {
    await open(tester);

    detect(tester, utf8.encode('https://example.com'));
    await tester.pump();

    expect(find.text(l10n.scanUnknownCode), findsOneWidget);
    expect(messages.letters, isEmpty);
  });

  testWidgets('a denied camera says how to turn it on', (tester) async {
    cameras
      ..failure = const CameraPermissionException()
      ..settingsError = const UnexpectedError();
    await open(tester);

    expect(find.text(l10n.errorCameraDenied), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();

    expect(cameras.settingsOpened, 1);
    expect(find.text(l10n.errorUnexpected), findsOneWidget);
  });

  testWidgets('another camera problem can be retried', (tester) async {
    cameras.failure = const CameraNotFoundException();
    await open(tester);
    expect(find.text(l10n.errorCamera), findsOneWidget);
    final starts = cameras.cameras.single.starts;

    cameras.failure = null;
    await tester.tap(find.text('Retry'));
    await tester.pump();

    expect(cameras.cameras.single.starts, starts + 1);
    expect(find.text(l10n.errorCamera), findsNothing);
  });
}
