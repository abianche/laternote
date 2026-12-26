import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/settings/presentation/privacy_screen.dart';
import 'package:laternote/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('explains how content and data are handled', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: PrivacyScreen(),
      ),
    );

    for (final title in [
      'Drafts stay on this device',
      'Sealed messages stay on this device',
      'Notifications',
      'No tracking',
      'Deleting your messages',
      'Backups',
    ]) {
      await tester.scrollUntilVisible(find.text(title), 100);
      expect(find.text(title), findsOneWidget);
    }
    expect(find.textContaining('PRIVACY.md'), findsNothing);
    final localOnly = find.textContaining(
      'never leave it except in backups of your iPhone or iPad, a transfer to '
      'a new device, the backup folder you choose, exports you make or letters you give to someone as a file',
    );
    await tester.scrollUntilVisible(localOnly, -100);
    expect(localOnly, findsOneWidget);
    final backupFolder = find.textContaining(
      'all your letters are written there whenever they change, as one file '
      "that isn't encrypted",
    );
    await tester.scrollUntilVisible(backupFolder, 100);
    expect(backupFolder, findsOneWidget);
    expect(
      find.textContaining('if you lose the phone, you lose them, unless'),
      findsOneWidget,
    );
  });
}
