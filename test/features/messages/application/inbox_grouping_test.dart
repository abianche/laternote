import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/application/inbox.dart';
import 'package:laternote/features/messages/application/inbox_grouping.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';

import '../fake_inbox_grouping_repository.dart';
import '../fake_messages_repository.dart';

void main() {
  ProviderContainer container(
    InboxGroupingRepository grouping, {
    FakeMessagesRepository? messages,
  }) => ProviderContainer.test(
    overrides: [
      inboxGroupingRepositoryProvider.overrideWithValue(grouping),
      messagesRepositoryProvider.overrideWithValue(
        messages ?? FakeMessagesRepository(),
      ),
    ],
  );

  test('reads the saved choices', () async {
    final c = container(
      FakeInboxGroupingRepository(
        grouping: InboxGrouping.place,
        expanded: {'place:': true},
      ),
      messages: FakeMessagesRepository()
        ..available.add(released('read', openedAt: DateTime(2030, 1, 5))),
    );

    final prefs = await c.read(inboxGroupingControllerProvider.future);

    expect(prefs.grouping, InboxGrouping.place);
    expect(prefs.expanded, {'place:': true});
  });

  test('choices that cannot be read count as none made', () async {
    final c = container(FakeInboxGroupingRepository(failRead: true));

    final prefs = await c.read(inboxGroupingControllerProvider.future);

    expect(prefs.grouping, InboxGrouping.yearWritten);
    expect(prefs.expanded, isEmpty);
  });

  test('choosing a grouping applies and saves it', () async {
    final repository = FakeInboxGroupingRepository();
    final c = container(repository);
    await c.read(inboxGroupingControllerProvider.future);

    await c
        .read(inboxGroupingControllerProvider.notifier)
        .choose(InboxGrouping.yearOpened);

    expect(
      c.read(inboxGroupingControllerProvider).value?.grouping,
      InboxGrouping.yearOpened,
    );
    expect(repository.grouping, InboxGrouping.yearOpened);
  });

  test('a choice that cannot be saved still applies, and throws', () async {
    final repository = FakeInboxGroupingRepository(failSave: true);
    final c = container(repository);
    await c.read(inboxGroupingControllerProvider.future);
    final notifier = c.read(inboxGroupingControllerProvider.notifier);

    await expectLater(
      notifier.setExpanded('written:2024', true),
      throwsA(isA<UnexpectedError>()),
    );
    expect(c.read(inboxGroupingControllerProvider).value?.expanded, {
      'written:2024': true,
    });
  });

  test('collapsed and expanded groups survive a restart', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final first = container(
      InboxGroupingRepository(const FlutterSecureStorage()),
    );
    await first.read(inboxGroupingControllerProvider.future);
    final notifier = first.read(inboxGroupingControllerProvider.notifier);
    await notifier.setExpanded('written:2026', false);
    await notifier.setExpanded('written:2020', true);
    await notifier.choose(InboxGrouping.yearOpened);
    first.dispose();

    final restarted = container(
      InboxGroupingRepository(const FlutterSecureStorage()),
    );
    final prefs = await restarted.read(inboxGroupingControllerProvider.future);

    expect(prefs.grouping, InboxGrouping.yearOpened);
    expect(prefs.expanded, {'written:2026': false, 'written:2020': true});
  });

  group('forgets places no opened letter has', () {
    test('when the choices load', () async {
      final repository = FakeInboxGroupingRepository(
        expanded: {
          'written:2029': true,
          'place:rome': true,
          'place:paris': false,
          'place:': true,
        },
      );
      final messages = FakeMessagesRepository()
        ..available.addAll([
          released('read', openedAt: DateTime(2030, 1, 5), place: 'Rome'),
          // Not read yet, so its place isn't known.
          released('new', place: 'Paris'),
        ]);
      final c = container(repository, messages: messages);
      await c.read(availableMessagesProvider.future);

      final prefs = await c.read(inboxGroupingControllerProvider.future);

      expect(prefs.expanded, {'written:2029': true, 'place:rome': true});
      expect(repository.expanded, prefs.expanded);
    });

    test('once their letters are deleted', () async {
      final repository = FakeInboxGroupingRepository(
        expanded: {'place:rome': true},
      );
      final messages = FakeMessagesRepository()
        ..available.add(
          released('read', openedAt: DateTime(2030, 1, 5), place: 'Rome'),
        );
      final c = container(repository, messages: messages);
      c.listen(inboxSectionsProvider, (_, _) {});
      await c.read(inboxSectionsProvider.future);
      expect(repository.expanded, {'place:rome': true});

      await messages.deleteOpenedMessage('read');
      c.invalidate(availableMessagesProvider);
      await c.read(inboxSectionsProvider.future);

      expect(c.read(inboxGroupingControllerProvider).value?.expanded, isEmpty);
      expect(repository.expanded, isEmpty);
    });

    test('a failed save is tried again on the next load', () async {
      final repository = FakeInboxGroupingRepository(
        expanded: {'place:rome': true},
        failSave: true,
      );
      final messages = FakeMessagesRepository();
      final c = container(repository, messages: messages);
      c.listen(inboxSectionsProvider, (_, _) {});
      await c.read(inboxSectionsProvider.future);

      expect(c.read(inboxGroupingControllerProvider).value?.expanded, isEmpty);
      expect(repository.expanded, {'place:rome': true});

      repository.failSave = false;
      c.invalidate(inboxGroupingControllerProvider);
      await c.read(inboxSectionsProvider.future);

      expect(repository.expanded, isEmpty);
    });
  });

  group('inboxSections', () {
    test('keeps new letters apart and groups the opened ones', () async {
      final messages = FakeMessagesRepository()
        ..available.addAll([
          released('new'),
          released('read', openedAt: DateTime(2030, 1, 5), place: 'Rome'),
        ]);
      final repository = FakeInboxGroupingRepository(
        grouping: InboxGrouping.place,
      );
      final c = container(repository, messages: messages);

      final sections = await c.read(inboxSectionsProvider.future);

      expect([for (final m in sections.fresh) m.id], ['new']);
      expect([for (final g in sections.groups) g.key], ['place:rome']);
    });

    test('regroups when the grouping changes', () async {
      final messages = FakeMessagesRepository()
        ..available.add(released('read', openedAt: DateTime(2030, 1, 5)));
      final c = container(FakeInboxGroupingRepository(), messages: messages);
      c.listen(inboxSectionsProvider, (_, _) {});
      expect(
        (await c.read(inboxSectionsProvider.future)).groups.single.key,
        'written:2029',
      );

      await c
          .read(inboxGroupingControllerProvider.notifier)
          .choose(InboxGrouping.yearOpened);

      expect(
        (await c.read(inboxSectionsProvider.future)).groups.single.key,
        'opened:2030',
      );
    });

    test('expanding a group does not regroup', () async {
      final messages = FakeMessagesRepository()
        ..available.add(released('read', openedAt: DateTime(2030, 1, 5)));
      final c = container(FakeInboxGroupingRepository(), messages: messages);
      c.listen(inboxSectionsProvider, (_, _) {});
      final before = await c.read(inboxSectionsProvider.future);

      await c
          .read(inboxGroupingControllerProvider.notifier)
          .setExpanded('written:2029', false);

      expect(await c.read(inboxSectionsProvider.future), same(before));
      expect(messages.listCalls, 1);
    });
  });
}
