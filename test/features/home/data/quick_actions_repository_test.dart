import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/features/home/data/quick_actions_repository.dart';
import 'package:quick_actions/quick_actions.dart';

class _FakePlugin implements QuickActions {
  QuickActionHandler? handler;
  List<ShortcutItem>? items;

  @override
  Future<void> initialize(QuickActionHandler handler) async =>
      this.handler = handler;

  @override
  Future<void> setShortcutItems(List<ShortcutItem> items) async =>
      this.items = items;

  @override
  Future<void> clearShortcutItems() async => items = [];
}

void main() {
  late _FakePlugin plugin;
  late List<QuickAction> used;

  setUp(() async {
    plugin = _FakePlugin();
    used = [];
    await QuickActionsRepository(plugin).start(
      onAction: used.add,
      titles: (action) => 'Title of ${action.name}',
    );
  });

  test('offers every action with its title and icon', () {
    expect(
      [for (final i in plugin.items!) (i.type, i.localizedTitle, i.icon)],
      [
        ('seal_letter', 'Title of sealLetter', 'shortcut_seal_letter'),
        ('sealed_letters', 'Title of sealedLetters', 'shortcut_sealed_letters'),
      ],
    );
  });

  test('every icon exists on both platforms and survives shrinking', () {
    final keep = File('android/app/src/main/res/raw/keep.xml')
        .readAsStringSync();
    for (final action in QuickAction.values) {
      final icon = action.icon;
      expect(
        File('android/app/src/main/res/drawable/$icon.xml').existsSync(),
        isTrue,
        reason: icon,
      );
      expect(keep, contains('@drawable/$icon'));
      expect(
        File(
          'ios/Runner/Assets.xcassets/$icon.imageset/$icon.svg',
        ).existsSync(),
        isTrue,
        reason: icon,
      );
    }
  });

  test('passes on the actions it knows and ignores others', () {
    plugin.handler!('sealed_letters');
    plugin.handler!('something_else');
    plugin.handler!('seal_letter');

    expect(used, [QuickAction.sealedLetters, QuickAction.sealLetter]);
  });
}
