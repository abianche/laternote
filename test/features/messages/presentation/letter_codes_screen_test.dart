import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:laternote/app/localization.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/features/messages/presentation/letter_codes_screen.dart';
import 'package:laternote/l10n/app_localizations_en.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final l10n = AppLocalizationsEn();
  final codes = [
    for (var i = 0; i < 3; i++) Uint8List.fromList([i, i, i]),
  ];

  Future<void> pump(
    WidgetTester tester,
    List<Uint8List> codes, {
    bool disableAnimations = false,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: MaterialApp(
        theme: appTheme,
        localizationsDelegates: appLocalizationsDelegates,
        home: LetterCodesScreen(codes),
      ),
    ),
  );

  Uint8List? shown(WidgetTester tester) =>
      tester.widget<BarcodeView>(find.byType(BarcodeView)).bytes;

  testWidgets('one code stays, with nothing about several', (tester) async {
    await pump(tester, [codes.first]);
    await tester.pump(const Duration(seconds: 1));

    expect(shown(tester), codes.first);
    expect(find.text(l10n.codesBody), findsOneWidget);
    expect(find.text(l10n.codesMany(1)), findsNothing);
  });

  for (final disabled in [false, true]) {
    testWidgets('several codes loop, animations off: $disabled', (
      tester,
    ) async {
      await pump(tester, codes, disableAnimations: disabled);
      expect(find.text(l10n.codesMany(3)), findsOneWidget);

      final seen = [shown(tester)];
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 200));
        seen.add(shown(tester));
      }

      expect(seen, [...codes, codes.first]);
    });
  }

  testWidgets('the whole code fits in landscape', (tester) async {
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, [codes.first]);

    final code = tester.getRect(find.byType(BarcodeView));
    expect(code.bottom, lessThanOrEqualTo(360));
    expect(code.width, code.height);
  });
}
